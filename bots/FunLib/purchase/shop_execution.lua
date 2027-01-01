local Item = require( GetScriptDirectory()..'/FunLib/aba_item' )
local Role = require( GetScriptDirectory()..'/FunLib/aba_role' )
local Utils = require( GetScriptDirectory()..'/FunLib/utils' )
local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )

local GAMEMODE_ARDM_ID = GAMEMODE_ARDM or 20
local STOCK_LIMITED_ITEMS = {
	item_infused_raindrop = true, item_tome_of_knowledge = true, item_flask = true,
	item_ward_observer = true, item_ward_sentry = true, item_smoke_of_deceit = true,
	item_blood_grenade = true, item_gem = true, item_aghanims_shard = true,
}

local function HasFreeStashSlot(bot)
	for s = 9, 14 do
		if bot:GetItemInSlot(s) == nil then return true end
	end
	return false
end

local MEEPO_BOOTS_COST_SET = {
	item_boots = true, item_phase_boots = true, item_power_treads = true,
	item_tranquil_boots = true, item_arcane_boots = true,
	item_guardian_greaves = true, item_boots_of_bearing = true,
	item_travel_boots = true, item_travel_boots_2 = true,
}

-- Valve 7.42 server.dll guard: Meepo MUST NEVER push boots into backpack 6..8 (clones mirror
-- boots to slot 6..8 and trigger CDOTA_Bot::OptimizeBackpackItems infinite loop at 0x182bc5a92!).
-- If Meepo already has 5 non-boot main items >= bootCost, prioritize consuming Aghs (ultimate_scepter_2)
-- or upgrading boots (travel_boots / travel_boots_2) before starting a 6th main-slot item!
local function EnsureMeepoBootsStayInMain(bot, solver)
	if bot == nil or bot:IsNull() or bot:GetUnitName() ~= 'npc_dota_hero_meepo' then return end
	if bot.purchaseListInReverseOrder == nil or #bot.purchaseListInReverseOrder == 0 then return end
	local bootSlot, bootCost, bootName = nil, 0, nil
	for s = 0, 5 do
		local it = bot:GetItemInSlot(s)
		if it == nil then return end
		local nm = it:GetName()
		if nm ~= nil and MEEPO_BOOTS_COST_SET[nm] then
			local c = GetItemCost(nm) or 0
			if bootSlot == nil or c > bootCost then bootSlot, bootCost, bootName = s, c, nm end
		end
	end
	if bootSlot == nil then return end
	local highCount = 0
	for s = 0, 5 do
		if s ~= bootSlot then
			local it = bot:GetItemInSlot(s)
			local nm = it and not it:IsNull() and it:GetName() or nil
			if nm == 'item_aegis' or nm == 'item_rapier' or nm == 'item_gem' or (GetItemCost(nm) or 0) >= bootCost then
				highCount = highCount + 1
			end
		end
	end
	if highCount < 5 then return end

	local nextItem = bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder]
	if nextItem == 'item_ultimate_scepter_2' or nextItem == 'item_aghanims_shard'
		or nextItem == 'item_moon_shard' or nextItem == 'item_travel_boots' or nextItem == 'item_travel_boots_2'
	then
		return
	end
	-- Allow in-place upgrades of already-owned main items (e.g. diffusal -> disperser, blink -> swift_blink)
	if solver.ComputeTargetPeakExtraSlots(bot, nextItem) == 0 then return end

	local inject = nil
	if bot:FindItemSlot('item_ultimate_scepter') >= 0 and not bot:HasModifier('modifier_item_ultimate_scepter_consumed') then
		inject = 'item_ultimate_scepter_2'
	elseif bootName ~= 'item_travel_boots' and bootName ~= 'item_travel_boots_2' then
		inject = 'item_travel_boots'
	elseif bootName == 'item_travel_boots' then
		inject = 'item_travel_boots_2'
	elseif not bot:HasModifier('modifier_item_moon_shard_consumed') then
		inject = 'item_moon_shard'
	end
	if inject ~= nil and nextItem ~= inject then
		-- Move inject to top of purchaseListInReverseOrder (remove duplicates below first)
		for i = #bot.purchaseListInReverseOrder, 1, -1 do
			if bot.purchaseListInReverseOrder[i] == inject then
				table.remove(bot.purchaseListInReverseOrder, i)
			end
		end
		bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder + 1] = inject
	end
