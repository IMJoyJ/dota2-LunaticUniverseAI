-- Suite 54: Iter-40 regressions (melee Radiant small-camp early stack timing, stale stacked memory clear at 500u staging)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R38-MELEE-RADIANT-SMALL-STACK-EARLY-PULLOUT",
	name = "Iter40: A slow 150-range melee Pos 5 (285 MS) stacking Radiant Small Camp (stackStart=55.2) MUST pull out by 54.0s (1.25s early) once aggroed so 500-range neutral creeps clear the spawn box before :00",
	source = "Iter40 / aba_stack_pull.lua (melee effStackStart = stackStart - 1.25)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 53.6, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 900, level = 2, hpPct = 0.85, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 950, level = 3, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 900, level = 2, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 700, level = 2, hpPct = 0.85, atkRange = 150, moveSpeed = 285, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400, atkRange = 500 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d = SP.GetDesire(w.allies[5])
	AssertGe(d, 0.85, "Melee Pos 5 must commit to stacking Radiant Small Camp at 1:53.6")
	SP.Think(w.allies[5]) -- approach -> aggro -> issues attack at 1:53.6
	-- 0.45s later (1:54.05), neutral has hit melee Pos 5 -> MUST immediately sprint East out of spawn box (pull_out)!
	WORLD.time = 1 * 60 + 54.05
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	local pullDest = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) pullDest = pt end
	SP.Think(w.allies[5])
	AssertTrue(pullDest ~= nil, "Melee Pos 5 aggroed at 1:54.05 MUST immediately start pull_out instead of waiting until 1:55.0")
	AssertTrue(pullDest.x > smallLoc.x + 800,
		string.format("Melee Pos 5 pull_out destination MUST project far East along stack ray (got x=%.0f, camp x=%.0f)", pullDest.x, smallLoc.x))
end)

Test({
	id = "R38-FAILED-SMALL-STACK-CLEARS-STALE-MEMORY-AT-STAGING",
	name = "Iter40: If a previous Small Camp stack failed and Pos 5 stands at the 500u staging point seeing only 3 neutrals, aba_stack_pull MUST clear stale stacked memory and re-stack at :48 instead of fake-pulling",
	source = "Iter40 / aba_stack_pull.lua (535u live-vision clear of SharedSmallCampStacked)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 53.6, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 900, level = 2, hpPct = 0.85, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 950, level = 3, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 900, level = 2, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 700, level = 2, hpPct = 0.85, atkRange = 150, moveSpeed = 285, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 500, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 500, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- Simulate a stack attempt whose pull_out finishes past 2:00.1 (setting SharedSmallCampStacked = 2),
	-- even though the camp STILL only has 3 creeps!
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	WORLD.time = 1 * 60 + 54.05
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- enters pull_out
	WORLD.time = 2 * 60 + 1.5
	SP.GetDesire(w.allies[5]) -- finishes pull_out and sets SharedSmallCampStacked = 2

	-- At 2:48, Pos 5 stands 500u away from Small Camp with vision of the 3 unstacked creeps:
	WORLD.time = 2 * 60 + 48.0
	w.allies[5]._loc = Vector(smallLoc.x + 500, smallLoc.y, 136)
	w.allies[5].WasRecentlyDamagedByCreep = function() return false end
	local d2, r2 = SP.GetDesire(w.allies[5])
	AssertEq(r2, "support_jungle_stack",
		string.format("Seeing only 3 neutrals at 500u staging MUST clear stale stacked flag and re-stack at 2:48 (got d=%.2f reason=%s)", d2 or 0, tostring(r2)))
end)

Test({
	id = "R38-MELEE-RADIANT-SMALL-STACK-MELEE-NEUTRALS-WAIT-STANDARD-TIME",
	name = "Iter40: A melee Pos 5 stacking pure-melee neutrals (100 range) in Radiant Small Camp MUST NOT pull out early at 54.05s (would leash back at 59.0s); it waits until standard 55.0s+ before sprinting East",
	source = "Iter40 / aba_stack_pull.lua (maxNeutRange-gated meleeRangedShift)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 53.8, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 900, level = 2, hpPct = 0.85, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 950, level = 3, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 900, level = 2, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 700, level = 2, hpPct = 0.85, atkRange = 150, moveSpeed = 285, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400, atkRange = 100 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 325, maxHp = 325, atkRange = 100 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 280, maxHp = 280, atkRange = 100 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	WORLD.time = 1 * 60 + 54.05
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	local earlyPull = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) earlyPull = pt end
	SP.Think(w.allies[5])
	AssertTrue(earlyPull == nil or earlyPull.x < smallLoc.x + 800,
		"Melee Pos 5 stacking pure-melee neutrals MUST NOT sprint away at 54.05s (causes 59.0s leash-back)")
	WORLD.time = 1 * 60 + 55.10
	local onTimePull = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) onTimePull = pt end
	SP.Think(w.allies[5])
	AssertTrue(onTimePull ~= nil and onTimePull.x > smallLoc.x + 800,
		string.format("Melee Pos 5 stacking pure-melee neutrals MUST sprint East at 55.10s (got %s)", tostring(onTimePull)))
end)

