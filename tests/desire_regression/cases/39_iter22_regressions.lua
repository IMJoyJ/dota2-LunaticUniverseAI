-- Suite 39: Iter-22 systemic regressions (engine backpack optimizer alignment, unswappable slot protection, off-fountain 9/9 deadlock breaker)

Test({
	id = "R22-ENGINE-BACKPACK-NO-PINGPONG",
	name = "R22: InventoryRebalancer must NOT swap lower-raw-cost backpack gear over higher-raw-cost main gear outside BOT_MODE_ITEM (prevents C++ OptimizeBackpackItems 6s-CD ping-pong)",
	source = "R22 / purchase/inventory_rebalancer.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3900, activeBotIdx = 1,
		allies = { { pos = 1, level = 28, nw = 31000, loc = Vector(4000, 4000, 128) } },
		enemies = {
			{ pos = 1, level = 26, loc = Vector(-5000, -5000, 128) },
			{ pos = 2, level = 26, loc = Vector(-5200, -5000, 128) },
			{ pos = 3, level = 26, loc = Vector(-5400, -5000, 128) },
			{ pos = 4, level = 25, loc = Vector(-5600, -5000, 128) },
			{ pos = 5, level = 25, loc = Vector(-5800, -5000, 128) },
		},
	})
	local Rebal = dofile("bots/FunLib/purchase/inventory_rebalancer.lua")
	local origCost = _G.GetItemCost
	local costMap = {
		slot_expensive_a = 5300,
		slot_expensive_b = 4700,
		slot_expensive_c = 4200,
		slot_expensive_d = 3725,
		slot_expensive_e = 4050,
		slot_component_2800 = 2800,
		slot_cheap_1400 = 1400,
		slot_upgrade_4800 = 4800,
	}
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end

	-- Verify engine-revert predicate matches C++ OptimizeBackpackItems raw-cost rule
	AssertTrue(Rebal.WouldEngineRevertSwap("slot_cheap_1400", "slot_component_2800", BOT_MODE_FARM),
		"Swapping 1400g backpack item over 2800g main item outside BOT_MODE_ITEM would be instantly reverted by C++")
	AssertFalse(Rebal.WouldEngineRevertSwap("slot_upgrade_4800", "slot_component_2800", BOT_MODE_FARM),
		"Promoting 4800g backpack item over 2800g main item aligns with C++ OptimizeBackpackItems")
	AssertFalse(Rebal.WouldEngineRevertSwap("slot_cheap_1400", "slot_component_2800", BOT_MODE_ITEM),
		"Inside BOT_MODE_ITEM C++ skips OptimizeBackpackItems so temporary slot prep is allowed")

	-- Verify Pass 2 refuses to ping-pong a 1400g backpack boot against a 2800g main item,
	-- while STILL promoting a 4800g backpack item over the 2800g main item!
	local bootKey = nil
	for k, tier in pairs(Rebal.BOOTS_TIER) do
		if tier == 2 then bootKey = k; break end
	end
	AssertTrue(bootKey ~= nil, "Rebal.BOOTS_TIER must expose tier-2 boots")
	costMap[bootKey] = 1400

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end, GetCurrentCharges = function() return 0 end }
	end
	local inv1 = {
		[0] = makeSlot("slot_expensive_a"),
		[1] = makeSlot("slot_expensive_b"),
		[2] = makeSlot("slot_expensive_c"),
		[3] = makeSlot("slot_expensive_d"),
		[4] = makeSlot("slot_expensive_e"),
		[5] = makeSlot("slot_component_2800"),
		[6] = makeSlot(bootKey),
	}
	local bot1 = w.allies[1]
	local swaps = {}
	bot1.GetItemInSlot = function(_, s) return inv1[s] end
	bot1.ActionImmediate_SwapItems = function(_, a, b)
		swaps[#swaps + 1] = { a, b }
		inv1[a], inv1[b] = inv1[b], inv1[a]
		return true
	end

	local didPingPong = Rebal.RebalanceInventory(bot1, { currentTime = 3900, botMode = BOT_MODE_FARM })
	AssertFalse(didPingPong, "Pass 2 must NOT swap 1400g backpack boots over 2800g main item (avoids C++ 6s-CD ping-pong)")
	AssertEq(#swaps, 0, "Zero swaps when only backpack candidate has lower raw cost than all main slots")

	-- Now add a 4800g completed item in slot 7: Pass 2 must skip the 1400g boot and promote the 4800g item into slot 5!
	inv1[7] = makeSlot("slot_upgrade_4800")
	local didPromote = Rebal.RebalanceInventory(bot1, { currentTime = 3902, botMode = BOT_MODE_FARM })
	AssertTrue(didPromote and #swaps == 1, "Pass 2 must still promote 4800g backpack upgrade over 2800g main component")
	AssertEq(swaps[1][1], 7, "Promoted backpack slot must be slot 7 (4800g)")
	AssertEq(swaps[1][2], 5, "Evicted main slot must be slot 5 (2800g)")

	_G.GetItemCost = origCost
end)

Test({
	id = "R22-UNSWAPPABLE-MAIN-SLOT-SKIPPED",
	name = "R22: Zero-cost unswappable items in NEVER_EVICT_MAIN must NEVER block promotion of expensive backpack gear into other swappable main slots",
	source = "R22 / purchase/inventory_rebalancer.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3800, activeBotIdx = 1,
		allies = { { pos = 1, level = 26, nw = 22000, loc = Vector(4000, 4000, 128) } },
		enemies = {
			{ pos = 1, level = 24, loc = Vector(-5000, -5000, 128) },
			{ pos = 2, level = 24, loc = Vector(-5200, -5000, 128) },
			{ pos = 3, level = 24, loc = Vector(-5400, -5000, 128) },
			{ pos = 4, level = 24, loc = Vector(-5600, -5000, 128) },
			{ pos = 5, level = 24, loc = Vector(-5800, -5000, 128) },
		},
	})
	local Rebal = dofile("bots/FunLib/purchase/inventory_rebalancer.lua")
	local origCost = _G.GetItemCost
	local costMap = {
		slot_big_a = 4800,
		slot_big_b = 4200,
		slot_big_c = 4050,
		slot_mid_d = 2150,
		slot_mid_e = 2250,
		slot_bp_upgrade = 4900,
	}
	-- Pick a zero-cost protected entry from NEVER_EVICT_MAIN without hardcoding any concrete item string
	local protectedZeroKey = nil
	for k, v in pairs(Rebal.NEVER_EVICT_MAIN) do
		if v == true and (origCost and (origCost(k) or 0) == 0) then
			protectedZeroKey = k
			break
		end
	end
	AssertTrue(protectedZeroKey ~= nil, "NEVER_EVICT_MAIN must include zero-cost unswappable entries")
	costMap[protectedZeroKey] = 0
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end, GetCurrentCharges = function() return 0 end }
	end
	local inv = {
		[0] = makeSlot("slot_big_a"),
		[1] = makeSlot(protectedZeroKey),
		[2] = makeSlot("slot_big_b"),
		[3] = makeSlot("slot_big_c"),
		[4] = makeSlot("slot_mid_d"),
		[5] = makeSlot("slot_mid_e"),
		[6] = makeSlot("slot_bp_upgrade"),
	}
	local bot = w.allies[1]
	local swaps = {}
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.ActionImmediate_SwapItems = function(_, a, b)
		swaps[#swaps + 1] = { a, b }
		inv[a], inv[b] = inv[b], inv[a]
		return true
	end

	local didSwap = Rebal.RebalanceInventory(bot, { currentTime = 3800, botMode = BOT_MODE_FARM })
	AssertTrue(didSwap and #swaps == 1, "Rebalancer must promote 4900g backpack item past protected slot 1")
	AssertEq(swaps[1][2], 4, "Must evict cheapest swappable main slot 4 (2150g), never protected slot 1")

	_G.GetItemCost = origCost
end)

Test({
	id = "R22-OFF-FOUNTAIN-9SLOT-DEADLOCK-BREAK",
	name = "R22: Off-fountain 9/9 full hero blocked on an affordable next component safely drops 1 obsolete backpack item out of combat (and never in combat)",
	source = "R22 / purchase/sell_manager.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2400, activeBotIdx = 1,
		allies = { { pos = 5, level = 25, nw = 16000, loc = Vector(4000, 4000, 128) } },
		enemies = {
			{ pos = 1, level = 25, loc = Vector(3800, 4000, 128) },
			{ pos = 2, level = 25, loc = Vector(-5200, -5000, 128) },
			{ pos = 3, level = 25, loc = Vector(-5400, -5000, 128) },
			{ pos = 4, level = 24, loc = Vector(-5600, -5000, 128) },
			{ pos = 5, level = 24, loc = Vector(-5800, -5000, 128) },
		},
	})
	local SellMgr = dofile("bots/FunLib/purchase/sell_manager.lua")
	local origCost = _G.GetItemCost
	local obsoleteName = SellMgr.OFF_FOUNTAIN_DROP_TIER2[1]
	AssertTrue(obsoleteName ~= nil, "OFF_FOUNTAIN_DROP_TIER2 must expose late-game droppable obsolete gear")

	local costMap = {
		core_slot_0 = 2150, core_slot_1 = 2250, core_slot_2 = 4225,
		core_slot_3 = 1775, core_slot_4 = 3000, core_slot_5 = 2200,
		core_slot_7 = 800,  core_slot_8 = 900,
		next_basic_comp = 1100,
	}
	costMap[obsoleteName] = 450
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end }
	end
	local inv = {
		[0] = makeSlot("core_slot_0"), [1] = makeSlot("core_slot_1"), [2] = makeSlot("core_slot_2"),
		[3] = makeSlot("core_slot_3"), [4] = makeSlot("core_slot_4"), [5] = makeSlot("core_slot_5"),
		[6] = makeSlot(obsoleteName),  [7] = makeSlot("core_slot_7"), [8] = makeSlot("core_slot_8"),
	}
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.GetGold = function() return 4200 end
	bot.GetNetWorth = function() return 16000 end
	bot.DistanceFromFountain = function() return 8000 end
	bot.DistanceFromSecretShop = function() return 4500 end
	bot.currBuyingBasicItem = "next_basic_comp"
	bot.currBuyingItemInPurchaseList = "next_major_target"
	local dropped = {}
	bot.Action_DropItem = function(_, hItem) dropped[#dropped + 1] = hItem:GetName() end
	local mockSolver = { ComputeTargetPeakExtraSlots = function() return 1 end }

	-- 1. Enemy 200u away -> MUST NOT drop in combat!
	local inCombat = SellMgr.BreakOffFountainSlotDeadlock(bot, { currentTime = 2400, botWorth = 16000, botMode = BOT_MODE_FARM }, mockSolver)
	AssertFalse(inCombat, "Must NOT drop items when an enemy hero is within 1400u")
	AssertEq(#dropped, 0, "Zero drops in combat")

	-- 2. Move enemy far away -> MUST drop obsolete backpack item once and mark it intentionally dropped!
	w.enemies[1]._loc = Vector(-6000, -6000, 0)
	local outOfCombat = SellMgr.BreakOffFountainSlotDeadlock(bot, { currentTime = 2400, botWorth = 16000, botMode = BOT_MODE_FARM }, mockSolver)
	AssertTrue(outOfCombat, "Must break off-fountain 9/9 slot deadlock safely out of combat")
	AssertEq(#dropped, 1, "Must drop exactly 1 obsolete item")
	AssertEq(dropped[1], obsoleteName, "Must drop the obsolete backpack item")
	AssertTrue(bot._intentionallyDroppedNames ~= nil and (bot._intentionallyDroppedNames[obsoleteName] or 0) > 2400,
		"Must mark dropped item so dropped-item recovery never picks it back up")

	_G.GetItemCost = origCost
end)
