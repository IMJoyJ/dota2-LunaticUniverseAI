-- Suite 47: Iter-31 regressions
-- Covers:
--  1. Own-jungle bounty rune reach covers the full 5400u safelane-to-bounty corridor on BOTH Radiant and Dire
--     so Pos 4/5 supports actively pick up 4:00/8:00/12:00+ bounties instead of leaving stacked runes uncollected!
--  2. Tormentor march-arrival wait: when 2-3 fast full-HP allies arrive at Tormentor first while healthy
--     teammates are actively marching across the map (undamaged pit, zero battered heroes), wait up to 32s
--     instead of aborting at 14s and wasting the whole 5-man march (while preserving 5.5s abort when battered!).

Test({
	id = "R31-OWN-BOUNTY-REACHES-5400U-SAFELANE-SUPPORT",
	name = "R31: Pos 5 support standing 5400u away in safelane MUST claim own-jungle 4:00/8:00+ bounty rune (>=0.855) on both Dire and Radiant",
	source = "R31 / rune/rune_desire.lua",
}, function()
	local function checkTeamBounty(myTeam, bountySpot, bountyLoc, supLoc, carryLoc, midLoc, offLoc, pos4Loc)
		local w = BuildWorld({
			myTeam = myTeam, time = 4 * 60 + 8, activeBotIdx = 5,
			laneFrontLoc = {
				[myTeam] = {
					[LANE_TOP] = (myTeam == TEAM_DIRE) and carryLoc or offLoc,
					[LANE_MID] = midLoc,
					[LANE_BOT] = (myTeam == TEAM_DIRE) and offLoc or carryLoc,
				},
			},
			allies = {
				{ pid = 0, pos = 1, lane = (myTeam == TEAM_DIRE) and LANE_TOP or LANE_BOT, level = 5, nw = 2300, hpPct = 0.92, loc = carryLoc },
				{ pid = 1, pos = 2, lane = LANE_MID, level = 7, nw = 2400, hpPct = 0.90, loc = midLoc },
				{ pid = 2, pos = 3, lane = (myTeam == TEAM_DIRE) and LANE_BOT or LANE_TOP, level = 5, nw = 2200, hpPct = 0.90, loc = offLoc },
				{ pid = 3, pos = 4, lane = (myTeam == TEAM_DIRE) and LANE_BOT or LANE_TOP, level = 4, nw = 1400, hpPct = 0.90, loc = pos4Loc },
				{ pid = 4, pos = 5, lane = (myTeam == TEAM_DIRE) and LANE_TOP or LANE_BOT, level = 5, nw = 1500, hpPct = 0.92, loc = supLoc },
			},
			enemies = {
				{ pid = 5, pos = 3, level = 5, nw = 2500, loc = Vector(carryLoc.x + 400, carryLoc.y - 300, 128) },
				{ pid = 6, pos = 4, level = 4, nw = 1600, loc = Vector(carryLoc.x + 500, carryLoc.y - 450, 128) },
			},
		})
		local origGetLoc = _G.GetRuneSpawnLocation
		local origGetStat = _G.GetRuneStatus
		local origGetType = _G.GetRuneType
		_G.GetRuneSpawnLocation = function(r)
			if r == bountySpot then return bountyLoc end
			return origGetLoc(r)
		end
		_G.GetRuneStatus = function(r)
			if r == bountySpot then return RUNE_STATUS_AVAILABLE end
			return RUNE_STATUS_MISSING
		end
		_G.GetRuneType = function(r)
			if r == bountySpot then return RUNE_BOUNTY end
			return RUNE_INVALID
		end
		local runeMode = w.loadMode("mode_rune_generic.lua")
		local dAvail = runeMode.GetDesire()
		_G.GetRuneStatus = function(r)
			if r == bountySpot then return RUNE_STATUS_UNKNOWN end
			return RUNE_STATUS_MISSING
		end
		local dUnk = runeMode.GetDesire()
		_G.GetRuneSpawnLocation = origGetLoc
		_G.GetRuneStatus = origGetStat
		_G.GetRuneType = origGetType
		AssertTrue(dAvail >= 0.855,
			string.format("Team %d Pos 5 at 5400u must claim AVAILABLE own bounty (>=0.855), got %.3f", myTeam, dAvail or 0))
		AssertTrue(dUnk >= 0.850,
			string.format("Team %d Pos 5 at 5400u must check UNKNOWN own bounty at 8:08 (>=0.850), got %.3f", myTeam, dUnk or 0))
	end

	checkTeamBounty(TEAM_DIRE, RUNE_BOUNTY_1, Vector(-996, 4431, 128),
		Vector(-6300, 5000, 128), Vector(-6150, 5100, 128), Vector(900, 600, 128), Vector(6100, -4500, 128), Vector(6000, -4700, 128))
	checkTeamBounty(TEAM_RADIANT, RUNE_BOUNTY_2, Vector(595, -4660, 128),
		Vector(5950, -5200, 128), Vector(5800, -5100, 128), Vector(-900, -700, 128), Vector(-6100, 4200, 128), Vector(-6000, 4400, 128))
end)