end

local M = {}

function M.GeneralPurchase(bot, state, solver, sellManager)
	if bot.lastItemToBuy ~= bot.currBuyingBasicItem
	then
		bot.lastItemToBuy = bot.currBuyingBasicItem
		bot:SetNextItemPurchaseValue( GetItemCost( bot.currBuyingBasicItem ) )
		bot.bPurchaseFromSecret = IsItemPurchasedFromSecretShop( bot.currBuyingBasicItem )
		state.itemCost = GetItemCost( bot.currBuyingBasicItem )
	end

	-- Skip any removed/invalid Patch 7.42+ item (GetItemCost <= 0) so no hero can EVER shop-lock!
	if bot.currBuyingBasicItem ~= nil and bot.currBuyingBasicItem ~= "item_ward_observer"
		and (state.itemCost or 0) <= 0
	then
		solver.ClearCurrBuyingBasicItemList(bot, state)
		return
	end

	if bot.currBuyingBasicItem == "item_infused_raindrop"
		or bot.currBuyingBasicItem == "item_tome_of_knowledge"
		or bot.currBuyingBasicItem == "item_flask"
	then
		if GetItemStockCount( bot.currBuyingBasicItem ) <= 0
		then
			solver.ClearCurrBuyingBasicItemList(bot, state)
			return
		end
	end

	-- if current last component is already satisfied (picked up or bought earlier), skip it
	local neededHead = solver.PopIfNoLongerNeeded(bot, state)
	if not neededHead then return end -- nothing left; higher-level loop will progress/retarget
	bot.currBuyingBasicItem = neededHead
	if solver.AntiSpamPurchase(bot, state, bot.currBuyingBasicItem) then return end

	local cost = state.itemCost

	if bot.lastItemToBuy == 'item_boots'
		and bot.currBuyingItemInPurchaseList == 'item_travel_boots'
		and Item.HasBootsInMainSolt( bot )
	then
		cost = GetItemCost( 'item_travel_boots' )
	end

	if bot:GetLevel() >= 18
		and DotaTime() > state.t3Check + 1.0
	then
		local anyT3Endangered, anyT4Damaged, t3ChippedCount = false, false, 0
		for i = 2, 8, 3 do
			local tower = GetTower( GetTeam(), i )
			if tower == nil or not tower:IsAlive() then
				anyT3Endangered = true
				break
			else
				local hpPct = tower:GetHealth() / math.max(1, tower:GetMaxHealth())
				if hpPct < 0.25 then
					anyT3Endangered = true
					break
				elseif hpPct < 0.45 then
					t3ChippedCount = t3ChippedCount + 1
				end
			end
		end
		if t3ChippedCount >= 2 then anyT3Endangered = true end
		local allT2Alive = true
		for i = 1, 7, 3 do
			local tower = GetTower( GetTeam(), i )
			if tower == nil or not tower:IsAlive() then
				allT2Alive = false
				break
			end
		end
		if allT2Alive then anyT3Endangered = false end
		for i = 9, 10, 1 do
			local tower = GetTower( GetTeam(), i )
			if tower == nil or not tower:IsAlive() or tower:GetHealth() / math.max(1, tower:GetMaxHealth()) < 0.90 then
				anyT3Endangered = true
				anyT4Damaged = true
				break
			end
		end
		state.t3AlreadyDamaged = anyT3Endangered
		state.t4AlreadyDamaged = anyT4Damaged
		state.t3Check = DotaTime()
	end

	local bbPos = J.GetPosition( bot ) or 3
	local bbWorth = state.botWorth or bot:GetNetWorth() or 0
	local bbTarget = bot.currBuyingItemInPurchaseList
	local bbNeeded = bot:GetLevel() >= 18
		and bot:GetBuybackCooldown() <= 10
		and #bot.currBuyingBasicItemList > 1
		and not Role.IsPvNMode()
		and bbTarget ~= 'item_black_king_bar'
		and (state.t4AlreadyDamaged
			or (state.t3AlreadyDamaged and DotaTime() >= 40 * 60 and bbWorth >= 16500 and (bbPos <= 3 or bbWorth >= 17500))
			or (DotaTime() >= 65 * 60 and bbPos <= 3 and bbWorth >= 26000))

	if bbNeeded then
		local bbReserve = (bot:GetBuybackCost() or 0) + 150
		local curGold = bot:GetGold() or 0
		local finishWithRecipe = (#bot.currBuyingBasicItemList == 2
			and bot.currBuyingBasicItemList[1] ~= nil
			and string.find(bot.currBuyingBasicItemList[1], "recipe") ~= nil)
		local remFinishCost = finishWithRecipe
			and (state.itemCost + (GetItemCost(bot.currBuyingBasicItemList[1]) or 0))
			or nil
		if finishWithRecipe and curGold >= remFinishCost + math.floor(bbReserve * 0.40) then
			cost = state.itemCost
		else
			if curGold < state.itemCost + bbReserve then
				-- Surplus-first non-recipe component promotion: spend surplus unreliable gold above buyback
				-- on cheaper missing components (e.g. point_booster / tiara / energy_booster) instead of
				-- freezing at 4,500g waiting for a 2,800g Secret Shop piece + buyback!
				local bestIdx, bestCost = nil, 0
				for idx = #bot.currBuyingBasicItemList - 1, 1, -1 do
					local cand = bot.currBuyingBasicItemList[idx]
					if cand ~= nil and string.find(cand, "recipe") == nil and solver.StillNeeds(bot, state, cand) then
						local cCost = GetItemCost(cand) or 0
						if cCost > bestCost and curGold >= cCost + bbReserve then
							bestIdx, bestCost = idx, cCost
						end
					end
				end
				if bestIdx ~= nil then
					local topIdx = #bot.currBuyingBasicItemList
					bot.currBuyingBasicItemList[bestIdx], bot.currBuyingBasicItemList[topIdx] =
						bot.currBuyingBasicItemList[topIdx], bot.currBuyingBasicItemList[bestIdx]
					bot.currBuyingBasicItem = bot.currBuyingBasicItemList[topIdx]
					bot.lastItemToBuy = bot.currBuyingBasicItem
					bot:SetNextItemPurchaseValue( bestCost )
					bot.bPurchaseFromSecret = IsItemPurchasedFromSecretShop( bot.currBuyingBasicItem )
					state.itemCost = bestCost
				end
			end
			cost = state.itemCost + bbReserve
		end
	end

	--如果只剩下一个小配件则不留
	if #bot.currBuyingBasicItemList == 1
		or Role.IsPvNMode()
	then
		cost = state.itemCost
	end

	--从第12分钟起存钱买魔晶 (已拥有魔晶 / 上架后无库存 / 正在合成大件最后1件配件时绝不锁死+1400g!)
	if bot:HasModifier('modifier_item_aghanims_shard') then
		bot.hasBuyShard = true
	end
	if not bot.hasBuyShard
		and DotaTime() > 12 * 60
		and #bot.currBuyingBasicItemList > 1
		and (DotaTime() < 15 * 60 or GetItemStockCount("item_aghanims_shard") > 0)
	then
		local shardCDTime = 15 * 60 - DotaTime()
		if shardCDTime < 0
		then
			cost = cost + 1400
		else
			cost = cost + 1400 * ( 1 - shardCDTime / 300 )
		end
	end

	--开始购买魔晶
	if bot.currBuyingBasicItem == "item_aghanims_shard"
	then
		if not bot:HasModifier('modifier_item_aghanims_shard') then
			bot.hasBuyShard = false
		else
			bot.hasBuyShard = true
		end
		solver.ClearCurrBuyingBasicItemList(bot, state)
		return
	end

	-- Laning emergency Salve reserve: when injured (<54% HP, or <46% HP on final Tango with 0 Tangos left)
	-- during laning with NO Salve/charged-Bottle, keep 100g reserved for Healing Salve so cores never spend
	-- their last 100g on Magic Stick/Slippers right before running dry at 24% HP!
	local nowT = DotaTime()
	local rawHpShop = bot:GetHealth() / math.max(1, bot:GetMaxHealth())
	local noTangoLeft = (bot:FindItemSlot('item_tango') < 0 and bot:FindItemSlot('item_tango_single') < 0)
	local needsUrgentSalveReserve = (rawHpShop < 0.54 and not bot:HasModifier('modifier_tango_heal'))
		or (rawHpShop < 0.46 and noTangoLeft)
	local hasChargedBottleShop = bot:FindItemSlot('item_bottle') >= 0 and (Item.GetItemCharges(bot, 'item_bottle') or 0) > 0
	if nowT > 25 and nowT < 9 * 60 and bot:GetLevel() <= 7
		and needsUrgentSalveReserve
		and bot:DistanceFromFountain() > 2000
		and bot:FindItemSlot('item_flask') < 0
		and not hasChargedBottleShop
		and not bot:HasModifier('modifier_flask_healing')
		and bot.currBuyingBasicItem ~= 'item_flask'
		and GetItemStockCount('item_flask') >= 1
	then
		cost = cost + GetItemCost('item_flask')
	end

	--达到金钱需要时购物
	if bot:GetGold() >= cost
		and (HasFreeStashSlot(bot) or bot:DistanceFromFountain() == 0 or bot:DistanceFromSecretShop() == 0 or solver.ComputeTargetPeakExtraSlots(bot, bot.currBuyingItemInPurchaseList) == 0)
	then

		if state.courier == nil
		then
			state.courier = bot.theCourier
		end

		--当信使购买神秘商店物品后
		if bot.SecretShop
			and state.courier ~= nil
			and state.courier:DistanceFromSecretShop() == 0
		then
			local res = state.courier:ActionImmediate_PurchaseItem(bot.currBuyingBasicItem)
			if res == PURCHASE_ITEM_SUCCESS then
				bot._currentTargetBoughtAnyComp = true
				bot._pendingBetweenTargetAdjust = nil
				if solver.IsOutfitConsumable(bot.currBuyingItemInPurchaseList) then
					bot._boughtCurrentTargetOnce = true
					bot._purchasedConsumableOnce = bot._purchasedConsumableOnce or {}
					bot._purchasedConsumableOnce[bot.currBuyingItemInPurchaseList] = true
				end
				solver.ClearCurrBuyingBasicItemList(bot, state)
				bot.SecretShop = false
				return
			elseif STOCK_LIMITED_ITEMS[bot.currBuyingBasicItem] and GetItemStockCount(bot.currBuyingBasicItem) < 1 then
				-- truly out-of-stock limited item -> don't block the queue
				solver.ClearCurrBuyingBasicItemList(bot, state)
				bot.SecretShop = false
				return
			elseif res ~= -99 then
				print( state.botName.." 信使未能购买神秘商店物品 "..bot.currBuyingBasicItem.." : "..tostring( res ) )
			end
		end


		--决定是否在神秘购物
		if bot.bPurchaseFromSecret
			and bot:DistanceFromSecretShop() > 0
		then
			bot.SecretShop = true
		else
			if Utils.CountBackpackEmptySpace(bot) > 0 -- has empty slot
			or bot:DistanceFromSecretShop() > 700
			or solver.ComputeTargetPeakExtraSlots(bot, bot.currBuyingItemInPurchaseList) == 0
			then
				local buyRes = bot:ActionImmediate_PurchaseItem( bot.currBuyingBasicItem )
				if buyRes == PURCHASE_ITEM_SUCCESS
				then
					bot._currentTargetBoughtAnyComp = true
					bot._pendingBetweenTargetAdjust = nil
					if solver.IsOutfitConsumable(bot.currBuyingItemInPurchaseList) then
						bot._boughtCurrentTargetOnce = true
						bot._purchasedConsumableOnce = bot._purchasedConsumableOnce or {}
						bot._purchasedConsumableOnce[bot.currBuyingItemInPurchaseList] = true
					end
					solver.ClearCurrBuyingBasicItemList(bot, state)
					bot.SecretShop = false
					return
				else
					if STOCK_LIMITED_ITEMS[bot.currBuyingBasicItem] and GetItemStockCount(bot.currBuyingBasicItem) < 1 then
						-- out of stock limited item, skip that item.
						solver.ClearCurrBuyingBasicItemList(bot, state)
						bot.SecretShop = false
					elseif buyRes ~= -99 then
						print( state.botName.." 未能购买物品 "..bot.currBuyingBasicItem.." : "..tostring( buyRes ) )
					end
				end
			end
		end
	else
		bot.SecretShop = false
	end
