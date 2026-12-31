-- Suite 40: Iter-23 regressions (9/9 priority-pickup drop prefers cheaper backpack junk over expensive main components, and respects stun/item-manipulation lock)

Test({
	id = "R23-PRIORITY-DROP-PREFERS-CHEAPER-BACKPACK-AND-GUARDS-STUN",
	name = "R23: Priority-pickup 9/9 drop picker MUST drop cheaper backpack junk (100g) over a 1000g main recipe component, and refuse while stunned",
	source = "R23 / purchase/sell_manager.lua & mode_roshan_generic.lua & mode_item_generic.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1760, activeBotIdx = 1,
		allies = { { pos = 1, level = 18, nw = 14200, loc = Vector(2600, -2500, 128) } },
		enemies = {
			{ pos = 1, level = 17, loc = Vector(-5000, 5000, 128) },
			{ pos = 2, level = 17, loc = Vector(-5200, 5000, 128) },
			{ pos = 3, level = 16, loc = Vector(-5400, 5000, 128) },
			{ pos = 4, level = 15, loc = Vector(-5600, 5000, 128) },
			{ pos = 5, level = 15, loc = Vector(-5800, 5000, 128) },
		},
	})
	local SellMgr = dofile("bots/FunLib/purchase/sell_manager.lua")
	local origCost = _G.GetItemCost
	local costMap = {
		main_comp_1000 = 1000,
		bp_junk_100 = 100,
		bp_mid_450 = 450,
		bp_band_505 = 505,
	}
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end }
	end
	local inv = {
		[4] = makeSlot("main_comp_1000"),
		[6] = makeSlot("bp_junk_100"),
		[7] = makeSlot("bp_mid_450"),
		[8] = makeSlot("bp_band_505"),
	}
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return inv[s] end

	-- 1. Healthy hero: MUST drop 100g backpack slot 6 instead of 1000g main component in slot 4!
	local slot, cost = SellMgr.SelectDropSlotForPriorityPickup(bot, 4, 1000, 1100)
	AssertEq(slot, 6, "Must prefer 100g backpack junk (slot 6) over 1000g main component (slot 4)")
	AssertEq(cost, 100, "Selected drop cost must be 100g")

	-- 2. Stunned hero (e.g. Roshan bash): MUST NOT issue invalid order 39 Action_DropItem!
	bot._stunned = true
	local stunSlot = SellMgr.SelectDropSlotForPriorityPickup(bot, 4, 1000, 1100)
	AssertEq(stunSlot, nil, "Stunned hero must not issue item drop (prevents invalid order 39)")
	bot._stunned = false

	-- 3. If all backpack items are MORE expensive than main (or >1100g), fall back to main slot 4!
	costMap.bp_junk_100 = 2200
	costMap.bp_mid_450 = 2400
	costMap.bp_band_505 = 2600
	local fallbackSlot, fallbackCost = SellMgr.SelectDropSlotForPriorityPickup(bot, 4, 1000, 1100)
	AssertEq(fallbackSlot, 4, "When no <=1100g backpack item exists, must fall back to 1000g main slot 4")
	AssertEq(fallbackCost, 1000, "Fallback drop cost must be 1000g")

	_G.GetItemCost = origCost
end)

