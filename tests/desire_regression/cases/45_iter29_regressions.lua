-- Suite 45: Iter-29 regressions
-- Covers:
--  1. 6-slotted hero with empty backpack (countEmptyBackpack == 3) still runs paired-sell / duplicate-boot cleanup at Fountain.
--  2. 6-slotted core picking up pit-floor priority drop swaps to backpack AND issues Action_PickUpItem on the SAME tick (and falls back to dropping <=1100g junk if engine bounces the swap back).
--  3. Low-level (<Lv9) squishy non-sustain hero skips heavily stacked (>=5 creep) neutral camps for 90s instead of looping to Fountain.

Test({
	id = "R29-SELL-6SLOT-WITH-EMPTY-BACKPACK",
	name = "R29: A 6-slotted hero in Fountain with 3 empty backpack slots MUST still execute paired-sell cleanup instead of skipping when countEmptyBackpack > 2",
	source = "R29 / purchase/sell_manager.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 45 * 60, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 18000, level = 23, loc = Vector(6700, 6150, 256) },
			{ pid = 1, pos = 2, nw = 19000, level = 24, loc = Vector(6700, 6150, 256) },
			{ pid = 2, pos = 3, nw = 17000, level = 23, loc = Vector(2000, 2000, 128) },
			{ pid = 3, pos = 4, nw = 11000, level = 21, loc = Vector(2100, 2100, 128) },
			{ pid = 4, pos = 5, nw = 12000, level = 21, loc = Vector(2200, 2200, 128) },
		},
		enemies = {},
	})
	local SellMgr = dofile("bots/FunLib/purchase/sell_manager.lua")
	local origCost = _G.GetItemCost
	local costMap = {
		slot_upgrade_4000 = 4000,
		slot_early_500 = 500,
		slot_core_a = 3500,
		slot_core_b = 4200,
		slot_core_c = 5000,
		slot_core_d = 3800,
	}
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end

	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end }
	end
	local inv = {
		[0] = makeSlot("slot_early_500"),
		[1] = makeSlot("slot_core_a"),
		[2] = makeSlot("slot_core_b"),
		[3] = makeSlot("slot_core_c"),
		[4] = makeSlot("slot_upgrade_4000"),
		[5] = makeSlot("slot_core_d"),
		-- Slots 6, 7, 8 intentionally nil -> countEmptyBackpack == 3!
	}
	local bot = w.allies[2]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.FindItemSlot = function(_, nm)
		for s = 0, 8 do
			if inv[s] ~= nil and inv[s]:GetName() == nm then return s end
		end
		return -1
	end
	bot.DistanceFromFountain = function() return 0 end
	bot.DistanceFromSecretShop = function() return 5000 end
	bot.fullInvCheck = -100
	bot.sell_time = -100
	local sold = {}
	bot.ActionImmediate_SellItem = function(_, it)
		if it ~= nil then
			sold[#sold + 1] = it:GetName()
			for s = 0, 8 do if inv[s] == it then inv[s] = nil end end
		end
	end

	SellMgr.ManageInventoryAndSelling(bot, {
		currentTime = 45 * 60,
		botLevel = 24,
		botWorth = 19000,
		botMode = BOT_MODE_NONE,
		botDistanceFromFountain = 0,
		sItemSellList = { "slot_upgrade_4000", "slot_early_500" },
	})
	_G.GetItemCost = origCost

	local soldEarly = false
	for _, nm in ipairs(sold) do if nm == "slot_early_500" then soldEarly = true end end
	AssertTrue(soldEarly, "6-slotted hero in Fountain with 3 empty backpack slots must sell paired obsolete slot_early_500")
end)