Test({
	id = "R31-TORMENTOR-NO-14S-ABORT-WHILE-HEALTHY-ALLIES-MARCHING",
	name = "R31: Undamaged Tormentor with 2 full-HP early arrivers waiting for 3 marching teammates MUST NOT abort at 16s (still fast-aborts when battered)",
	source = "R31 / strategy/tormentor_decision.lua",
}, function()
	local pitLoc = Vector(7744, -6208, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 23 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 15, nw = 10500, hp = 2400, maxHp = 2400, armor = 18, atkDmg = 220, spa = 0.68, loc = Vector(7500, -5600, 128) },
			{ pid = 1, pos = 2, level = 15, nw = 10000, hp = 2200, maxHp = 2200, armor = 16, atkDmg = 200, spa = 0.75, loc = Vector(7400, -5500, 128) },
			{ pid = 2, pos = 3, level = 14, nw = 9200,  hp = 2300, maxHp = 2300, armor = 18, atkDmg = 180, spa = 0.80, loc = Vector(6500, -1800, 128) },
			{ pid = 3, pos = 4, level = 13, nw = 6200,  hp = 1850, maxHp = 1850, armor = 14, atkDmg = 140, spa = 0.90, loc = Vector(6400, -1500, 128) },
			{ pid = 4, pos = 5, level = 13, nw = 6000,  hp = 1750, maxHp = 1750, armor = 14, atkDmg = 135, spa = 0.90, loc = Vector(6200, -1200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 11, nw = 6200, alive = false, respawn = 30, loc = Vector(-4000, -4000, 128) },
			{ pid = 6, pos = 2, level = 11, nw = 5500, loc = Vector(-3000, -3000, 128) },
			{ pid = 7, pos = 3, level = 10, nw = 5400, loc = Vector(-3500, 3000, 128) },
			{ pid = 8, pos = 4, level = 9,  nw = 4200, alive = false, respawn = 25, loc = Vector(-3000, -3500, 128) },
			{ pid = 9, pos = 5, level = 9,  nw = 4000, alive = false, respawn = 25, loc = Vector(-3200, -3200, 128) },
		},
	})
	-- Force into attack phase right as the first 2 fast arrivers reach the pit while 3 teammates are still marching
	w.State.tormentorDriverLastTick = DotaTime()
	w.State.tormentorLockActive = true
	w.State.tormentorStage = "attack"
	w.State.tormentorAttackEnteredAt = DotaTime() - 10
	w.State.tormentorPitArrivedAt = DotaTime()
	w.State.tormentorGatherStartedAt = DotaTime() - 25

	-- Keep pit tile fogged so MonitorTormentorLifecycle doesn't mark an unmocked pit as dead
	local origVis = _G.IsLocationVisible
	_G.IsLocationVisible = function(loc)
		if loc ~= nil and loc.x > 6500 and loc.y < -5000 then return false end
		return origVis(loc)
	end

	-- First tick starts regroup stall timer; 18s later (>14s old limit, <32s new limit) MUST NOT abort!
	local dec1 = w.Strategy.EvaluateTormentorDecision(w.allies[1])
	AssertTrue(dec1.active, "Initial attack-phase wait for marching teammates must stay active (phase=" .. tostring(dec1.phase) .. ")")
	WORLD.time = WORLD.time + 18.0
	w.State.tormentorDriverLastTick = WORLD.time
	local dec2 = w.Strategy.EvaluateTormentorDecision(w.allies[1])
	AssertTrue(dec2.active and dec2.phase ~= "abort_too_weak",
		string.format("Full-HP early arrivers waiting for 3 marching teammates must NOT abort at 18s (active=%s phase=%s)", tostring(dec2.active), tostring(dec2.phase)))

	-- Now simulate both pit fighters getting battered (<35% HP): MUST fast-abort within 6s!
	w.allies[1]._hp = 350
	w.allies[2]._hp = 320
	WORLD.time = WORLD.time + 0.5
	w.State.tormentorDriverLastTick = WORLD.time
	w.State.tormentorRegroupStallAt = WORLD.time - 6.0
	local dec3 = w.Strategy.EvaluateTormentorDecision(w.allies[1])
	_G.IsLocationVisible = origVis
	AssertTrue(not dec3.active and dec3.phase == "abort_low_hp",
		string.format("Battered pit fighters (<35%% HP) must still fast-abort (active=%s phase=%s)", tostring(dec3.active), tostring(dec3.phase)))