end

--加速模式购物逻辑
function M.TurboModeGeneralPurchase(bot, state, solver, sellManager)
	-- ensure the current head is still needed (dedupe)
	local neededHead = solver.PopIfNoLongerNeeded(bot, state)
	if not neededHead then return end
	bot.currBuyingBasicItem = neededHead
	if solver.AntiSpamPurchase(bot, state, bot.currBuyingBasicItem) then return end

	if bot.lastItemToBuy ~= bot.currBuyingBasicItem
	then
		bot.lastItemToBuy = bot.currBuyingBasicItem
		bot:SetNextItemPurchaseValue( GetItemCost( bot.currBuyingBasicItem ) )
		state.itemCost = GetItemCost( bot.currBuyingBasicItem )
		bot.lastItemToBuy = bot.currBuyingBasicItem
	end

	if bot.currBuyingBasicItem == "item_infused_raindrop"
		or bot.currBuyingBasicItem == "item_tome_of_knowledge"
	then
		if GetItemStockCount( bot.currBuyingBasicItem ) <= 0
		then
			solver.ClearCurrBuyingBasicItemList(bot, state)
			return
		end
	end

	local cost = state.itemCost

	if bot.lastItemToBuy == 'item_boots'
		and bot.currBuyingItemInPurchaseList == 'item_travel_boots'
		and Item.HasBootsInMainSolt( bot )
	then
		cost = GetItemCost( 'item_travel_boots' )
	end


	if bot:HasModifier('modifier_item_aghanims_shard') then
		bot.hasBuyShard = true
	end
	if not bot.hasBuyShard
		and DotaTime() > 8 * 60
		and #bot.currBuyingBasicItemList > 1
		and (DotaTime() < 10 * 60 or GetItemStockCount("item_aghanims_shard") > 0)
	then
		local shardCDTime = 10 * 60 - DotaTime()
		if shardCDTime < 0
		then
			cost = cost + 1400
		else
			cost = cost + 1400 * ( 1 - shardCDTime / 180 )
		end
	end

	if bot.currBuyingBasicItem == "item_aghanims_shard"
	then
		if not bot:HasModifier('modifier_item_aghanims_shard') then
			bot.hasBuyShard = false
		else
			bot.hasBuyShard = true
		end
		solver.ClearCurrBuyingBasicItemList(bot, state)
		return
	end

	if bot:GetGold() >= cost
		and bot:GetItemInSlot( 14 ) == nil
	then
		local buyRes = bot:ActionImmediate_PurchaseItem( bot.currBuyingBasicItem )
		if buyRes == PURCHASE_ITEM_SUCCESS
		then
			if solver.IsOutfitConsumable(bot.currBuyingItemInPurchaseList) then
				bot._boughtCurrentTargetOnce = true
				bot._purchasedConsumableOnce = bot._purchasedConsumableOnce or {}
				bot._purchasedConsumableOnce[bot.currBuyingItemInPurchaseList] = true
			end
			solver.ClearCurrBuyingBasicItemList(bot, state)
			return
		else
			if STOCK_LIMITED_ITEMS[bot.currBuyingBasicItem] and GetItemStockCount(bot.currBuyingBasicItem) < 1 then
				-- out of stock limited item, skip that item.
				solver.ClearCurrBuyingBasicItemList(bot, state)
			elseif buyRes ~= -99 then
				print( state.botName.." 未能购买物品 "..bot.currBuyingBasicItem.." : "..tostring( buyRes ) )
			end
		end
	end