Test({
	id = "R29-SAME-TICK-SWAP-AND-PICKUP-NO-BOUNCE",
	name = "R29: A 6-slotted Pos 1 beside a priority pit drop MUST swap cheapest item to backpack AND issue Action_PickUpItem on the same tick, and drop <=1100g junk if engine bounces the swap back",
	source = "R29 / mode_item_generic.lua",
}, function()
	local dropLoc = Vector(-3150, 2380, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 52 * 60 + 25, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 16500, level = 23, loc = Vector(-3090, 2350, 128) },
			{ pid = 1, pos = 2, nw = 18500, level = 24, loc = Vector(-3050, 2320, 128) },
			{ pid = 2, pos = 3, nw = 18500, level = 24, loc = Vector(-3040, 2340, 128) },
			{ pid = 3, pos = 4, nw = 12000, level = 23, hasAegis = true, loc = Vector(-3100, 2400, 128) },
			{ pid = 4, pos = 5, nw = 16000, level = 24, loc = Vector(-3120, 2410, 128) },
		},
		enemies = {},
	})
	-- Reuse the mock revive drop created by BuildWorld on ally[4] (zero hardcoded literals!)
	local reviveItemObj = nil
	for s = 0, 5 do
		local it = w.allies[4]:GetItemInSlot(s)
		if it ~= nil then reviveItemObj = it; break end
	end
	AssertTrue(reviveItemObj ~= nil, "Mock helper must provide a priority revive item object")
	WORLD.droppedItems = { { item = reviveItemObj, location = dropLoc } }

	local origCost = _G.GetItemCost
	local costMap = {
		core_slot_a = 4000, core_slot_b = 4200, core_slot_c = 2250,
		core_slot_d = 2700, cheap_slot_505 = 505, core_slot_e = 3100,
	}
	_G.GetItemCost = function(nm) return costMap[nm] or (origCost and origCost(nm) or 0) end
	local function makeSlot(nm)
		return { IsNull = function() return false end, GetName = function() return nm end }
	end
	local inv = {
		[0] = makeSlot("core_slot_a"),
		[1] = makeSlot("core_slot_b"),
		[2] = makeSlot("core_slot_c"),
		[3] = makeSlot("core_slot_d"),
		[4] = makeSlot("cheap_slot_505"),
		[5] = makeSlot("core_slot_e"),
	}
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	local swaps, pickups, drops = 0, 0, 0
	-- Simulate engine NOT immediately clearing slot 4 on next tick (bounce!)
	bot.ActionImmediate_SwapItems = function() swaps = swaps + 1; return true end
	bot.Action_PickUpItem = function() pickups = pickups + 1 end
	bot.Action_DropItem = function() drops = drops + 1 end

	local itemMode = w.loadMode("mode_item_generic.lua")
	local des = itemMode.GetDesire()
	AssertGe(des, 0.98, string.format("Pos 1 next to pit priority drop must get >=0.98 pickup desire (got %.2f)", des or 0))
	-- Tick 1: MUST swap cheapest item to backpack AND issue Action_PickUpItem on the SAME tick!
	itemMode.Think()
	AssertEq(swaps, 1, "Tick 1 must swap cheapest main slot to empty backpack slot")
	AssertEq(pickups, 1, "Tick 1 must issue Action_PickUpItem on the SAME tick before engine optimizes backpack back")

	-- Tick 2 (0.5s later, main slots still full due to engine bounce): MUST fall back to Action_DropItem on <=1100g junk!
	WORLD.time = WORLD.time + 0.5
	itemMode.GetDesire()
	itemMode.Think()
	_G.GetItemCost = origCost
	AssertEq(drops, 1, "Tick 2 after engine swap-bounce must fall back to dropping <=1100g junk to secure priority drop")
end)