end)

Test({
	id = "R31-BUYBACK-SURPLUS-PROMOTES-CHEAPER-COMPONENT",
	name = "R31: Late-game core with damaged T3 + ready buyback promotes affordable sub-component above buyback and drops phantom NW/40 bloat",
	source = "R31 / purchase/shop_execution.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 70 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 28, nw = 31000, hpPct = 1.0, loc = Vector(4000, 4000, 128) },
			{ pid = 1, pos = 2, level = 27, nw = 28000, hpPct = 1.0, loc = Vector(3500, 3500, 128) },
			{ pid = 2, pos = 3, level = 26, nw = 24000, hpPct = 1.0, loc = Vector(3000, 3000, 128) },
			{ pid = 3, pos = 4, level = 24, nw = 18000, hpPct = 1.0, loc = Vector(3200, 3200, 128) },
			{ pid = 4, pos = 5, level = 23, nw = 16000, hpPct = 1.0, loc = Vector(3400, 3400, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 28, nw = 30000, loc = Vector(-4000, -4000, 128) },
		},
	})
	local bot = w.allies[1]
	bot._gold = 4500
	bot.GetGold = function() return bot._gold end
	bot.GetBuybackCooldown = function() return 0 end
	bot.GetBuybackCost = function() return 2500 end
	bot.DistanceFromFountain = function() return 4000 end
	bot.DistanceFromSecretShop = function() return 4000 end
	bot.SetNextItemPurchaseValue = function() end
	bot.SecretShop = false
	local bought = {}
	bot.ActionImmediate_PurchaseItem = function(_, name)
		bought[#bought + 1] = name
		return PURCHASE_ITEM_SUCCESS
	end

	local origCost = _G.GetItemCost
	local origSecret = _G.IsItemPurchasedFromSecretShop
	local origGetTower = _G.GetTower
	local costs = { comp_heavy = 2800, comp_mid = 1200, scroll_recipe = 600, target_major = 4600 }
	_G.GetItemCost = function(n) return costs[n] or origCost(n) end
	_G.IsItemPurchasedFromSecretShop = function(n) return n == "comp_heavy" end
	-- Damaged T3 (<45% HP) with a fallen T2 triggers buyback reserve
	_G.GetTower = function(tm, slot)
		if tm == TEAM_DIRE and slot == 2 then
			return { IsAlive = function() return true end, GetHealth = function() return 500 end, GetMaxHealth = function() return 2500 end }
		elseif tm == TEAM_DIRE and slot == 1 then
			return nil
		end
		return origGetTower(tm, slot)
	end

	local ShopExec = require("FunLib/purchase/shop_execution")
	local solver = {
		PopIfNoLongerNeeded = function(b) return b.currBuyingBasicItemList[#b.currBuyingBasicItemList] end,
		AntiSpamPurchase = function() return false end,
		StillNeeds = function() return true end,
		ComputeTargetPeakExtraSlots = function() return 1 end,
		IsOutfitConsumable = function() return false end,
		ClearCurrBuyingBasicItemList = function(b)
			b.currBuyingBasicItem = nil
			b.currBuyingBasicItemList[#b.currBuyingBasicItemList] = nil
		end,
	}

	bot.currBuyingItemInPurchaseList = "target_major"
	bot.currBuyingBasicItemList = { "scroll_recipe", "comp_mid", "comp_heavy" }
	bot.currBuyingBasicItem = "comp_heavy"
	bot.hasBuyShard = true
	local st = { botName = bot:GetUnitName(), itemCost = 2800, botWorth = 31000, t3AlreadyDamaged = false, t3Check = -90 }

	-- 1) At 4500g (bbCost=2500 -> reserve 2650, surplus 1850g): MUST promote & buy comp_mid(1200) immediately!
	ShopExec.GeneralPurchase(bot, st, solver, {})
	AssertEq(bought[1], "comp_mid", "Core with 4500g and 2500g buyback must promote and buy affordable 1200g sub-component immediately")

	-- 2) Remaining: { scroll_recipe(600), comp_heavy(2800) }. At 5480g (>= 2800 + 2500 + 150 = 5450g, BELOW old 5775g NW/40 bloat!):
	--    MUST activate SecretShop=true cleanly instead of staying locked!
	bot._gold = 5480
	bot.currBuyingBasicItem = "comp_heavy"
	st.itemCost = 2800
	ShopExec.GeneralPurchase(bot, st, solver, {})
	_G.GetItemCost = origCost
	_G.IsItemPurchasedFromSecretShop = origSecret
	_G.GetTower = origGetTower
	AssertTrue(bot.SecretShop == true, "Core at 5480g (>= 2800 + 2500 + 150) must unlock SecretShop without phantom NW/40 bloat")
end)