end

function M.ProcessPurchaseQueue(bot, state, solver, sellManager)
	local currentTime = state.currentTime
	local botGold = state.botGold
	local botCourierValue = state.botCourierValue
	local botStashValue = state.botStashValue

	if #bot.purchaseListInReverseOrder == 0 then
		solver.ResetCurrentTarget(bot, state)
		bot:SetNextItemPurchaseValue( 0 )
		return
	end

	-- Only skip raw boots of speed when we already have ANY boots.
	-- All upgraded boots (treads, phase, arcane, tranquil, greaves, travel,
	-- bearing) are intentional build items and must NEVER be skipped.
	local tRawBootsOnly = {
		item_boots = true,
	}
	local tObsoleteLateTargets = {
		item_magic_wand = true, item_magic_stick = true, item_branches = true, item_double_branches = true,
		item_quelling_blade = true, item_bracer = true, item_wraith_band = true, item_null_talisman = true,
		item_soul_ring = true, item_orb_of_corrosion = true, item_orb_of_venom = true, item_blight_stone = true,
		item_infused_raindrop = true, item_bottle = true,
	}
	local function IsObsoleteLateTarget(name)
		if name == nil or not tObsoleteLateTargets[name] then return false end
		if name == 'item_bottle' and state.botName == 'npc_dota_hero_wisp' then return false end
		if (name == 'item_branches' or name == 'item_double_branches') and currentTime > 5 * 60 then return true end
		return currentTime > 18 * 60 and ((state.botWorth or 0) >= 6500 or solver.GetTotalOccupiedSlots(bot) >= 6)
	end

	-- Cross-VM runtime + team-chat unique team aura deduplication (each bot runs in its own isolated Lua VM!)
	local UNIQUE_AURA_FAMILIES = {
		item_mekansm          = { key = 'mek',     members = { 'item_mekansm', 'item_guardian_greaves' }, fallbacks = { 'item_solar_crest', 'item_force_staff', 'item_glimmer_cape' } },
		item_guardian_greaves = { key = 'mek',     members = { 'item_mekansm', 'item_guardian_greaves' }, fallbacks = { 'item_solar_crest', 'item_force_staff', 'item_glimmer_cape' } },
		item_vladmir          = { key = 'vlad',    members = { 'item_vladmir' },                          fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_lotus_orb' } },
		item_pipe             = { key = 'pipe',    members = { 'item_pipe' },                             fallbacks = { 'item_glimmer_cape', 'item_lotus_orb', 'item_force_staff' } },
		item_crimson_guard    = { key = 'crimson', members = { 'item_crimson_guard' },                    fallbacks = { 'item_lotus_orb', 'item_glimmer_cape' } },
		item_assault          = { key = 'assault', members = { 'item_assault' },                          fallbacks = {} },
		item_shivas_guard      = { key = 'shiva',   members = { 'item_shivas_guard' },                                                   fallbacks = { 'item_lotus_orb', 'item_sheepstick' } },
		item_urn_of_shadows    = { key = 'vessel',  members = { 'item_urn_of_shadows', 'item_spirit_vessel', 'item_essence_distiller' }, fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_solar_crest' } },
		item_spirit_vessel     = { key = 'vessel',  members = { 'item_urn_of_shadows', 'item_spirit_vessel', 'item_essence_distiller' }, fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_solar_crest' } },
		item_essence_distiller = { key = 'vessel',  members = { 'item_urn_of_shadows', 'item_spirit_vessel', 'item_essence_distiller' }, fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_solar_crest' } },
		item_pavise            = { key = 'solar',   members = { 'item_pavise', 'item_solar_crest' },                                     fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_lotus_orb' } },
		item_solar_crest       = { key = 'solar',   members = { 'item_pavise', 'item_solar_crest' },                                     fallbacks = { 'item_force_staff', 'item_glimmer_cape', 'item_lotus_orb' } },
	}
	local function IsUniqueTeamAuraOwnedByAlly(itemName)
		local fam = UNIQUE_AURA_FAMILIES[itemName]
		if fam == nil then return false, nil end
		for _, mName in ipairs(fam.members) do
			if solver.IsItemOwnedEverywhere(bot, mName) then return false, nil end
		end
		local chatClaims = _G.__TEAM_AURA_CHAT_CLAIMS
		if chatClaims ~= nil and chatClaims[fam.key] ~= nil and chatClaims[fam.key] ~= bot:GetPlayerID() then
			return true, fam.fallbacks
		end
		for i = 1, 5 do
			local ally = GetTeamMember(i)
			if ally ~= nil and not ally:IsNull() and ally ~= bot then
				for slot = 0, 8 do
					local it = ally:GetItemInSlot(slot)
					if it ~= nil then
						local iname = it:GetName()
						for _, mName in ipairs(fam.members) do
							if iname == mName then
								return true, fam.fallbacks
							end
						end
					end
				end
			end
		end
		return false, nil
	end
	local function PickUnownedAuraFallback(fallbacks)
		if fallbacks == nil or J.GetPosition(bot) < 4 then return nil end
		for _, fb in ipairs(fallbacks) do
			if not solver.IsItemOwnedEverywhere(bot, fb) then
				local inList = false
				for _, q in ipairs(bot.purchaseListInReverseOrder) do
					if q == fb then inList = true; break end
				end
				if not inList then return fb end
			end
		end
		return nil
	end

	-- Unlock any active target that is already obsolete late-game OR already completed by a teammate (cross-VM unique aura!)
	if bot.currBuyingItemInPurchaseList ~= nil
		and not solver.IsItemOwnedEverywhere(bot, bot.currBuyingItemInPurchaseList)
	then
		local dupAuraActive, dupFallbacks = IsUniqueTeamAuraOwnedByAlly(bot.currBuyingItemInPurchaseList)
		if IsObsoleteLateTarget(bot.currBuyingItemInPurchaseList) or dupAuraActive then
			solver.ResetCurrentTarget(bot, state)
			bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
			if dupAuraActive then
				local fb = PickUnownedAuraFallback(dupFallbacks)
				if fb ~= nil then bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder + 1] = fb end
			end
		end
	end

	if bot.currBuyingItemInPurchaseList == nil
	and #bot.currBuyingBasicItemList == 0
	then
		-- Skip duplicate raw/early boots (including stash/courier!), stale starting consumables past 90s, obsolete early items, and ally-owned unique team auras
		local bHasUpgradedBoots = solver.HasUpgradedBoots(bot)
		local bHasAnyBoots = bHasUpgradedBoots or solver.HasAnyBootsEverywhere(bot)
		while #bot.purchaseListInReverseOrder > 0 do
			local nextItem = bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder]
			local dupAura, dupFallbacks = IsUniqueTeamAuraOwnedByAlly(nextItem)
			if (tRawBootsOnly[nextItem] and bHasAnyBoots)
			or (solver.EARLY_UPGRADED_BOOTS_SET[nextItem] and bHasUpgradedBoots)
			then
				print("[Purchase] Skipping "..nextItem.." — already have boots")
				bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
			elseif solver.IsOutfitConsumable(nextItem) and (currentTime > 90 or (bot._purchasedConsumableOnce and bot._purchasedConsumableOnce[nextItem])) then
				bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
			elseif IsObsoleteLateTarget(nextItem) then
				bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
			elseif dupAura then
				print("[Purchase] Skipping duplicate team aura "..nextItem.." — teammate already owns it")
				bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
				local fb = PickUnownedAuraFallback(dupFallbacks)
				if fb ~= nil then
					bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder + 1] = fb
				end
			else
				break
			end
		end
		if #bot.purchaseListInReverseOrder == 0 then
			solver.ResetCurrentTarget(bot, state)
			bot:SetNextItemPurchaseValue(0)
			return
		end

		EnsureMeepoBootsStayInMain(bot, solver)
		local nextTarget = bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder]
		-- Between-major-items inventory adjustment: mark pending so even if the previous item
		-- completed via courier out in lane, adjustment fires cleanly the first time bot visits
		-- shop BEFORE any component of nextTarget is bought!
		bot._pendingBetweenTargetAdjust = true
		bot._currentTargetBoughtAnyComp = false
		if sellManager.AdjustInventoryBetweenTargets(bot, state, solver, nextTarget) then
			bot._pendingBetweenTargetAdjust = nil
		end

		bot.currBuyingItemInPurchaseList = nextTarget
		bot._boughtCurrentTargetOnce = nil
		local missingStack, fullReqCounts = solver.BuildMissingComponentsForTarget(bot, bot.currBuyingItemInPurchaseList)
		bot.currBuyingBasicItemList = missingStack
		bot.currBuyingBasicItemRefList = Utils.Deepcopy(bot.currBuyingBasicItemList)
		-- Use FULL recipe component counts + full sub-composite protection set so owned sub-recipes
		-- (e.g. headdress/bracer/mekansm) are NEVER sold mid-recipe!
		bot.currBuyingRequiredCounts = fullReqCounts
		bot.currBuyingProtectedSet = solver.BuildProtectedSetForTarget(bot.currBuyingItemInPurchaseList)
		solver.PopIfNoLongerNeeded(bot, state)
	end

	-- Deferred between-major-items adjustment (fires ONLY while zero components of current target
	-- have been bought yet — strictly between major items, NEVER mid-recipe!)
	if bot._pendingBetweenTargetAdjust
		and not bot._currentTargetBoughtAnyComp
		and bot.currBuyingItemInPurchaseList ~= nil
	then
		if sellManager.AdjustInventoryBetweenTargets(bot, state, solver, bot.currBuyingItemInPurchaseList) then
			bot._pendingBetweenTargetAdjust = nil
		end
	end

	if #bot.currBuyingBasicItemList == 0
	then
		if bot._boughtCurrentTargetOnce
			or solver.IsItemOwnedEverywhere(bot, bot.currBuyingItemInPurchaseList)
			or bot.currBuyingItemInPurchaseList == "item_double_branches"
			or solver.IsOutfitConsumable(bot.currBuyingItemInPurchaseList)
			or (solver.EARLY_UPGRADED_BOOTS_SET[bot.currBuyingItemInPurchaseList] and solver.HasUpgradedBoots(bot))
			or bot.currBuyingItemInPurchaseList == "item_aghanims_shard"
			or (
				bot == Utils.GetLoneDruid(bot).hero
				and Utils.GetLoneDruid(bot).bear ~= nil
				and Item.GetItemTotalWorthInSlots(Utils.GetLoneDruid(bot).bear) < 28000
				and Item.IsItemInTargetHero(bot.currBuyingItemInPurchaseList, Utils.GetLoneDruid(bot).bear)
			)
			or bot.countInvCheck > (GetGameMode() == (GAMEMODE_ARDM or GAMEMODE_ARDM_ID) and 30 or 60) -- ARDM: 30s timeout, normal: 60s
		then
			-- skip it and continue next
			bot.countInvCheck = 0
			solver.ResetCurrentTarget(bot, state)
			bot.purchaseListInReverseOrder[#bot.purchaseListInReverseOrder] = nil
		elseif currentTime > bot.lastInvCheck + 1.0 then
			bot.lastInvCheck = currentTime
			local canPeriodicRebuild = (bot.rebuildCount < 3) or (currentTime > (bot.lastPeriodicRebuildAt or -999) + 6.0)
			-- NEVER rebuild missing components while courier is dead or holding items (dead courier GetCourierValue()==0 caused duplicate boots!)
			if canPeriodicRebuild and botCourierValue == 0 and botStashValue == 0 and not solver.IsCourierDeadOrBusy(bot) and state.botName ~= "npc_dota_hero_lone_druid" then
				bot.rebuildCount = (bot.rebuildCount or 0) + 1
				bot.lastPeriodicRebuildAt = currentTime
				-- Rebuild missing components cleanly using exact full-recipe counts vs owned counts
				local missingStack, fullReqCounts = solver.BuildMissingComponentsForTarget(bot, bot.currBuyingItemInPurchaseList)
				bot.currBuyingBasicItemList = missingStack
				bot.currBuyingRequiredCounts = fullReqCounts
				bot.currBuyingProtectedSet = solver.BuildProtectedSetForTarget(bot.currBuyingItemInPurchaseList)
				solver.PopIfNoLongerNeeded(bot, state)
			end
			if #bot.currBuyingBasicItemList == 0 then
				-- Unlock stuck target ONLY if we have empty space to buy and target is NOT essential boots!
				local targetName = bot.currBuyingItemInPurchaseList or ""
				local isProtectedTarget = string.find(targetName, "boots") ~= nil
					or string.find(targetName, "treads") ~= nil
				local targetCost = GetItemCost(targetName) or 0
				if not isProtectedTarget
				and Item.GetEmptyInventoryAmount(bot) >= 1
				and botCourierValue == 0 and botStashValue == 0 and botGold >= math.max(targetCost * 1.5, 650) then
					bot.countInvCheck = bot.countInvCheck + 1
				end
			end
		end
	elseif #bot.currBuyingBasicItemList > 0
	then
		if bot.currBuyingBasicItem == nil
		then
			bot.currBuyingBasicItem = solver.PopIfNoLongerNeeded(bot, state)
		else
			if GetGameMode() == 23
			then
				M.TurboModeGeneralPurchase(bot, state, solver, sellManager)
			else
				M.GeneralPurchase(bot, state, solver, sellManager)
			end
		end
	end
end

return M