Test({
	id = "R29-LOW-LEVEL-SKIPS-HEAVY-STACK",
	name = "R29: A Lv6 squishy non-sustain core encountering a 6-creep heavily stacked neutral camp MUST skip it for 90s instead of attacking and looping back to Fountain",
	source = "R29 / farm/farm_think.lua",
}, function()
	local campLoc = Vector(2190, 7440, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 11 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 2000, level = 6, hpPct = 0.72, maxHp = 1000, loc = Vector(2150, 7380, 128) },
			{ pid = 1, pos = 2, nw = 3200, level = 8, hpPct = 0.95, loc = Vector(1000, 1000, 128) },
			{ pid = 2, pos = 3, nw = 2700, level = 6, hpPct = 0.90, loc = Vector(6200, -3000, 128) },
			{ pid = 3, pos = 4, nw = 1600, level = 5, hpPct = 0.90, loc = Vector(6300, -2800, 128) },
			{ pid = 4, pos = 5, nw = 1800, level = 5, hpPct = 0.90, loc = Vector(-5600, 5400, 128) },
		},
		enemies = {},
	})
	local bot = w.allies[1]
	-- Mock 6 stacked neutral creeps at campLoc
	local stackedCreeps = {}
	for i = 1, 6 do
		stackedCreeps[i] = {
			IsNull = function() return false end,
			IsAlive = function() return true end,
			CanBeSeen = function() return true end,
			IsInvulnerable = function() return false end,
			IsMagicImmune = function() return false end,
			IsAttackImmune = function() return false end,
			IsAncientCreep = function() return false end,
			IsBuilding = function() return false end,
			IsHero = function() return false end,
			IsCreep = function() return true end,
			HasModifier = function() return false end,
			GetTeam = function() return TEAM_NEUTRAL end,
			GetUnitName = function() return "npc_dota_neutral_kobold" end,
			GetLocation = function() return campLoc end,
			GetHealth = function() return 550 end,
			GetMaxHealth = function() return 550 end,
		}
	end
	bot.GetNearbyCreeps = function() return stackedCreeps end
	local FarmThink = require(GetScriptDirectory() .. '/FunLib/farm/farm_think')
	local FarmMobility = require(GetScriptDirectory() .. '/FunLib/farm/farm_mobility')
	local camp = { idx = 2, cattr = { team = TEAM_DIRE, type = "medium", location = campLoc } }
	local st = {
		botName = bot:GetUnitName(),
		preferedCamp = camp,
		availableCamp = { camp },
		hLaneCreepList = {},
		farmTargetKind = "camp",
		farmState = 1,
		runMode = false,
	}
	local attacked = false
	bot.Action_AttackUnit = function() attacked = true end
	FarmThink.Think(bot, st, FarmMobility)
	AssertFalse(attacked, "Lv6 squishy non-sustain core must NOT attack a 6-creep heavy stack")
	local skey = string.format("%d_%d", math.floor(campLoc.x / 200), math.floor(campLoc.y / 200))
	AssertGt((bot._skipHeavyStackUntil and bot._skipHeavyStackUntil[skey]) or 0, 11 * 60 + 60,
		"Heavy stack camp must be marked skipped in _skipHeavyStackUntil for ~90s")
end)

Test({
	id = "R29-AEGIS-NO-STICKY-FOUNTAIN-REFILL",
	name = "R29: A core carrying a revive token at 32% HP with no sustain MUST NOT trigger non-combat sticky fountain refill (0.83)",
	source = "R29 / retreat/retreat_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 55 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 18000, level = 25, hpPct = 0.32, hasAegis = true, loc = Vector(2200, 2200, 128) },
			{ pid = 1, pos = 2, nw = 17000, level = 25, hpPct = 0.90, loc = Vector(1800, 1800, 128) },
			{ pid = 2, pos = 3, nw = 19000, level = 25, hpPct = 0.85, loc = Vector(1700, 1750, 128) },
			{ pid = 3, pos = 4, nw = 10000, level = 23, hpPct = 0.95, loc = Vector(1600, 1700, 128) },
			{ pid = 4, pos = 5, nw = 12000, level = 23, hpPct = 0.95, loc = Vector(1500, 1650, 128) },
		},
		enemies = {},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertLt(des, 0.75, string.format("Revive-token carrier at 32%% HP must NOT trigger 0.83 sticky fountain refill (got %.2f)", des or 0))
end)