Test({
	id = "R31-ROSHAN-CLIFF-SUPPORT-NEVER-BLOCKS-BATTERED-ABORT",
	name = "R31: Full-HP support stuck 1460u behind pit cliff must NEVER block squad_battered abort when 3 fighters drop <36% HP or pit stalls >=65s",
	source = "R31 / strategy/roshan.lua + mode_roshan_generic.lua",
}, function()
	local roshLoc = Vector(2860, -2765, 64)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 47 * 60 + 30, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, level = 22, nw = 18000, hp = 820,  maxHp = 2900, atkDmg = 210, spa = 0.70, loc = Vector(1930, -1910, 64) }, -- 28% HP peeled to river mouth (1260u)
			{ pid = 1, pos = 2, level = 22, nw = 17500, hp = 560,  maxHp = 2500, atkDmg = 180, spa = 0.85, loc = Vector(2350, -2270, 64) }, -- 22% HP (710u)
			{ pid = 2, pos = 3, level = 21, nw = 15500, hp = 530,  maxHp = 2400, atkDmg = 160, spa = 0.90, loc = Vector(2320, -2360, 64) }, -- 22% HP (670u)
			{ pid = 3, pos = 4, level = 20, nw = 12000, hp = 820,  maxHp = 2000, atkDmg = 110, spa = 0.95, loc = Vector(2570, -2450, 64) }, -- 41% HP (430u)
			{ pid = 4, pos = 5, level = 20, nw = 11500, hp = 1680, maxHp = 1680, atkDmg = 135, spa = 0.90, loc = Vector(1440, -3104, 64) }, -- 100% HP stuck 1460u behind SW cliff!
		},
		enemies = {
			{ pid = 5, pos = 1, level = 21, nw = 17000, loc = Vector(-5000, -5000, 128) },
			{ pid = 6, pos = 2, level = 21, nw = 16000, loc = Vector(-5200, -4800, 128) },
			{ pid = 7, pos = 3, level = 20, nw = 15000, loc = Vector(-4800, -5200, 128) },
			{ pid = 8, pos = 4, level = 18, nw = 10000, loc = Vector(-5100, -5100, 128) },
			{ pid = 9, pos = 5, level = 18, nw = 9500,  loc = Vector(-4900, -4900, 128) },
		},
	})
	w.State.roshanLiveUnit = {
		IsNull = function() return false end,
		IsAlive = function() return true end,
		GetHealth = function() return 9200 end,
		GetMaxHealth = function() return 12100 end,
		GetLocation = function() return roshLoc end,
		GetUnitName = function() return "npc_dota_roshan" end,
	}
	w.State.roshanCampaign = {
		active = true, startedAt = WORLD.time - 50, startPitSide = "bot",
		reason = "rosh_window", stage = "attack", attackStartedAt = WORLD.time - 45,
		pitEngagedAt = WORLD.time - 40, gatherStartedAt = WORLD.time - 50, healFlags = {},
	}
	local dec = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(not dec.active and dec.reason == "squad_battered",
		string.format("3 battered fighters (<36%% HP) with only a 100%% HP support 1460u behind cliff must abort squad_battered (active=%s reason=%s)",
			tostring(dec.active), tostring(dec.reason)))

	-- Also verify 65s pitEngagedAt stall breaker aborts even if everyone is >45% HP when Roshan >35% HP!
	for i = 1, 5 do w.allies[i]._hp = w.allies[i]._maxHp end
	w.State.roshanCampaign = {
		active = true, startedAt = WORLD.time - 80, startPitSide = "bot",
		reason = "rosh_window", stage = "attack", attackStartedAt = WORLD.time - 75,
		pitEngagedAt = WORLD.time - 68, gatherStartedAt = WORLD.time - 80, healFlags = {},
	}
	WORLD.time = WORLD.time + 0.5
	local decStall = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(not decStall.active and decStall.reason == "squad_battered",
		string.format("Pit stalled >=65s with Roshan >35%% HP must abort squad_battered (active=%s reason=%s)",
			tostring(decStall.active), tostring(decStall.reason)))

	-- Also verify open-river-mouth routing from SW cliff (1440, -3104) targets pitWatchLoc (2240, -2200), NOT raw (2860, -2765)!
	w.State.roshanCampaign = {
		active = true, startedAt = WORLD.time - 10, startPitSide = "bot",
		reason = "rosh_window", stage = "attack", attackStartedAt = WORLD.time - 8,
		pitEngagedAt = nil, gatherStartedAt = WORLD.time - 10, healFlags = {},
	}
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	local movedLoc = nil
	w.allies[5].Action_MoveToLocation = function(_, loc) movedLoc = loc end
	roshMode.GetDesire()
	roshMode.Think()
	AssertTrue(movedLoc ~= nil and movedLoc.x < 2450 and movedLoc.y > -2450,
		string.format("Hero at SW cliff (1440,-3104) approaching Bot-Right pit must route via open river mouth (2240,-2200), got (%s,%s)",
			tostring(movedLoc and movedLoc.x), tostring(movedLoc and movedLoc.y)))