Test({
	id = "R38-STACK-PULL-SUPPRESSES-ISFARMING-NO-SPELL-NUKE",
	name = "Iter40: While Pos 5 is executing a stack/pull aggro swing on a neutral creep, J.IsFarming(bot) MUST return false so BotLib farming AoE/stun spells never nuke or stun-lock the small camp",
	source = "Iter40 / jmz/modes_items.lua & aba_stack_pull.lua (__luaStackPullNoFarm)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 54.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1800, level = 5, hpPct = 0.85, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 4, hpPct = 0.95, atkRange = 150, moveSpeed = 300, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400, atkRange = 100 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 325, maxHp = 325, atkRange = 100 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local J = require(GetScriptDirectory() .. "/FunLib/jmz_func")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	w.allies[5]._attackTarget = WORLD.neutralCreeps[1]
	AssertFalse(J.IsFarming(w.allies[5]), "J.IsFarming MUST be false during active stack/pull so hero BotLib farming spells cannot nuke/stun the camp")
	SP.OnEnd(w.allies[5])
	AssertTrue(J.IsFarming(w.allies[5]), "J.IsFarming MUST return true again once stack/pull finishes")
end)

Test({
	id = "R38-TOWER-SAFE-SALVE-PULLBACK-NOT-CLAMPED-BY-RETREAT-CAP",
	name = "Iter40: A 26%-HP core near allied T1 holding an unused healing consumable blocked by enemies at 980u MUST keep Retreat >= 0.85 to step past 1220u and drink it instead of getting clamped to 0.50",
	source = "Iter40 / retreat/retreat_desire.lua (_needFlaskPullback bypasses 0.50 tower cap)",
}, function()
	local t1 = Vector(4900, -6100, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1700, level = 5, hpPct = 0.26, maxHp = 1000, hasHealingSalve = true, loc = Vector(t1.x + 150, t1.y + 80, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.90, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 4, hpPct = 0.80, loc = Vector(t1.x - 100, t1.y + 100, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1800, level = 5, loc = Vector(-6200, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2200, level = 6, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2200, level = 5, atkRange = 150, loc = Vector(t1.x + 150 + 980, t1.y + 80, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1600, level = 4, atkRange = 150, loc = Vector(t1.x + 150 + 1020, t1.y + 80, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, loc = Vector(-6100, 4700, 128) },
		},
	})
	local RetDesire = require(GetScriptDirectory() .. "/FunLib/retreat/retreat_desire")
	local st = { fRetreatFromRoshanTime = 0, fCurrentRunTime = 0, fShouldRunTime = 0, fRetreatHoldUntil = -90, fRetreatHoldDesire = 0, bHardStay = false }
	local d = RetDesire.GetDesire(w.allies[1], st)
	AssertGe(d, 0.85, string.format("Low-HP laner holding unused healing consumable blocked by enemies at 980u MUST keep Retreat >= 0.85 to step back and drink (got %.2f)", d))
end)

Test({
	id = "R38-ROSHAN-LONG-MELEE-SUPPORT-ENTERS-PIT-TO-TANK",
	name = "Iter40: An extended-reach melee Pos 5 tank (350u attack range) during committed Roshan MUST walk inside the pit to tank instead of getting misclassified as a ranged caster watcher at pitWatchLoc",
	source = "Iter40 / mode_roshan_generic.lua (isMeleeHero <= 355)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 28 * 60 + 10, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, nw = 9500, level = 14, hpPct = 0.70, maxHp = 1650, atkRange = 500, loc = Vector(2760, -2670, 64) },
			{ pid = 1, pos = 2, nw = 9800, level = 15, hpPct = 0.80, maxHp = 1620, atkRange = 550, loc = Vector(2720, -2640, 64) },
			{ pid = 2, pos = 3, nw = 9400, level = 14, hpPct = 0.75, maxHp = 1850, atkRange = 600, loc = Vector(2740, -2660, 64) },
			{ pid = 3, pos = 4, nw = 5600, level = 13, hpPct = 0.85, maxHp = 1400, atkRange = 675, loc = Vector(2250, -2210, 64) },
			{ pid = 4, pos = 5, nw = 5400, level = 12, hpPct = 1.00, maxHp = 1780, atkDmg = 105, spa = 1.6, atkRange = 350, loc = Vector(2300, -2260, 64) },
		},
		enemies = {},
	})
	local pit = w.J.GetCurrentRoshanLocation()
	w.spawnRoshan(0.85)
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 15, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	local des = roshMode.GetDesire()
	AssertGe(des, 0.90, "Committed Roshan must be active for extended-reach melee Pos 5 tank")
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "Extended-reach melee Pos 5 tank must move inside the pit")
	local dToPit = math.sqrt((movedTo.x - pit.x) ^ 2 + (movedTo.y - pit.y) ^ 2)
	AssertLe(dToPit, 200, string.format("350u melee Pos 5 tank MUST enter deep into Roshan pit to tank (got dist=%.0fu from pit)", dToPit))
end)