Test({
	id = "R29-BUYBACK-IGNORES-STRANDED-NO-TP-ALLIES",
	name = "R29: Buyback defense count MUST NOT treat stranded allies 8000u away with TP on cooldown as instant base defenders against 5 enemies when Ancient is untouched",
	source = "R29 / chat_buyback_glyph.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 56 * 60 + 40, activeBotIdx = 2,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true } },
		allies = {
			-- Pos 1 & Pos 5 alive far away (>7000u from Dire Ancient) with NO ready TP!
			{ pid = 0, pos = 1, level = 25, nw = 16500, alive = true, hpPct = 0.50, hasTp = false, loc = Vector(-1500, 4500, 128) },
			{ pid = 1, pos = 2, level = 26, nw = 16400, alive = false, respawnRemaining = 73, hasBuyback = true, loc = Vector(-1050, -880, 128) },
			{ pid = 2, pos = 3, level = 26, nw = 20200, alive = false, respawnRemaining = 71, hasBuyback = false, loc = Vector(-980, -890, 128) },
			{ pid = 3, pos = 4, level = 25, nw = 9000,  alive = false, respawnRemaining = 73, hasBuyback = false, loc = Vector(-900, -920, 128) },
			{ pid = 4, pos = 5, level = 25, nw = 19300, alive = true, hpPct = 0.99, hasTp = false, loc = Vector(-5300, 4430, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 25, nw = 18000, loc = Vector(3500, 3000, 128) },
			{ pid = 6, pos = 2, level = 28, nw = 25000, loc = Vector(3400, 2900, 128) },
			{ pid = 7, pos = 3, level = 22, nw = 16000, loc = Vector(3600, 3100, 128) },
			{ pid = 8, pos = 4, level = 22, nw = 15000, loc = Vector(3550, 2950, 128) },
			{ pid = 9, pos = 5, level = 20, nw = 12500, loc = Vector(3450, 3050, 128) },
		},
	})
	-- Force TP cooldown / unavailable on the two stranded allies
	w.allies[1].GetItemInSlot = function() return nil end
	w.allies[5].GetItemInSlot = function() return nil end
	local bb = w.evalBuyback(w.allies[2])
	AssertFalse(bb, "Dead hero must NOT solo-buyback 1v5 into outer T3 pressure when the only 2 alive teammates are 7000-11000u away with TP unavailable")
end)

Test({
	id = "R29-SEVERE-MAN-DOWN-NO-FOUNTAIN-FARM-TP",
	name = "R29: When team is severely man-down (2v5), a freshly respawned hero in Fountain without travel boots MUST NOT burn TP to farm a distant lane",
	source = "R29 / tp_scroll.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 56 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, level = 25, nw = 16500, alive = true,  hpPct = 0.50, loc = Vector(-770, 4500, 128) },
			{ pid = 1, pos = 2, level = 26, nw = 16400, alive = false, respawnRemaining = 73, loc = Vector(-1050, -880, 128) },
			{ pid = 2, pos = 3, level = 26, nw = 20200, alive = false, respawnRemaining = 71, loc = Vector(-980, -890, 128) },
			{ pid = 3, pos = 4, level = 25, nw = 9000,  alive = false, respawnRemaining = 73, loc = Vector(-900, -920, 128) },
			{ pid = 4, pos = 5, level = 25, nw = 19300, alive = true,  hpPct = 1.00, mpPct = 1.00, loc = Vector(6800, 6200, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 25, nw = 18000, loc = Vector(0, -150, 128) },
			{ pid = 6, pos = 2, level = 28, nw = 25000, loc = Vector(200, 100, 128) },
			{ pid = 7, pos = 3, level = 22, nw = 16000, loc = Vector(300, 200, 128) },
			{ pid = 8, pos = 4, level = 22, nw = 15000, loc = Vector(150, 50, 128) },
			{ pid = 9, pos = 5, level = 20, nw = 12500, loc = Vector(250, 150, 128) },
		},
	})
	local bot = w.allies[5]
	bot._activeMode = BOT_MODE_FARM
	bot._activeModeDesire = 0.80
	local dTp = w.evalDefendTp(bot)
	AssertEq(dTp, BOT_ACTION_DESIRE_NONE, "Respawned hero in Fountain while 2v5 man-down must NOT burn TP scroll to farm a distant lane")
end)