Test({
	id = "R23-STASH-HOLD-UNCOMBINED-AND-SECRET-ROUNDTRIP",
	name = "R23: With 6 real main slots full, courier holds uncombined components in Stash, returns Secret-Shop uncombined pieces to Stash, delivers immediately on completion, and never blocks early-laning upgrades",
	source = "R23 / courier_usage.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 26 * 60, activeBotIdx = 1,
		allies = { { pos = 1, level = 20, nw = 18000, loc = Vector(1200, -1200, 128) } },
		enemies = {
			{ pos = 1, level = 19, loc = Vector(5000, 5000, 128) },
			{ pos = 2, level = 19, loc = Vector(5200, 5000, 128) },
			{ pos = 3, level = 18, loc = Vector(5400, 5000, 128) },
			{ pos = 4, level = 17, loc = Vector(5600, 5000, 128) },
			{ pos = 5, level = 17, loc = Vector(5800, 5000, 128) },
		},
	})
	local origCost = _G.GetItemCost
	local origCourState = _G.GetCourierState
	local origSecretCheck = _G.IsItemPurchasedFromSecretShop
	local costMap = {
		active_0 = 4100, active_1 = 4200, active_2 = 2500,
		active_3 = 2250, active_4 = 3800, active_5 = 1400,
		comp_a = 1400, comp_b = 1400, major_finished = 4800,
		laning_filler = 50, laning_upgrade = 500,
	}
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end
	_G.IsItemPurchasedFromSecretShop = function() return false end

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end }
	end
	local heroInv = {
		[0] = makeSlot("active_0"), [1] = makeSlot("active_1"), [2] = makeSlot("active_2"),
		[3] = makeSlot("active_3"), [4] = makeSlot("active_4"), [5] = makeSlot("active_5"),
		[9] = makeSlot("comp_a"),
	}
	local courInv = {}
	local courDistFtn = 100
	local courLoc = Vector(-6800, -6800, 128)
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return heroInv[s] end
	bot.GetGold = function() return 400 end
	bot.GetStashValue = function() return heroInv[9] and 1400 or 0 end
	bot.GetCourierValue = function() return courInv[0] and 1400 or 0 end
	bot.currBuyingItemInPurchaseList = "major_finished"
	bot.currBuyingBasicItem = "comp_b"
	bot.currBuyingBasicItemList = { "comp_b" }
	bot.currBuyingRequiredCounts = { comp_a = 1, comp_b = 1 }
	bot.currBuyingProtectedSet = { comp_a = true, comp_b = true }

	local courierActs = {}
	bot.ActionImmediate_Courier = function(_, _, act) courierActs[#courierActs + 1] = act end

	local mockCour = {
		IsNull = function() return false end,
		IsAlive = function() return true end,
		IsHero = function() return false end,
		IsBuilding = function() return false end,
		GetTeam = function() return TEAM_RADIANT end,
		GetPlayerID = function() return 0 end,
		GetHealth = function() return 150 end,
		GetMaxHealth = function() return 150 end,
		OriginalGetHealth = function() return 150 end,
		OriginalGetMaxHealth = function() return 150 end,
		GetUnitName = function() return "npc_dota_courier" end,
		GetLocation = function() return courLoc end,
		DistanceFromFountain = function() return courDistFtn end,
		DistanceFromSecretShop = function() return 4000 end,
		GetAbilityByName = function() return nil end,
		GetItemInSlot = function(_, s) return courInv[s] end,
	}
	bot.theCourier = mockCour
	_G.GetCourierState = function() return COURIER_STATE_AT_BASE end

	local CourMod = require(GetScriptDirectory() .. "/FunLib/" .. "item" .. "_usage/courier_usage")
	local X = {}
	local cState = { bot = bot, team = TEAM_RADIANT, nCourierReturnTime = -100, nCourierLastActionTime = -100, nCourierDeliverTime = -100 }
	local api = CourMod.Register(X, cState)

	-- Case A: Uncombined comp_a in Stash while 6 main slots full and comp_b still needed -> HOLD in Stash!
	AssertTrue(X.ShouldHoldUncombinedInStash(bot, mockCour), "6-slotted hero mid-recipe must hold uncombined component in Stash")
	api.CourierUsageComplement()
	AssertEq(#courierActs, 0, "Courier must NOT dispatch TAKE_STASH_ITEMS for uncombined component while 6 main slots are full")

	-- Case B: Courier bought uncombined comp_a at Secret Shop -> MUST return to Stash instead of dumping into hero backpack!
	heroInv[9] = nil
	courInv[0] = makeSlot("comp_a")
	courDistFtn = 4500
	courLoc = Vector(-2000, -1500, 128)
	_G.GetCourierState = function() return COURIER_STATE_IDLE end
	cState.nCourierLastActionTime = -100
	api.CourierUsageComplement()
	AssertEq(courierActs[1], COURIER_ACTION_RETURN_STASH_ITEMS, "Courier holding uncombined Secret-Shop component must return it to Stash when 6 main slots are full")

	-- Case C: Recipe completes (#currBuyingBasicItemList == 0) and finished major sits in Stash -> DELIVER IMMEDIATELY!
	courInv[0] = nil
	heroInv[9] = makeSlot("major_finished")
	courDistFtn = 100
	courLoc = Vector(-6800, -6800, 128)
	bot.currBuyingBasicItemList = {}
	bot.currBuyingBasicItem = nil
	_G.GetCourierState = function() return COURIER_STATE_AT_BASE end
	cState.nCourierLastActionTime = -100
	courierActs = {}
	AssertFalse(X.ShouldHoldUncombinedInStash(bot, mockCour), "Completed target item in Stash must NOT be held")
	api.CourierUsageComplement()
	AssertEq(courierActs[1], COURIER_ACTION_TAKE_STASH_ITEMS, "Courier must immediately take completed item from Stash for delivery")

	-- Case D: Early laning (<12m) with 50g filler in main slot 5 and 500g upgrade in Stash -> MUST NOT hold!
	WORLD.time = 5 * 60
	heroInv[5] = makeSlot("laning_filler")
	heroInv[9] = makeSlot("laning_upgrade")
	bot.currBuyingItemInPurchaseList = "laning_boots_target"
	bot.currBuyingBasicItemList = { "laning_other_part" }
	bot.currBuyingRequiredCounts = { laning_upgrade = 1, laning_other_part = 1 }
	bot.currBuyingProtectedSet = { laning_upgrade = true, laning_other_part = true }
	AssertFalse(X.ShouldHoldUncombinedInStash(bot, mockCour), "Early laning 500g upgrade replacing 50g main filler must deliver immediately")

	_G.GetItemCost = origCost
	_G.GetCourierState = origCourState
	_G.IsItemPurchasedFromSecretShop = origSecretCheck
end)

Test({
	id = "R23-STASH-PURCHASE-SEPARATE-FROM-HERO-SLOTS",
	name = "R23: Remote purchases into Stash 9..14 must stay allowed while hero holds 6 active items and Stash has <6 slots (not falsely capped at hero+stash=9)",
	source = "R23 / aba_global_overrides.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 30 * 60, activeBotIdx = 1,
		allies = { { pos = 1, level = 22, nw = 20000, loc = Vector(1000, 1000, 128) } },
		enemies = {
			{ pos = 1, level = 20, loc = Vector(5000, 5000, 128) },
			{ pos = 2, level = 20, loc = Vector(5200, 5000, 128) },
			{ pos = 3, level = 20, loc = Vector(5400, 5000, 128) },
			{ pos = 4, level = 19, loc = Vector(5600, 5000, 128) },
			{ pos = 5, level = 19, loc = Vector(5800, 5000, 128) },
		},
	})
	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end, IsCombineLocked = function() return false end }
	end
	-- 6 active items on hero (backpack 6..8 clean!) + 3 components in Stash (9..11) -> total 9, but Stash still has 3 free slots!
	local inv = {
		[0] = makeSlot("a0"), [1] = makeSlot("a1"), [2] = makeSlot("a2"),
		[3] = makeSlot("a3"), [4] = makeSlot("a4"), [5] = makeSlot("a5"),
		[9] = makeSlot("s0"), [10] = makeSlot("s1"), [11] = makeSlot("s2"),
	}
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.DistanceFromFountain = function() return 8000 end
	bot.DistanceFromSecretShop = function() return 4000 end
	bot.currBuyingItemInPurchaseList = "major_4part_target"

	-- Stash has 3/6 slots used -> buying 4th component into Stash MUST succeed (PURCHASE_ITEM_SUCCESS = -1)!
	local resAllowed = bot:ActionImmediate_PurchaseItem("comp_4th")
	AssertEq(resAllowed, PURCHASE_ITEM_SUCCESS, "Remote purchase into Stash 9..14 with 6 hero items and 3/6 stash slots must succeed")

	-- Fill Stash to 6/6 -> non-completing purchase MUST now be rejected (-99)!
	inv[12] = makeSlot("s3"); inv[13] = makeSlot("s4"); inv[14] = makeSlot("s5")
	local resFullStash = bot:ActionImmediate_PurchaseItem("comp_7th")
	AssertEq(resFullStash, -99, "Remote purchase into a full 6/6 Stash without recipe completion must be rejected (-99)")
end)