end)

Test({
	id = "R31-FULL-9-HERO-STASH-ALLOWS-ACTIVE-RECIPE-COMPONENT",
	name = "R31: A 9/9-slotted hero with empty Stash (0..4/6) MUST be allowed to buy active target recipe components into Stash instead of returning -99",
	source = "R31 / aba_global_overrides.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 56 * 60, activeBotIdx = 1,
		allies = { { pos = 5, level = 24, nw = 14500, loc = Vector(2000, 2000, 128) } },
		enemies = { { pos = 1, level = 25, loc = Vector(-4000, -4000, 128) } },
	})
	local function mk(nm)
		return { IsNull = function() return false end, GetName = function() return nm end, IsCombineLocked = function() return false end }
	end
	local inv = {}
	for s = 0, 8 do inv[s] = mk("slot_" .. tostring(s)) end
	local bot = w.allies[1]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.DistanceFromFountain = function() return 5000 end
	bot.DistanceFromSecretShop = function() return 4000 end
	bot.currBuyingItemInPurchaseList = "major_upgrade_target"
	bot.currBuyingBasicItem = "active_comp_1"

	-- Active recipe component into empty Stash MUST succeed even when hero 0..8 is 9/9 full!
	local resActive = bot:ActionImmediate_PurchaseItem("active_comp_1")
	AssertEq(resActive, PURCHASE_ITEM_SUCCESS, "Active recipe component into empty Stash (stashOcc<5) must succeed even at 9/9 hero slots")

	-- Non-recipe extra item when 9/9 full MUST still be blocked (-99)!
	local resExtra = bot:ActionImmediate_PurchaseItem("random_extra_junk")
	AssertEq(resExtra, -99, "Non-recipe extra purchase when hero 0..8 is 9/9 full must stay blocked (-99)")
end)