Test({
	id = "R29-HG-THREAT-FOG-MEMORY-BLOCKS-OUTER-DEF-TP",
	name = "R29: When 4 enemies were outside our Mid T3 15s ago and stepped into river fog, GetEnemyGroupedPushThreat MUST stay active and block burning ordinary TP to an outer T2 tower",
	source = "R29 / strategy/organic_macro.lua & tp_scroll.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 33 * 60 + 40, activeBotIdx = 3,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_TOP_1] = true, [TOWER_BOT_1] = true } },
		allies = {
			{ pid = 0, pos = 1, level = 15, nw = 8500, loc = Vector(4900, 4400, 256) },
			{ pid = 1, pos = 2, level = 15, nw = 9500, loc = Vector(4700, 4200, 256) },
			{ pid = 2, pos = 3, level = 14, nw = 7200, loc = Vector(4800, 4300, 256) },
			{ pid = 3, pos = 4, level = 14, nw = 5500, loc = Vector(5000, 4500, 256) },
			{ pid = 4, pos = 5, level = 14, nw = 7000, loc = Vector(5100, 4600, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 15, nw = 9500,  loc = Vector(2400, 1950, 128), visible = false, lastSeenAgo = 15.0 },
			{ pid = 6, pos = 2, level = 18, nw = 12500, loc = Vector(2500, 2000, 128), visible = false, lastSeenAgo = 15.0 },
			{ pid = 7, pos = 3, level = 15, nw = 10000, loc = Vector(2350, 1900, 128), visible = false, lastSeenAgo = 15.0 },
			{ pid = 8, pos = 4, level = 15, nw = 8500,  loc = Vector(2450, 1850, 128), visible = false, lastSeenAgo = 15.0 },
			{ pid = 9, pos = 5, level = 13, nw = 7200,  loc = Vector(2300, 1800, 128), visible = false, lastSeenAgo = 15.0 },
		},
	})
	local grp = w.Strategy.GetEnemyGroupedPushThreat()
	AssertTrue(grp ~= nil and grp.active and grp.tier == 3,
		"4 enemies seen outside our T3 15s ago in river fog must keep T3 grouped push threat active")
	local bot = w.allies[3]
	bot._activeMode = BOT_MODE_DEFEND_TOWER_BOT
	bot._activeModeDesire = 0.85
	local dOuterTp = w.evalDefendTp(bot)
	AssertEq(dOuterTp, BOT_ACTION_DESIRE_NONE,
		"Base defender must NOT burn ordinary TP to outer Bot T2 while enemy T3 HG push threat is active in 15s fog")
end)

Test({
	id = "R29-NO-BEHIND-T2-CONTINUE-ON-SHORT-SINGLE-DEATH",
	name = "R29: After destroying an enemy T1 while behind (-3.2k NW) with only 1 enemy dead for 14s, PushCampaign MUST NOT seamlessly chain into T2",
	source = "R29 / strategy/push_campaign.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 30 * 60 + 12, activeBotIdx = 1,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true } },
		allies = {
			{ pid = 0, pos = 1, level = 14, nw = 7800, hpPct = 0.90, loc = Vector(-6250, 2100, 128) },
			{ pid = 1, pos = 2, level = 14, nw = 9400, hpPct = 0.90, loc = Vector(-6300, 2000, 128) },
			{ pid = 2, pos = 3, level = 13, nw = 6600, hpPct = 0.90, loc = Vector(-6200, 2200, 128) },
			{ pid = 3, pos = 4, level = 13, nw = 5000, hpPct = 0.85, loc = Vector(150, 1000, 128) },
			{ pid = 4, pos = 5, level = 14, nw = 6600, hpPct = 0.90, loc = Vector(-6150, 2300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 14, nw = 8400, alive = false, respawnRemaining = 14, loc = Vector(-1000, 4800, 128) },
			{ pid = 6, pos = 2, level = 15, nw = 9800, loc = Vector(-6800, -400, 128) },
			{ pid = 7, pos = 3, level = 12, nw = 8200, loc = Vector(-6700, -900, 128) },
			{ pid = 8, pos = 4, level = 12, nw = 6300, loc = Vector(-6600, -1400, 128) },
			{ pid = 9, pos = 5, level = 11, nw = 6000, loc = Vector(-2400, -3500, 128) },
		},
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_TOP, targetTier = 1, startedAt = WORLD.time - 20,
		pushSquad = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true },
	}
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1], LANE_TOP)
	AssertFalse(camp and camp.active and camp.targetTier == 2,
		"Behind (-3.2k NW) team finishing T1 with only 1 enemy dead for 14s must NOT immediately chain into T2 push")
	AssertTrue(w.State.stickyFocusLane == nil, "stickyFocusLane must remain nil instead of chaining T1 -> T2 while behind")
end)