Test({
	id = "R38-ROSHAN-RANGED-CORE-STAYS-OUTSIDE-350U-SLAM-INSIDE-PIT",
	name = "Iter40: A 550-range core entering/fighting Roshan with a melee tank holding aggro MUST stand near the inner pit rim (~355u, inside pit yet outside 350u AoE Slam) instead of hugging 110u",
	source = "Iter40 / mode_roshan_generic.lua (PickRangedPitRimSpot anti-Slam positioning)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 28 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 9500, level = 14, hpPct = 0.85, maxHp = 1650, atkRange = 550, loc = Vector(2280, -2240, 64) },
			{ pid = 1, pos = 2, nw = 9800, level = 15, hpPct = 0.90, maxHp = 1620, atkRange = 550, loc = Vector(2610, -2540, 64) },
			{ pid = 2, pos = 3, nw = 9400, level = 14, hpPct = 0.85, maxHp = 1850, atkRange = 600, loc = Vector(2620, -2530, 64) },
			{ pid = 3, pos = 4, nw = 5600, level = 13, hpPct = 0.90, maxHp = 1400, atkRange = 675, loc = Vector(2240, -2200, 64) },
			{ pid = 4, pos = 5, nw = 5400, level = 12, hpPct = 1.00, maxHp = 1850, atkRange = 350, loc = Vector(2860, -2765, 64) },
		},
		enemies = {},
	})
	local pit = w.J.GetCurrentRoshanLocation()
	w.spawnRoshan(0.85)
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 15, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	roshMode.GetDesire()
	local movedTo = nil
	w.allies[1].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "Ranged core outside pit must walk to inner pit rim")
	local dToRosh = math.sqrt((movedTo.x - pit.x) ^ 2 + (movedTo.y - pit.y) ^ 2)
	AssertTrue(dToRosh >= 310 and dToRosh <= 400,
		string.format("Ranged core pit entry MUST stay on inner pit rim (310..400u, outside Slam yet inside pit; got %.0fu)", dToRosh))
end)

