-- Courier delivery, secret shop, and survival logic.
local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local Utils = require( GetScriptDirectory()..'/FunLib/utils' )
local GAMEMODE_TURBO = GAMEMODE_TURBO or 23

local M = {}

function M.Register( X, state )
	local function CourierUsageComplement()

		if DotaTime() < -56
			or state.bot:HasModifier( "modifier_arc_warden_tempest_double" )
			or state.nCourierReturnTime + 5.0 > DotaTime()
		then
			return
		end

		if state.bot.theCourier == nil
		then
			state.bot.theCourier = X.GetBotCourier( state.bot )
			return
		end

		--------* * * * * * * ----------------* * * * * * * ----------------* * * * * * * --------
		local bDebugCourier = ( 10 == 10 )
		local npcCourier = state.bot.theCourier
		state.nCourierState = GetCourierState( npcCourier )
		local courierHP = npcCourier:GetHealth() / npcCourier:GetMaxHealth()
		local currentTime = DotaTime()
		local bAliveBot = state.bot:IsAlive()
		local botLV = state.bot:GetLevel()
		local useCourierCD = 2.3
		local protectCourierCD = 5.0
		--------* * * * * * * ----------------* * * * * * * ----------------* * * * * * * --------

		if npcCourier == nil or npcCourier:IsNull() or not npcCourier:IsAlive() or state.nCourierState == COURIER_STATE_DEAD then return end

		if X.IsCourierTargetedByUnit( npcCourier )
		then
			if currentTime > state.nCourierReturnTime + protectCourierCD
			then
				state.nCourierReturnTime = currentTime

				J.SetReportMotive( bDebugCourier, "信使可能会被攻击" )

				state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_RETURN_STASH_ITEMS )

				local abilityBurst = npcCourier:GetAbilityByName( 'courier_burst' )
				if abilityBurst and abilityBurst:IsFullyCastable()
				then
					state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_BURST )
				end

				return
			end
		end

		if state.bot.SShopUser
			and ( not bAliveBot or state.bot:GetActiveMode() == BOT_MODE_SECRET_SHOP or not state.bot.SecretShop )
		then
			state.bot.SShopUser = false
			J.SetReportMotive( bDebugCourier, "让信使返回基地避免被卡住" )
			state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_RETURN_STASH_ITEMS )
			return
		end


		if ( state.nCourierState == COURIER_STATE_RETURNING_TO_BASE
			or state.nCourierState == COURIER_STATE_AT_BASE
			or state.nCourierState == COURIER_STATE_IDLE )
			and currentTime > state.nCourierReturnTime + protectCourierCD
		then

			if state.nCourierState == COURIER_STATE_AT_BASE and courierHP < 0.8 
			then return	end

			-- NEVER yank an idle courier back to base while it is parked at Secret Shop waiting for ItemPurchaseThink to buy!
			if state.nCourierState == COURIER_STATE_IDLE and npcCourier:DistanceFromFountain() > 800
				and not (state.bot.SecretShop and npcCourier:DistanceFromSecretShop() == 0)
			then
				J.SetReportMotive( bDebugCourier, "让空闲的信使返回" )
				state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_RETURN_STASH_ITEMS )
				return
			end

			local hasDeliverableTP = X.HasDeliverableTPInStash( state.bot )
			local bHoldUncombined = X.ShouldHoldUncombinedInStash( state.bot, npcCourier )
			if bAliveBot
				and ( not X.IsInvFull( state.bot )
						or hasDeliverableTP
						or currentTime <= 5 * 60
						or ( state.bot.currBuyingBasicItemList ~= nil and #state.bot.currBuyingBasicItemList == 0 and state.bot.currBuyingItemInPurchaseList ~= 'item_travel_boots' ) )
				and ( state.nCourierState == COURIER_STATE_AT_BASE
						or ( state.nCourierState == COURIER_STATE_IDLE and npcCourier:DistanceFromFountain() < 800 ) )
				and currentTime > state.nCourierLastActionTime + useCourierCD
				and J.Item.GetEmptyInventoryAmount( npcCourier ) > 0
			then
				local nMSlot = X.GetNumStashItem( state.bot )
				if nMSlot > 0
				then
					local hasUrgentConsumable = X.HasUrgentConsumableInStash( state.bot )
					if not bHoldUncombined and (
						hasDeliverableTP
						or hasUrgentConsumable
						or ( state.bot.currBuyingBasicItemList ~= nil and #state.bot.currBuyingBasicItemList == 0 )
						or state.bot.currBuyingBasicItem == nil
						or ( state.bot.currBuyingBasicItem ~= nil
								and ( IsItemPurchasedFromSecretShop( state.bot.currBuyingBasicItem )
										or X.GetNumStashItem( state.bot ) == 6
										or state.bot:GetGold() + 80 < GetItemCost( state.bot.currBuyingBasicItem ) ) )
					) then
						J.SetReportMotive( bDebugCourier, "信使取出物品并开始运输" )
						state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_TAKE_STASH_ITEMS )
						state.nCourierLastActionTime = currentTime

						if currentTime > state.nCourierDeliverTime + protectCourierCD
						then
							state.nCourierDeliverTime = currentTime
							local abilityBurst = npcCourier:GetAbilityByName( 'courier_burst' )
							if abilityBurst and abilityBurst:IsFullyCastable()
							then
								J.SetReportMotive( bDebugCourier, "信使加速配送" )
								state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_BURST )
							end
						end
					end
				end
			end

			if bAliveBot and state.bot.SecretShop
				and npcCourier:DistanceFromSecretShop() > 0
				and npcCourier:DistanceFromFountain() < 7000
				and J.Item.GetEmptyInventoryAmount( npcCourier ) >= 1
				and not X.IsEnemyHeroAroundSecretShop() -- 商店附近没有敌人
				and currentTime > state.nCourierLastActionTime + useCourierCD
			then
				J.SetReportMotive( bDebugCourier, "信使前往神秘商店购物" )
				state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_SECRET_SHOP )
				state.bot.SShopUser = true
				state.nCourierLastActionTime = currentTime
				return
			end

			local courierHasTP = X.HasTPOnCourier( npcCourier )
			local courierHasUrgent = X.HasUrgentConsumableOnCourier( npcCourier )
			local distCourierToBot = GetUnitToUnitDistance( state.bot, npcCourier )
			local distCourierToFtn = npcCourier:DistanceFromFountain()
			-- If 6 active slots (0..5) are full and courier carries ONLY uncombined components (e.g. just bought
			-- at Secret Shop while more components are still needed), return them to Stash to assemble cleanly
			-- instead of cluttering the hero's backpack 6..8 or pushing boots into backpack!
			local bNeedStashCombineFirst = bHoldUncombined and not courierHasTP and not courierHasUrgent
			local bWaitStashSibling = X.IsMainSlotsFull( state.bot ) and not courierHasTP and not courierHasUrgent
				and X.GetNumStashItem( state.bot ) > 0
				and state.bot.currBuyingBasicItemList ~= nil and #state.bot.currBuyingBasicItemList == 0
			local bMeepoFreezeRisk = not courierHasTP and X.WouldDeliveryPushMeepoBootsToBackpack( state.bot, npcCourier )
			if bAliveBot and (bNeedStashCombineFirst or bWaitStashSibling or bMeepoFreezeRisk)
				and state.bot:GetCourierValue() > 0
				and state.nCourierState ~= COURIER_STATE_AT_BASE
				and state.nCourierState ~= COURIER_STATE_RETURNING_TO_BASE
				and not (state.bot.SecretShop and npcCourier:DistanceFromSecretShop() == 0)
				and currentTime > state.nCourierLastActionTime + useCourierCD
			then
				J.SetReportMotive( bDebugCourier, "未合成散件先送回储藏处等待凑齐合成" )
				state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_RETURN_STASH_ITEMS )
				state.nCourierLastActionTime = currentTime
				return
			end

			-- Never force a loaded returning courier to fly 8000+u back to Fountain when our living hero is closer!
			local closerToOwnerThanBase = (state.bot:GetCourierValue() > 0) and (distCourierToBot < distCourierToFtn + 1500)
			if bAliveBot
				and not bNeedStashCombineFirst
				and not bWaitStashSibling
				and not bMeepoFreezeRisk
				and ( state.bot:GetCourierValue() > 0 or courierHasTP )
				and ( courierHasTP or courierHasUrgent or state.bot:GetStashValue() < 100 or state.bot:GetCourierValue() >= 350 or closerToOwnerThanBase )
				and ( not X.IsInvFull( state.bot ) or courierHasTP or ( X.GetNumStashItem( state.bot ) == 0 and state.bot.currBuyingBasicItemList ~= nil and #state.bot.currBuyingBasicItemList == 0 ) )
				and ( distCourierToFtn < 4000 + botLV * 200 or distCourierToBot < 1800 or courierHasTP or closerToOwnerThanBase )
				and currentTime > state.nCourierLastActionTime + useCourierCD
			then
				J.SetReportMotive( bDebugCourier, "信使运输背包中的东西" )
				state.bot:ActionImmediate_Courier( npcCourier, COURIER_ACTION_TRANSFER_ITEMS )
				state.nCourierLastActionTime = currentTime
				return
			end


		end

	end

	function X.GetBotCourier( bot )

		local nPlayerID = bot:GetPlayerID()

		for nCourierID = 0, 4
		do
			local courier = GetCourier( nCourierID )
			if courier:GetPlayerID() == nPlayerID
			then
				return courier
			end
		end

	end


	function X.GetNumStashItem( unit )

		local amount = 0
		for i = 9, 14
		do
			if unit:GetItemInSlot( i ) ~= nil
			then
				amount = amount + 1
			end
		end

		return amount

	end

	function X.IsThereRecipeInStash( unit )
		local amount = 0

		for i = 9, 14
		do
			local item = unit:GetItemInSlot(i)
			if item ~= nil
			then
				if string.find(item:GetName(), "item_recipe_")
				then
					amount = amount + 1
				end
			end
		end

		return amount > 0
	end


	function X.IsCourierTargetedByUnit( courier )
		if GetGameMode() == GAMEMODE_TURBO then return false end
		
		local botLV = state.bot:GetLevel()

		if J.GetHP( courier ) < 0.9
		then
			return true
		end

		if courier:DistanceFromFountain() < 900 then return false end

		for i = 0, 10
		do
			local tower = GetTower( GetOpposingTeam(), i )
			if tower ~= nil and tower:CanBeSeen()
			then
				local towerTarget = tower:GetAttackTarget()

				if towerTarget == courier
				then
					return true
				end

				if towerTarget == nil
					and GetUnitToUnitDistance( courier, tower ) < 999
				then
					return true
				end
			end
		end

		local ownerCloseHandover = state.bot:IsAlive() and GetUnitToUnitDistance( state.bot, courier ) <= 550
		for i, id in pairs( GetTeamPlayers( GetOpposingTeam() ) )
		do
			if IsHeroAlive( id )
			then
				local info = GetHeroLastSeenInfo( id )
				if info ~= nil
				then
					local dInfo = info[1]
					-- Do NOT yank a courier back to Fountain right as it hands off items to its living owner in lane
					-- just because an enemy hero was seen 600-800u away on the creep wave!
					local safeLastSeenRad = ownerCloseHandover and 360 or 620
					if dInfo ~= nil
						and GetUnitToLocationDistance( courier, dInfo.location ) <= safeLastSeenRad
						and dInfo.time_since_seen < 1.8
						and #(J.GetAlliesNearLoc( dInfo.location, 700 ) or {}) == 0
					then
						return true
					end
				end
			end
		end

		local nEnemysHeroesCanSeen = GetUnitList( UNIT_LIST_ENEMY_HEROES )
		for _, enemy in pairs( nEnemysHeroesCanSeen )
		do
			local dEC = GetUnitToUnitDistance( enemy, courier )
			if dEC <= 700 + botLV * 15
			then
				local nNearCourierAllyList = J.GetAlliesNearLoc( enemy:GetLocation(), 600 )
				if #nNearCourierAllyList == 0
					or enemy:GetAttackTarget() == courier
				then
					return true
				end
			end

			if enemy:GetUnitName() == 'npc_dota_hero_sniper'
				and dEC <= 1100 + botLV * 30
			then
				return true
			end

			if enemy:GetAttackTarget() == courier
				or (not ownerCloseHandover and dEC <= enemy:GetAttackRange() + 88)
				or (ownerCloseHandover and dEC <= math.min(enemy:GetAttackRange() - 40, 420))
			then
				return true
			end
		end

		local nEnemysHeroes = J.GetNearbyHeroes(state.bot, 1600, true, BOT_MODE_NONE )
		for _, enemy in pairs( nEnemysHeroes )
		do
			if enemy ~= nil and J.IsValidHero( enemy ) then
				local dEC = GetUnitToUnitDistance( enemy, courier )
				if dEC <= 700 + botLV * 15
				then
					local nNearCourierAllyList = J.GetAlliesNearLoc( enemy:GetLocation(), 800 )
					if #nNearCourierAllyList == 0
						or enemy:GetAttackTarget() == courier
					then
						return true
					end
				end

				if enemy:GetAttackTarget() == courier
					or (not ownerCloseHandover and dEC <= enemy:GetAttackRange() + 100)
					or (ownerCloseHandover and dEC <= math.min(enemy:GetAttackRange() - 40, 420))
				then
					return true
				end
			end
		end

		local nAllEnemyCreeps = GetUnitList( UNIT_LIST_ENEMY_CREEPS )
		local nNearCourierAllyList = J.GetAlliesNearLoc( courier:GetLocation(), 1500 )
		local nNearCourierAllyCount = #nNearCourierAllyList
		for _, creep in pairs( nAllEnemyCreeps )
		do
			if GetUnitToUnitDistance( courier, creep ) <= 800
				and ( creep:GetAttackTarget() == courier or botLV > 10 )
				and ( nNearCourierAllyCount == 0 or creep:GetAttackTarget() == courier )
			then
				return true
			end
		end

		return false

	end

	function X.IsInvFull( bot )

		for i = 0, 8
		do
			if bot:GetItemInSlot( i ) == nil
			then
				return false
			end
		end

		return true

	end


	-- Never hold healing/mana/vision consumables hostage in Stash waiting for a future recipe component!
	local URGENT_STASH_CONSUMABLES = {
		item_tango = true,
		item_tango_single = true,
		item_flask = true,
		item_clarity = true,
		item_bottle = true,
		item_enchanted_mango = true,
		item_ward_observer = true,
		item_ward_sentry = true,
		item_dust = true,
		item_smoke_of_deceit = true,
	}
	function X.HasUrgentConsumableInStash( unit )
		if unit == nil or unit:IsNull() then return false end
		for i = 9, 14 do
			local it = unit:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() and URGENT_STASH_CONSUMABLES[it:GetName()] then
				return true
			end
		end
		return false
	end

	-- TP scrolls land in dedicated Slot 15 and MUST be delivered from Stash/Courier even when slots 0..8 are full!
	function X.HasDeliverableTPInStash( unit )
		if unit == nil or unit:IsNull() then return false end
		for i = 9, 14 do
			local it = unit:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() and it:GetName() == 'item_tpscroll' then
				return true
			end
		end
		return false
	end

	function X.HasTPOnCourier( courier )
		if courier == nil or courier:IsNull() then return false end
		for i = 0, 8 do
			local it = courier:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() and it:GetName() == 'item_tpscroll' then
				return true
			end
		end
		return false
	end

	function X.HasUrgentConsumableOnCourier( courier )
		if courier == nil or courier:IsNull() then return false end
		for i = 0, 8 do
			local it = courier:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() and URGENT_STASH_CONSUMABLES[it:GetName()] then
				return true
			end
		end
		return false
	end

	function X.IsMainSlotsFull( unit )
		if unit == nil or unit:IsNull() then return false end
		for i = 0, 5 do
			if unit:GetItemInSlot( i ) == nil then
				return false
			end
		end
		return true
	end

	-- Core 6-slot discipline: once all 6 active main slots (0..5) are occupied by real gear,
	-- keep uncombined components of an in-progress target item in Stash / at Fountain instead
	-- of shipping dead components into backpack 6..8 (which wastes courier trips, clogs 9/9 slots,
	-- and triggers engine OptimizeBackpackItems boots eviction!).
	-- Always allows: TP scrolls, urgent consumables (wards/dust/smoke/regen), completed items,
	-- early-laning upgrades replacing <=250g branches/tangos, or full 6/6 stash overflow.
	function X.ShouldHoldUncombinedInStash( unit, courier )
		if unit == nil or unit:IsNull() then return false end
		if not X.IsMainSlotsFull( unit ) then return false end
		if X.HasDeliverableTPInStash( unit ) or X.HasUrgentConsumableInStash( unit ) then return false end
		if courier ~= nil and (X.HasTPOnCourier( courier ) or X.HasUrgentConsumableOnCourier( courier )) then return false end
		if X.GetNumStashItem( unit ) >= 6 then return false end

		-- Must actually be mid-recipe on a target item that still has unbought components
		local curTarget = unit.currBuyingItemInPurchaseList
		local basicList = unit.currBuyingBasicItemList
		if curTarget == nil or basicList == nil or #basicList == 0 then
			return false
		end

		local reqCounts = unit.currBuyingRequiredCounts
		local protSet = unit.currBuyingProtectedSet
		local function IsUncombinedPiece( name )
			if name == nil then return false end
			if string.find( name, '^item_recipe_' ) ~= nil then return true end
			if name == curTarget then return false end
			if reqCounts ~= nil and reqCounts[name] ~= nil then return true end
			if protSet ~= nil and protSet[name] == true then return true end
			return false
		end

		-- Check what sits in Stash (9..14) and on Courier (0..8):
		-- If ANY item is a standalone completed item (NOT a piece of the unfinished target), deliver it!
		local foundAnyItem = false
		local maxNonRecipeCost = 0
		for i = 9, 14 do
			local it = unit:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() then
				local nm = it:GetName()
				if nm ~= nil and nm ~= 'item_tpscroll' then
					foundAnyItem = true
					if not IsUncombinedPiece( nm ) then return false end
					if string.find( nm, '^item_recipe_' ) == nil then
						local c = GetItemCost( nm ) or 0
						if c > maxNonRecipeCost then maxNonRecipeCost = c end
					end
				end
			end
		end
		if courier ~= nil and not courier:IsNull() then
			for i = 0, 8 do
				local it = courier:GetItemInSlot( i )
				if it ~= nil and not it:IsNull() then
					local nm = it:GetName()
					if nm ~= nil and nm ~= 'item_tpscroll' then
						foundAnyItem = true
						if not IsUncombinedPiece( nm ) then return false end
						if string.find( nm, '^item_recipe_' ) == nil then
							local c = GetItemCost( nm ) or 0
							if c > maxNonRecipeCost then maxNonRecipeCost = c end
						end
					end
				end
			end
		end
		if not foundAnyItem then return false end

		-- Sub-recipe in-place upgrade exception: if Stash holds `item_recipe_<subName>` (e.g. recipe_kaya
		-- while building kaya_and_sange) AND the hero already holds a base piece of <subName> in slots 0..5
		-- AND every component of <subName> is owned across Hero+Stash+Courier, deliver immediately to upgrade
		-- the existing main slot in-place with ZERO net slot increase!
		if GetItemComponents ~= nil then
			for i = 9, 14 do
				local stIt = unit:GetItemInSlot( i )
				if stIt ~= nil and not stIt:IsNull() then
					local stName = stIt:GetName()
					local subBase = stName and string.match( stName, '^item_recipe_(.+)$' ) or nil
					if subBase ~= nil then
						local subItem = 'item_' .. subBase
						if subItem ~= curTarget then
							local comps = GetItemComponents( subItem )
							local subList = (comps ~= nil and type( comps[1] ) == 'table' and #comps[1] >= 1) and comps[1] or nil
							if subList ~= nil then
								local need = {}
								for _, cn in ipairs( subList ) do need[cn] = (need[cn] or 0) + 1 end
								local hasMainPiece = false
								local owned = {}
								for s = 0, 14 do
									local uIt = unit:GetItemInSlot( s )
									if uIt ~= nil and not uIt:IsNull() then
										local uNm = uIt:GetName()
										if uNm ~= nil then
											owned[uNm] = (owned[uNm] or 0) + 1
											if s <= 5 and need[uNm] ~= nil then hasMainPiece = true end
										end
									end
								end
								if courier ~= nil and not courier:IsNull() then
									for s = 0, 8 do
										local cIt = courier:GetItemInSlot( s )
										if cIt ~= nil and not cIt:IsNull() then
											local cNm = cIt:GetName()
											if cNm ~= nil then owned[cNm] = (owned[cNm] or 0) + 1 end
										end
									end
								end
								if hasMainPiece then
									local allReady = true
									for cn, cnt in pairs( need ) do
										if (owned[cn] or 0) < cnt then allReady = false; break end
									end
									if allReady then return false end
								end
							end
						end
					end
				end
			end
		end

		-- Early laning (<12m: >=450g over <=250g filler) AND mid-game (>=1800g major sub-item like Kaya/Sange/Yasha
		-- sitting in Stash while main slots still hold <=150g starting filler like Quelling Blade / Branch): deliver immediately!
		if (DotaTime() < 12 * 60 and maxNonRecipeCost >= 450) or maxNonRecipeCost >= 1800 then
			local cheapestMain = 999999
			for i = 0, 5 do
				local it = unit:GetItemInSlot( i )
				if it ~= nil and not it:IsNull() then
					local nm = it:GetName()
					if nm ~= nil and nm ~= 'item_aegis' and nm ~= 'item_grisgris' then
						local c = GetItemCost( nm ) or 99999
						if c < cheapestMain then cheapestMain = c end
					end
				end
			end
			if (DotaTime() < 12 * 60 and maxNonRecipeCost >= 450 and cheapestMain <= 250)
			or (maxNonRecipeCost >= 1800 and cheapestMain <= 150) then
				return false
			end
		end

		return true
	end

	-- Patch 7.42 server.dll guard (CDOTA_Bot::OptimizeBackpackItems 0x182bc5a92):
	-- If main Meepo's boots get pushed into backpack slots 6..8, DividedWeStand mirrors them to
	-- clone slot 6..8, causing C++ OptimizeBackpackItems on clones to loop SwapItems(6,0) forever!
	-- Never deliver a non-combining item costing > Meepo's current boots when all 5 other main slots
	-- are already higher-cost or unswappable!
	local MEEPO_BOOTS_SET = {
		item_boots = true, item_phase_boots = true, item_power_treads = true,
		item_tranquil_boots = true, item_arcane_boots = true,
		item_guardian_greaves = true, item_boots_of_bearing = true,
		item_travel_boots = true, item_travel_boots_2 = true,
	}
	function X.WouldDeliveryPushMeepoBootsToBackpack( unit, courier )
		if unit == nil or unit:IsNull() or courier == nil or courier:IsNull() then return false end
		if unit:GetUnitName() ~= 'npc_dota_hero_meepo' then return false end
		local bootSlot, bootCost = nil, 0
		local highOrFixedCount = 0
		for i = 0, 5 do
			local it = unit:GetItemInSlot( i )
			if it == nil then return false end
			local nm = it:GetName()
			if nm ~= nil and MEEPO_BOOTS_SET[nm] then
				local c = GetItemCost( nm ) or 0
				if bootSlot == nil or c > bootCost then bootSlot, bootCost = i, c end
			end
		end
		if bootSlot == nil then return false end
		for i = 0, 5 do
			if i ~= bootSlot then
				local it = unit:GetItemInSlot( i )
				local nm = it and not it:IsNull() and it:GetName() or nil
				if nm == 'item_aegis' or nm == 'item_rapier' or nm == 'item_gem' or (GetItemCost( nm ) or 0) >= bootCost then
					highOrFixedCount = highOrFixedCount + 1
				end
			end
		end
		if highOrFixedCount < 5 then return false end
		-- Check if courier carries a non-slotless, non-boot-upgrade item costing > bootCost
		local curTgt = unit.currBuyingItemInPurchaseList
		if curTgt == 'item_ultimate_scepter_2' or curTgt == 'item_travel_boots' or curTgt == 'item_travel_boots_2'
			or curTgt == 'item_moon_shard' or curTgt == 'item_aghanims_shard'
		then
			return false
		end
		for i = 0, 8 do
			local it = courier:GetItemInSlot( i )
			if it ~= nil and not it:IsNull() then
				local nm = it:GetName()
				if nm ~= nil and nm ~= 'item_tpscroll' and nm ~= 'item_recipe_ultimate_scepter_2'
					and not MEEPO_BOOTS_SET[nm] and string.find( nm, '^item_recipe_' ) == nil
					and (GetItemCost( nm ) or 0) > bootCost
				then
					return true
				end
			end
		end
		return false
	end

	function X.IsEnemyHeroAroundSecretShop()

		local vRadiantShop = GetShopLocation( state.team, SHOP_SECRET )
		local vDireShop = GetShopLocation( state.team, SHOP_SECRET2 )
		local vTeamSecretShop = state.team == TEAM_DIRE and vDireShop or vRadiantShop

		-- Check around the actual Secret Shop (NOT midpoint to Ancient which sits on Top T2 / Mid ramp!)
		if vTeamSecretShop ~= nil and J.IsEnemyHeroAroundLocation( vTeamSecretShop, 1350 )
		then
			return true
		end

		return false

	end

	return {
		CourierUsageComplement = CourierUsageComplement,
	}
end

return M