Test({
	id = "R29-ROSHAN-RANGED-PEEL-AT-35PCT",
	name = "R29: A ranged core at 35% HP (530/1520) inside the pit while the boss is >50% HP MUST peel out past leash even if no higher-HP ally is inside the pit",
	source = "R29 / mode_roshan_generic.lua",
}, function()
	local pitLoc = Vector(2860, -2765, 64)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 27 * 60 + 50, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 13, nw = 7300, hpPct = 0.35, maxHp = 1520, attackRange = 450, loc = Vector(2750, -2660, 64) },
			{ pid = 1, pos = 2, level = 13, nw = 7800, hpPct = 0.32, maxHp = 1650, attackRange = 550, loc = Vector(2700, -2620, 64) },
			{ pid = 2, pos = 3, level = 12, nw = 6000, hpPct = 0.30, maxHp = 1960, attackRange = 150, loc = Vector(2780, -2680, 64) },
			{ pid = 3, pos = 4, level = 12, nw = 4400, hpPct = 0.95, maxHp = 1220, attackRange = 575, loc = Vector(2200, -2100, 64) },
			{ pid = 4, pos = 5, level = 13, nw = 5400, hpPct = 0.95, maxHp = 1450, attackRange = 600, loc = Vector(2150, -2050, 64) },
		},
		enemies = {},
	})
	local bot = w.allies[1]
	-- Mock live pit boss unit at 60% HP
	local bossUnit = {
		IsNull = function() return false end,
		IsAlive = function() return true end,
		CanBeSeen = function() return true end,
		IsInvulnerable = function() return false end,
		IsBuilding = function() return false end,
		IsHero = function() return false end,
		IsCreep = function() return true end,
		GetTeam = function() return TEAM_NEUTRAL end,
		GetUnitName = function() return "npc_dota_roshan" end,
		GetLocation = function() return pitLoc end,
		GetHealth = function() return 5500 end,
		GetMaxHealth = function() return 9200 end,
		GetAttackTarget = function() return bot end,
		IsFacingLocation = function() return true end,
	}
	bot.GetNearbyCreeps = function() return { bossUnit } end
	bot.GetNearbyNeutralCreeps = function() return { bossUnit } end
	WORLD.allUnits = WORLD.allUnits or {}
	table.insert(WORLD.allUnits, bossUnit)
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	-- Force active attack decision matching live pit fight
	w.Strategy.EvaluateRoshanDecision = function()
		return { active = true, desire = 0.96, phase = "attack", roshanLoc = pitLoc, stagingLoc = Vector(2240, -2200, 64), isSolo = false, needHeal = false }
	end
	roshMode.GetDesire()
	local movedTo, attacked = nil, false
	bot.Action_MoveToLocation = function(_, loc) movedTo = loc end
	bot.Action_AttackUnit = function() attacked = true end
	roshMode.Think()
	AssertFalse(attacked, "Ranged core at 35% HP (530/1520) must NOT stand and attack the pit boss at 60% HP")
	AssertTrue(movedTo ~= nil and math.sqrt((movedTo.x - pitLoc.x)^2 + (movedTo.y - pitLoc.y)^2) >= 900,
		"Ranged core at 35% HP must peel out past boss leash (>=900u away from pit)")
end)