Test({
	id = "R38-ROSHAN-CONSECUTIVE-BATTERED-ESCALATES-COOLDOWN",
	name = "Iter40: A second consecutive squad_battered Roshan abort on the same Roshan MUST escalate abort cooldown to >= 280s so teams never loop Fountain <-> Pit for 10 minutes without pushing",
	source = "Iter40 / strategy/roshan.lua (roshBatteredStreak backoff)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 33 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 9500, level = 14, hpPct = 0.25, maxHp = 1650, loc = Vector(-2950, 2220, 102) },
			{ pid = 1, pos = 2, nw = 9800, level = 15, hpPct = 0.22, maxHp = 1620, loc = Vector(-2920, 2200, 102) },
			{ pid = 2, pos = 3, nw = 9400, level = 14, hpPct = 0.28, maxHp = 1850, loc = Vector(-2940, 2210, 102) },
			{ pid = 3, pos = 4, nw = 5600, level = 13, hpPct = 0.26, maxHp = 1400, loc = Vector(-2500, 1850, 102) },
			{ pid = 4, pos = 5, nw = 5400, level = 12, hpPct = 0.30, maxHp = 1780, loc = Vector(-2900, 2200, 102) },
		},
		enemies = {},
	})
	w.spawnRoshan(0.60)
	w.State.roshBatteredStreak = 1
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 35, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local dec = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertFalse(dec.active, "Battered squad at 25% HP with Roshan at 60% HP must abort")
	AssertEq(dec.reason, "squad_battered", "Abort reason must be squad_battered")
	local cdLeft = (w.State.roshanAbortCooldownUntil or 0) - WORLD.time
	AssertGe(cdLeft, 280, string.format("2nd consecutive squad_battered abort must set >=280s cooldown (got %.0fs)", cdLeft))
end)

Test({
	id = "R38-ROSHAN-DEATH-ANCHORS-DROP-PICKUP-TO-ACTUAL-DEATH-LOC",
	name = "Iter40: When the pit boss dies inside a pit that differs from the time-of-day default pit, post-death pickup MUST stay anchored to the actual death location for 15s so the team never abandons the drop",
	source = "Iter40 / strategy/roshan.lua (roshanLastLiveLoc post-death anchor)",
}, function()
	local actualDeathLoc = Vector(-3143, 2398, 102) -- Top-left pit while time=29:15 (nighttime default is bot-right!)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 29 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 10500, level = 15, hpPct = 0.90, loc = Vector(-2900, 2200, 102) },
			{ pid = 1, pos = 2, nw = 11000, level = 16, hpPct = 0.85, loc = Vector(-2850, 2150, 102) },
			{ pid = 2, pos = 3, nw = 10000, level = 15, hpPct = 0.80, loc = Vector(-2880, 2180, 102) },
			{ pid = 3, pos = 4, nw = 6000,  level = 13, hpPct = 0.90, loc = Vector(-2500, 1850, 102) },
			{ pid = 4, pos = 5, nw = 5800,  level = 13, hpPct = 0.90, loc = Vector(-2920, 2220, 102) },
		},
		enemies = {},
	})
	local rosh = w.spawnRoshan(0.05)
	rosh._loc = actualDeathLoc
	w.State.roshanLiveUnit = rosh
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 35, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local decLive = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertLe(math.sqrt((decLive.roshanLoc.x - actualDeathLoc.x) ^ 2 + (decLive.roshanLoc.y - actualDeathLoc.y) ^ 2), 50,
		"Live pit boss location must track actual pit")
	-- Pit boss dies 2s later!
	WORLD.time = 29 * 60 + 12
	rosh._alive = false
	WORLD.roshanKillTime = WORLD.time
	local decDead = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(decDead.active and decDead.phase == "pickup", "Post-death decision must stay active in pickup phase")
	local dAnchor = math.sqrt((decDead.roshanLoc.x - actualDeathLoc.x) ^ 2 + (decDead.roshanLoc.y - actualDeathLoc.y) ^ 2)
	AssertLe(dAnchor, 50, string.format("Post-death pickup MUST anchor to actual death pit (got dist=%.0fu from death loc)", dAnchor))
end)