Test({
	id = "R31-INTACT-T3-AND-RECIPE-FINISH-UNLOCK-LATE-BUYBACK",
	name = "R31: At 60m with intact T3s (or 1 component + recipe completing major item with >=40% buyback left), core MUST NOT freeze gold",
	source = "R31 / purchase/shop_execution.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 60 * 60, activeBotIdx = 1,
		allies = { { pid = 0, pos = 1, level = 26, nw = 22000, hpPct = 1.0, loc = Vector(2000, 2000, 128) } },
		enemies = { { pid = 5, pos = 1, level = 26, nw = 22000, loc = Vector(-4000, -4000, 128) } },
	})
	local bot = w.allies[1]
	bot._gold = 2600
	bot.GetGold = function() return bot._gold end
	bot.GetBuybackCooldown = function() return 0 end
	bot.GetBuybackCost = function() return 1900 end
	bot.DistanceFromFountain = function() return 4000 end
	bot.DistanceFromSecretShop = function() return 4000 end
	bot.SetNextItemPurchaseValue = function() end
	bot.SecretShop = false
	bot.hasBuyShard = true

	local origCost = _G.GetItemCost
	local origSecret = _G.IsItemPurchasedFromSecretShop
	local origGetTower = _G.GetTower
	local costs = { comp_edge = 2200, scroll_recipe = 250, major_edge = 5450 }
	_G.GetItemCost = function(n) return costs[n] or origCost(n) end
	_G.IsItemPurchasedFromSecretShop = function(n) return n == "comp_edge" end
	-- All T3s intact at 100% HP
	_G.GetTower = function()
		return { IsAlive = function() return true end, GetHealth = function() return 2500 end, GetMaxHealth = function() return 2500 end }
	end

	local ShopExec = require("FunLib/purchase/shop_execution")
	local solver = {
		PopIfNoLongerNeeded = function(b) return b.currBuyingBasicItemList[#b.currBuyingBasicItemList] end,
		AntiSpamPurchase = function() return false end,
		StillNeeds = function() return true end,
		ComputeTargetPeakExtraSlots = function() return 1 end,
		IsOutfitConsumable = function() return false end,
		ClearCurrBuyingBasicItemList = function(b)
			b.currBuyingBasicItem = nil
			b.currBuyingBasicItemList[#b.currBuyingBasicItemList] = nil
		end,
	}

	bot.currBuyingItemInPurchaseList = "major_edge"
	bot.currBuyingBasicItemList = { "scroll_recipe", "comp_edge" }
	bot.currBuyingBasicItem = "comp_edge"
	local st = { botName = bot:GetUnitName(), itemCost = 2200, botWorth = 22000, t3AlreadyDamaged = false, t3Check = -90 }

	-- 1) At 60m with all T3s intact, 2600g core MUST immediately activate SecretShop for 2200g piece!
	ShopExec.GeneralPurchase(bot, st, solver, {})
	AssertTrue(bot.SecretShop == true, "Core at 60m with intact T3s and 2600g must NOT freeze on 2200g Secret Shop piece")

	-- 2) Even WITH damaged T3, when 1 component (2200) + recipe (250) = 2450g completes the item and gold=3400 >= 2450 + 0.40*(1900+150)=3270:
	bot.SecretShop = false
	bot._gold = 3400
	st.t3AlreadyDamaged = true
	st.t3Check = WORLD.time
	ShopExec.GeneralPurchase(bot, st, solver, {})
	_G.GetItemCost = origCost
	_G.IsItemPurchasedFromSecretShop = origSecret
	_G.GetTower = origGetTower
	AssertTrue(bot.SecretShop == true, "Core with 3400g completing 1-piece+recipe item (2450g) while keeping >=40% buyback must unlock SecretShop")
end)

Test({
	id = "R31-LATE-TORMENTOR-NO-ENEMY-HALF-POWERPLAY-DETOUR",
	name = "R31: Soft Tormentor past 30m MUST NOT yank 5 allies off an enemy-half 5v3 powerplay (or at 53m when <=1 ally lacks upgrade shard)",
	source = "R31 / strategy/tormentor_decision.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 53 * 60 + 12, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 25, nw = 18000, hpPct = 1.0, loc = Vector(-6100, 200, 128) },
			{ pid = 1, pos = 2, level = 25, nw = 18500, hpPct = 1.0, loc = Vector(-5900, 400, 128) },
			{ pid = 2, pos = 3, level = 24, nw = 16500, hpPct = 1.0, loc = Vector(-5800, 300, 128) },
			{ pid = 3, pos = 4, level = 22, nw = 11000, hpPct = 1.0, loc = Vector(-5700, 500, 128) },
			{ pid = 4, pos = 5, level = 22, nw = 11500, hpPct = 1.0, loc = Vector(-5600, 600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 25, nw = 19000, alive = false, respawn = 55, loc = Vector(-6000, -5000, 128) },
			{ pid = 6, pos = 2, level = 24, nw = 17500, loc = Vector(-5000, -4500, 128) },
			{ pid = 7, pos = 3, level = 24, nw = 17000, loc = Vector(-4800, -4200, 128) },
			{ pid = 8, pos = 4, level = 21, nw = 10500, loc = Vector(-5200, -4800, 128) },
			{ pid = 9, pos = 5, level = 21, nw = 10000, alive = false, respawn = 45, loc = Vector(-5500, -5000, 128) },
		},
	})
	w.State.tormentorDriverLastTick = WORLD.time
	w.State.tormentorKilledCount = 1
	w.State.tormentorLastKillTime = 24 * 60
	w.State.tormentorLockActive = false
	w.Strategy.UpdateTracker()
	local lock = w.Strategy.GetTormentorLockLevel()
	AssertEq(lock, "none", "Soft Tormentor at 53m while all 5 allies are on enemy half with 2 enemies dead must return 'none'")
end)