Test({
	id = "R29-SHARD-RESERVE-NEVER-STALLS-FINAL-RECIPE-OR-OOS",
	name = "R29: When an upgrade consumable is out of stock past 15m or only 1 final component remains, GeneralPurchase MUST NOT add +1400g phantom gold reserve",
	source = "R29 / purchase/shop_execution.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 40 * 60 + 40, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, level = 17, nw = 11400, loc = Vector(6000, 3000, 256) },
			{ pid = 1, pos = 2, level = 17, nw = 10600, loc = Vector(5800, 3200, 256) },
			{ pid = 2, pos = 3, level = 17, nw = 8900,  loc = Vector(6200, 3000, 256) },
			{ pid = 3, pos = 4, level = 17, nw = 7200,  loc = Vector(5900, 3100, 256) },
			{ pid = 4, pos = 5, level = 18, nw = 8500,  loc = Vector(5700, 3300, 256) },
		},
		enemies = {},
	})
	local ShopExec = require(GetScriptDirectory() .. '/FunLib/purchase/shop_execution')
	local bot = w.allies[3]
	bot.hasBuyShard = false
	bot.currBuyingItemInPurchaseList = "final_core_target"
	bot.currBuyingBasicItem = "final_core_scroll"
	bot.currBuyingBasicItemList = { "final_core_scroll" }
	bot.lastItemToBuy = "final_core_scroll"
	bot.SecretShop = false
	bot.GetGold = function() return 1540 end
	local bought = nil
	bot.ActionImmediate_PurchaseItem = function(_, nm) bought = nm; return PURCHASE_ITEM_SUCCESS end

	local origStock = _G.GetItemStockCount
	local origCost = _G.GetItemCost
	local origSecret = _G.IsItemPurchasedFromSecretShop
	_G.GetItemStockCount = function() return 0 end
	_G.GetItemCost = function(nm) return nm == "final_core_scroll" and 1450 or 0 end
	_G.IsItemPurchasedFromSecretShop = function() return false end

	local solver = {
		PopIfNoLongerNeeded = function() return "final_core_scroll" end,
		AntiSpamPurchase = function() return false end,
		ClearCurrBuyingBasicItemList = function() end,
		ComputeTargetPeakExtraSlots = function() return 0 end,
		IsOutfitConsumable = function() return false end,
	}
	local st = { botName = bot:GetUnitName(), itemCost = 1450, t3AlreadyDamaged = false, t3Check = 0 }
	ShopExec.GeneralPurchase(bot, st, solver, {})

	_G.GetItemStockCount = origStock
	_G.GetItemCost = origCost
	_G.IsItemPurchasedFromSecretShop = origSecret

	AssertEq(bought, "final_core_scroll",
		"1540g hero with only 1 final 1450g component left (or 0 upgrade stock past 15m) must purchase immediately instead of stalling at 2850g")
end)

Test({
	id = "R29-NO-PREMATURE-BUYBACK-WITH-3-BASE-ALLIES-AND-INTACT-RAX",
	name = "R29: A dead Lv18 hero MUST NOT prematurely burn buyback when 3 allies are already defending base, all T3/T4 towers are healthy, and enemies are not yet on High Ground",
	source = "R29 / chat_buyback_glyph.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 41 * 60 + 20, activeBotIdx = 3,
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		allies = {
			{ pid = 0, pos = 1, level = 18, nw = 11200, alive = false, respawnRemaining = 61, hasBuyback = false, loc = Vector(5800, 3000, 256) },
			{ pid = 1, pos = 2, level = 18, nw = 10900, alive = true,  hpPct = 0.85, loc = Vector(6000, 3400, 256) },
			{ pid = 2, pos = 3, level = 18, nw = 8900,  alive = false, respawnRemaining = 62, hasBuyback = true,  loc = Vector(6200, 2600, 128) },
			{ pid = 3, pos = 4, level = 17, nw = 7400,  alive = true,  hpPct = 0.80, loc = Vector(6100, 3500, 256) },
			{ pid = 4, pos = 5, level = 19, nw = 8500,  alive = true,  hpPct = 0.85, loc = Vector(6200, 3550, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 18, nw = 11200, loc = Vector(6200, 2200, 128) },
			{ pid = 6, pos = 2, level = 19, nw = 13700, loc = Vector(6100, 2100, 128) },
			{ pid = 7, pos = 3, level = 15, nw = 10200, loc = Vector(6300, 2300, 128) },
			{ pid = 8, pos = 4, level = 17, nw = 9800,  loc = Vector(6000, 2000, 128) },
			{ pid = 9, pos = 5, level = 16, nw = 9600,  loc = Vector(6250, 2150, 128) },
		},
	})
	WORLD.heightFn = function(v) return (v ~= nil and v.z ~= nil and v.z >= 250) and 256 or 128 end
	local bbLow = w.evalBuyback(w.allies[3])
	AssertFalse(bbLow, "Lv18 hero must NOT burn buyback while 3 allies are alive on intact T3 High Ground and enemies are still outside on low ground")
	-- Once >=2 enemies actually step onto High Ground plateau (z=256), buyback MUST trigger!
	w.enemies[1]._loc = Vector(5850, 3450, 256)
	w.enemies[2]._loc = Vector(5900, 3400, 256)
	local bbHG = w.evalBuyback(w.allies[3])
	AssertTrue(bbHG, "Once >=2 enemies actually breach onto our High Ground plateau, buyback MUST be allowed")
end)
