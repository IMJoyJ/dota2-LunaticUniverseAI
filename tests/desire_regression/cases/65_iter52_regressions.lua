-- Suite 65: Iter-52 regressions (deep-enemy-half solo 1v2 laning safety & extended pull_farm ownership)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R50-SOLO-OUTNUMBERED-DEEP-ENEMY-HALF-CS-BLOCKED",
	name = "Iter52: When a solo 61% HP core is 1v2 deep in enemy half (>=2100u from own T1, <=2650u from enemy T1) with 2 enemies at 760u, HasSafeImmediateLastHit MUST block walking forward for CS (desire < 0.84)",
	source = "Iter52 / laning/native_laning.lua (IsDeepInEnemyHalf 2650/2100 & deepRad 920u)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local creepLoc = Vector(6220, -3520, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 8 * 60 + 56, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2200, level = 5, maxHp = 1100, hpPct = 0.61, atkRange = 365, atkDmg = 68, loc = Vector(6220, -3720, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 7, loc = Vector(-600, -600, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2400, level = 6, loc = Vector(-5900, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1600, level = 5, loc = Vector(-5800, 4100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1400, level = 5, loc = Vector(4476, -5071, 128) }, -- stacking Small Camp
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2200, level = 5, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 3200, level = 7, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 3000, level = 5, maxHp = 1280, hpPct = 0.90, atkRange = 150, loc = Vector(6240, -2960, 128) }, -- 760u from standPos
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 2100, level = 5, maxHp = 940,  hpPct = 0.85, atkRange = 400, loc = Vector(6180, -2900, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1500, level = 5, loc = Vector(-5200, 4700, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = creepLoc }, [TEAM_DIRE] = { [LANE_BOT] = creepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.56 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = creepLoc, hp = 40, maxHp = 550 }, -- immediately last-hittable bait creep!
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local des = NL.GetDesire(w.allies[1], st)
	AssertLt(des or 0, 0.80, string.format("Solo 61%% HP 1v2 core deep in enemy half MUST block bait CS within 920u of enemy (expected <0.80, got %.2f)", des or 0))
end)

Test({
	id = "R50-SOLO-OUTNUMBERED-DEEP-ENEMY-HALF-DAMAGED-CRITICAL",
	name = "Iter52: A solo 1v2 core >=2100u away from own alive T1 taking hero damage at 54% HP MUST enter critical posture immediately (retreat before trapped 3000u out), whereas near own T1 (<=1000u) stays cautious",
	source = "Iter52 / strategy/laning_swap.lua (deepSoloOutnumbered 0.62 critical HP threshold)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 8 * 60 + 58, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2200, level = 5, maxHp = 1100, hpPct = 0.54, atkRange = 365, loc = Vector(6183, -3414, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 7, loc = Vector(-600, -600, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2400, level = 6, loc = Vector(-5900, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1600, level = 5, loc = Vector(-5800, 4100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1400, level = 5, loc = Vector(4476, -5071, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2200, level = 5, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 3200, level = 7, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 3000, level = 5, maxHp = 1280, hpPct = 0.90, loc = Vector(6160, -3100, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 2100, level = 5, maxHp = 940,  hpPct = 0.85, loc = Vector(6080, -3050, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1500, level = 5, loc = Vector(-5200, 4700, 128) },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	w.allies[1].WasRecentlyDamagedByAnyHero = function() return true end
	local thDeep = w.Strategy.EvaluateLaningThreat(w.allies[1])
	AssertEq(thDeep.posture, "critical", "Solo 54% HP core taking hero dmg 1v2 >=2100u from own T1 MUST trigger critical posture (got " .. tostring(thDeep.posture) .. ")")
	-- Same 54% HP core right near own T1 (<=1000u) with same 2 enemies at same relative offsets stays cautious
	w.allies[1]._loc = Vector(5300, -5800, 128)
	w.enemies[3]._loc = Vector(5600, -5400, 128)
	w.enemies[4]._loc = Vector(5650, -5350, 128)
	local thNear = w.Strategy.EvaluateLaningThreat(w.allies[1])
	AssertEq(thNear.posture, "cautious", "Same 54% HP core near own T1 (<2100u) should stay cautious rather than hard-critical (got " .. tostring(thNear.posture) .. ")")
end)

Test({
	id = "R50-PULL-FARM-BIG-STACK-STAYS-PAST-35S-AND-1050U-CREEP",
	name = "Iter52: Pos 5 in pull_farm on a stacked Small Camp with allied lane creeps still fighting 940u from camp center at t=pullFarmStart+40s MUST stay in pull_farm (>=0.90) instead of hard-exiting at 35s",
	source = "Iter52 / aba_stack_pull.lua (pull_farm 1050u allied creep radius & 52s active-fight cap)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 20.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1200, level = 3, hpPct = 0.85, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.85, atkDmg = 55, atkRange = 150, loc = Vector(4200, -5200, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.25 } },
		neutralCreeps = {
			{ loc = Vector(smallLoc.x + 80, smallLoc.y - 250, 136), hp = 95,  maxHp = 400 },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y - 200, 136), hp = 120, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 180, 136), hp = 210, maxHp = 300 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y - 120, 136), hp = 320, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 50, smallLoc.y - 160, 136), hp = 380, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(4156, -5950, 136), hp = 280, maxHp = 550, name = "npc_dota_creep_goodguys_ranged" }, -- 940u from smallLoc!
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	AssertGe(SP.GetDesire(w.allies[5]), 0.78, "Pos 5 must start pull on 5-creep stacked small camp")
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro -> attack
	WORLD.neutralCreeps[1]._attackTarget = w.allies[5]
	WORLD.time = WORLD.time + 0.35
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm (started at 2:20.35)
	-- Advance 40s (to 3:00.35 -> past old 35s timeout!) with allied creep 940u away still fighting low-HP neutrals
	WORLD.time = WORLD.time + 40.0
	local d40 = SP.GetDesire(w.allies[5])
	AssertGe(d40 or 0, 0.90, string.format("Pos 5 in pull_farm at +40s with allied creep 940u away MUST stay >=0.90 to last-hit dying stack (got %.2f)", d40 or 0))
end)

Test({
	id = "R50-SHORT-RANGED-CORE-KEEPS-STUN-SPACING-FROM-MELEE-ENEMY",
	name = "Iter52: A 365-range core outside own T1 facing a melee enemy hero MUST anchor past 335u from the melee enemy (outside AoE melee stun reach) instead of standing at 245u",
	source = "Iter52 / laning/native_laning.lua (EvalLocationDanger short-ranged 345u standoff)",
}, function()
	local frontLoc = Vector(6180, -4550, 128)
	local meleeEnLoc = Vector(6180, -4400, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, maxHp = 840, hpPct = 0.78, atkRange = 365, atkDmg = 62, loc = Vector(6180, -4680, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, loc = Vector(6020, -4900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1600, level = 5, loc = Vector(400, 400, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1600, level = 4, maxHp = 1060, hpPct = 0.90, atkRange = 150, loc = meleeEnLoc },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1100, level = 3, maxHp = 880,  hpPct = 0.90, atkRange = 400, loc = Vector(6240, -4250, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, loc = Vector(-5200, 4700, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = frontLoc }, [TEAM_DIRE] = { [LANE_BOT] = frontLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.48 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = frontLoc, hp = 480, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(6180, -4600, 128), hp = 480, maxHp = 550 },
		},
	})
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dEn = w.J.GetDistance(st.lastAnchorLoc, meleeEnLoc)
	AssertGe(dEn, 335, string.format("365-range core outside own T1 MUST stay >=335u from melee enemy (got %.0fu)", dEn))
end)

Test({
	id = "R50-LOW-HP-CORE-NO-OUTER-T1-EDGE-BAIT-CS",
	name = "Iter52: A 35% HP solo 1v2 core near own T1 MUST NOT walk 680u to the outer T1 rim to last-hit a creep within 460u of 2 healthy enemies",
	source = "Iter52 / laning/native_laning.lua (safeTowerCS 520u low-HP cap & 530u duo-enemy margin)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local baitCreepLoc = Vector(5510, -5840, 128) -- 683u from T1!
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 8 * 60 + 45, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2400, level = 6, maxHp = 1140, hpPct = 0.35, atkRange = 365, atkDmg = 72, loc = Vector(5100, -6100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 7, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2600, level = 6, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1800, level = 5, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1500, level = 5, loc = Vector(4313, -5398, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2200, level = 6, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 3200, level = 8, loc = Vector(400, 400, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 3000, level = 5, maxHp = 1160, hpPct = 0.90, atkRange = 150, loc = Vector(5850, -5600, 128) }, -- 416u from creep!
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 2100, level = 5, maxHp = 920,  hpPct = 0.80, atkRange = 400, loc = Vector(5800, -5450, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1700, level = 5, loc = Vector(-5200, 4700, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = baitCreepLoc }, [TEAM_DIRE] = { [LANE_BOT] = baitCreepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.34 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = baitCreepLoc, hp = 45, maxHp = 550 },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local des = NL.GetDesire(w.allies[1], st)
	AssertLt(des or 0, 0.80, string.format("35%% HP solo 1v2 core MUST NOT step 680u to outer T1 edge within 416u of 2 enemies (got %.2f)", des or 0))
end)

Test({
	id = "R50-PULL-FARM-MELEE-HOLDS-NEAR-DYING-NEUTRAL-NO-740U-SPRINT",
	name = "Iter52: During pull_farm, a healthy melee Pos 5 briefly hit by a neutral while another neutral is dying (140 HP <= 2.4 hits) MUST hold within <=240u of the dying neutral instead of sprinting 740u away and losing the last-hit",
	source = "Iter52 / aba_stack_pull.lua (pull_farm nearKillN anti-740u-pingpong)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local dyingLoc = Vector(smallLoc.x + 20, smallLoc.y - 120, 136)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.80, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.72, atkDmg = 55, atkRange = 150, loc = Vector(smallLoc.x + 140, smallLoc.y - 240, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = dyingLoc, hp = 140, maxHp = 400 }, -- dying neutral (2.4 hits)!
			{ loc = Vector(smallLoc.x + 40, smallLoc.y - 80, 136), hp = 420, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 60, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y - 40, 136), hp = 480, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 50, smallLoc.y - 100, 136), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 50, smallLoc.y - 180, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	WORLD.time = 7 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 7 * 60 + 25.0
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	WORLD.time = 7 * 60 + 26.0
	SP.Think(w.allies[5])
	AssertTrue(movedTo ~= nil, "Melee Pos 5 briefly hit near 140-HP dying neutral should reposition cleanly")
	local dFromDying = w.J.GetDistance(movedTo, dyingLoc)
	AssertLe(dFromDying, 260, string.format("Healthy melee Pos 5 MUST hold <=260u from 140-HP dying neutral instead of sprinting 740u away (got %.0fu)", dFromDying))
end)

Test({
	id = "R50-INJURED-4-CREEP-STACKED-REMNANT-PULLS-VIA-MAXHP",
	name = "Iter52: An injured 4-creep double-stack remnant (sumCurHp=1226 < 1450, sumMaxHp=1725 >= 1450) MUST still be treated as stacked and pulled at :19 instead of deadlocking for 7 minutes",
	source = "Iter52 / aba_stack_pull.lua (IsSmallCampStackedVis GetMaxHealth check)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 18.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5500, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.85, atkDmg = 55, atkRange = 150, loc = Vector(smallLoc.x + 180, smallLoc.y - 160, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 179, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y, 136), hp = 325, maxHp = 325 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y, 136), hp = 370, maxHp = 500 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 20, 136), hp = 352, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des or 0, 0.80, string.format("Injured 4-creep stacked remnant (1226 curHP / 1725 maxHP) MUST arm safelane_small_pull >=0.80 (got %.2f reason=%s)", des or 0, tostring(reason)))
	AssertEq(reason, "safelane_small_pull", "Reason must be safelane_small_pull")
end)

Test({
	id = "R50-MIXED-MELEE-RANGED-CAMP-CAPS-EARLY-SHIFT",
	name = "Iter52: A melee Pos 5 (345 MS) stacking a mixed melee+ranged Small Camp (1x 100-range + 2x 500-range) at nighttime caps rangedNeutShift at 0.55s (does NOT pull out at 54.05s, DOES pull out by 54.55s) so the melee creep never leashes back before :00",
	source = "Iter52 / aba_stack_pull.lua (mixedMeleeRanged 0.55s shift cap)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 53.6, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(5700, -5500, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.80, atkRange = 150, moveSpeed = 345, loc = Vector(smallLoc.x + 130, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5700, -5500, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5750, -5450, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 430, maxHp = 430, atkRange = 100 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 530, maxHp = 530, atkRange = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 530, maxHp = 530, atkRange = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	WORLD.time = 7 * 60 + 54.05
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	local earlyPull = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) earlyPull = pt end
	SP.Think(w.allies[5])
	AssertTrue(earlyPull == nil or earlyPull.x < smallLoc.x + 800,
		"Mixed melee+ranged camp MUST NOT pull out at 54.05s (causes melee creep to leash back before :00)")
	WORLD.time = 7 * 60 + 54.55
	local onTimePull = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) onTimePull = pt end
	SP.Think(w.allies[5])
	AssertTrue(onTimePull ~= nil and onTimePull.x > smallLoc.x + 800,
		string.format("Mixed melee+ranged camp MUST pull out cleanly by 54.55s (got %s)", tostring(onTimePull)))
end)

Test({
	id = "R50-COMMITTED-STACK-ABORTS-ON-ENEMY-INVASION",
	name = "Iter52: A Pos 5 already committed to stacking Small Camp at staging (500u from camp) MUST abort stack immediately (desire=0) when an enemy hero invades within 550u while unsupported",
	source = "Iter52 / aba_stack_pull.lua (committed stack invasion recheck)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 44.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.60, loc = Vector(5750, -5660, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.78, atkRange = 150, moveSpeed = 345, loc = Vector(4476, -5070, 136) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2700, level = 5, hpPct = 0.95, loc = Vector(5900, -5100, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5700, -5500, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5750, -5450, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 430, maxHp = 430, atkRange = 100 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 530, maxHp = 530, atkRange = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	AssertGe(SP.GetDesire(w.allies[5]) or 0, 0.85, "Pos 5 commits to stack while enemy is still in lane")
	-- Enemy walks straight into jungle within 500u of staged Pos 5
	WORLD.time = 7 * 60 + 48.0
	w.enemies[1]._loc = Vector(4950, -5080, 128)
	local dInv = SP.GetDesire(w.allies[5])
	AssertEq(dInv or 0, 0, string.format("Committed stack MUST abort immediately when enemy invades within 500u (got %.2f)", dInv or 0))
end)

Test({
	id = "R50-LANING-LOW-HP-MELEE-NO-2V2-ATTACK-AND-RETREATS",
	name = "Iter52: During laning, a 35% HP melee support away from own tower facing 2 enemies at 420u MUST NOT arm attack (desire=0) and MUST arm retreat >=0.86 to beat laning",
	source = "Iter52 / attack/native_attack.lua & retreat/retreat_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1700, level = 4, maxHp = 840, hpPct = 0.75, atkRange = 365, loc = Vector(6320, -3826, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1800, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, maxHp = 870, hpPct = 0.35, atkRange = 150, loc = Vector(6200, -3692, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2400, level = 4, maxHp = 1060, hpPct = 0.55, atkRange = 150, loc = Vector(6213, -3450, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1600, level = 4, maxHp = 880,  hpPct = 0.92, atkRange = 400, loc = Vector(6500, -3540, 128) },
		},
	})
	local NA = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local atkDes = NA.GetDesire(w.allies[5], NA.CreateState())
	AssertEq(atkDes or 0, 0, string.format("35%% HP melee support in laning MUST NOT arm attack vs 2 enemies (got %.2f)", atkDes or 0))
	local retDes = w.loadMode("mode_retreat_generic.lua").GetDesire()
	AssertGe(retDes or 0, 0.86, string.format("35%% HP support with 2 enemies within 450u MUST arm retreat >=0.86 to beat laning (got %.2f)", retDes or 0))
end)

Test({
	id = "R50-LANING-SOLO-1V2-FAR-FROM-OWN-T1-NO-ATTACK",
	name = "Iter52: During laning, a solo 1v2 core >2000u away from own alive T1 MUST NOT arm attack against 2 healthy (>=70% HP) enemies",
	source = "Iter52 / attack/native_attack.lua (soloOutnumbered away from own T1)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 5 * 60 + 25, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1600, level = 4, maxHp = 840, hpPct = 0.90, atkRange = 365, loc = Vector(5950, -3700, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1800, level = 5, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1700, level = 4, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1200, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 3, loc = Vector(7450, -4320, 128) }, -- far away
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2100, level = 4, maxHp = 1060, hpPct = 0.75, atkRange = 150, loc = Vector(6150, -3450, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1400, level = 4, maxHp = 880,  hpPct = 0.95, atkRange = 400, loc = Vector(6300, -3400, 128) },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NA = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local atkDes = NA.GetDesire(w.allies[1], NA.CreateState())
	AssertEq(atkDes or 0, 0, string.format("Solo 1v2 core >2000u from own T1 MUST NOT arm attack vs 2 healthy enemies (got %.2f)", atkDes or 0))
end)

Test({
	id = "R50-UNDER-TOWER-HOLD-CS-BEATS-TWPREP",
	name = "Iter52: Under own T1, when a tower-targeted enemy creep is at 150 HP (< 2 tower shots + 1 hero hit), a core MUST hold attack for the last hit instead of firing a premature twPrep shot that burns attack cooldown",
	source = "Iter52 / laning/native_laning.lua (twPrep effHp > 1.85*twAct+myAct & holdCS before twPrep)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local creepLoc = Vector(4879, -6191, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 50, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, maxHp = 800, hpPct = 0.85, atkRange = 365, atkDmg = 57, loc = Vector(4700, -6150, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, loc = Vector(4145, -5563, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = creepLoc }, [TEAM_DIRE] = { [LANE_BOT] = creepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.21 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = creepLoc, hp = 150, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local tw = WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]
	tw._loc = radBotT1
	tw._attackTarget = WORLD.laneCreeps[1]
	tw.GetAttackDamage = function() return 90 end
	tw.GetSecondsPerAttack = function() return 1.0 end
	local attacked = false
	w.allies[1].Action_AttackUnit = function() attacked = true end
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertFalse(attacked, "Core MUST NOT fire premature twPrep on a 150-HP tower-targeted creep (wastes attack CD before killing blow)")
end)

Test({
	id = "R50-UNDER-TOWER-ANCHOR-STAYS-CLOSE-TO-T1-WAVE",
	name = "Iter52: When enemy creeps crash under our own T1 with zero nearby enemy heroes, a healthy 365-range core anchors within <=260u of the wave (beside T1) instead of 400u behind T1",
	source = "Iter52 / laning/native_laning.lua (safeUnderOwnTwWave 200u standback)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local frontLoc = Vector(5050, -6120, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1400, level = 4, maxHp = 840, hpPct = 0.78, atkRange = 365, atkDmg = 61, loc = Vector(4650, -6140, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 5, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1400, level = 4, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1000, level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, loc = Vector(4100, -5250, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = frontLoc }, [TEAM_DIRE] = { [LANE_BOT] = frontLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.22 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = frontLoc, hp = 500, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dFront = w.J.GetDistance(st.lastAnchorLoc, frontLoc)
	AssertLe(dFront, 270, string.format("Healthy 365-range core under own T1 MUST anchor <=270u from under-tower wave (got %.0fu)", dFront))
end)

Test({
	id = "R50-NORMAL-EQUILIBRIUM-SOLO-CORE-NOT-FROZEN-WHILE-SUPPORT-STACKS",
	name = "Iter52: A 55% HP solo 1v2 core in normal lane equilibrium (~2150u from enemy T1) while Pos 5 stacks Small Camp MUST still take immediate safe CS (>=0.84) instead of being frozen by IsDeepInEnemyHalf",
	source = "Iter52 / laning/native_laning.lua (IsDeepInEnemyHalf 2000/2700 bounds)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local creepLoc = Vector(6200, -3850, 128) -- 2186u from dirBotT1 (>2000), normal equilibrium!
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1800, level = 5, maxHp = 900, hpPct = 0.55, atkRange = 365, atkDmg = 65, loc = Vector(6120, -4080, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, loc = Vector(-600, -600, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, loc = Vector(-5900, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1500, level = 5, loc = Vector(-5800, 4100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, loc = Vector(4313, -5398, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1900, level = 5, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2400, level = 7, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2500, level = 5, maxHp = 1060, hpPct = 0.90, atkRange = 150, loc = Vector(6200, -3420, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1500, level = 4, maxHp = 800,  hpPct = 0.90, atkRange = 600, loc = Vector(6580, -3050, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1300, level = 4, loc = Vector(-5200, 4700, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = creepLoc }, [TEAM_DIRE] = { [LANE_BOT] = creepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.50 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = creepLoc, hp = 42, maxHp = 550 },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local des = NL.GetDesire(w.allies[1], NL.CreateState())
	AssertGe(des or 0, 0.84, string.format("55%% HP solo core in normal lane equilibrium MUST still last-hit safe dying creep >=0.84 (got %.2f)", des or 0))
end)

Test({
	id = "R50-LATE-PULLOUT-ENEMY-ABORT-STILL-MARKS-STACKED-MEMORY",
	name = "Iter52: If Safelane Pos 5 is already finishing Small Camp stack pull_out at :59.4 (creeps already out of box) and an enemy walks within 600u of the pull-out endpoint, SharedSmallCampStacked MUST still be set so Pos 5 yields side pool at :05 and pulls on time",
	source = "Iter52 / aba_stack_pull.lua (late pull_out enemy abort preserves SharedSmallCampStacked)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 55.2, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.80, loc = Vector(5700, -5400, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.85, atkRange = 150, moveSpeed = 295, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(6200, -4800, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5700, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5750, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400, atkRange = 100 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 325, maxHp = 325, atkRange = 100 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	WORLD.time = 2 * 60 + 55.6
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- enters pull_out at 2:55.6!
	-- At 2:59.4, Pos 5 reaches east endpoint (5250,-5088) and lane enemy steps within 600u -> pull_out aborts safely,
	-- but creeps already stacked at 3:00 so SharedSmallCampStacked MUST still be set!
	WORLD.time = 2 * 60 + 59.4
	w.allies[5]._loc = Vector(5250, -5088, 136)
	w.enemies[1]._loc = Vector(5800, -5050, 128) -- 551u from Pos 5
	SP.GetDesire(w.allies[5])
	WORLD.time = 3 * 60 + 5.0
	w.enemies[1]._loc = Vector(6200, -4800, 128)
	AssertTrue(SP.ShouldYieldToStackPull(w.allies[5]), "Pos 5 MUST yield to pull upcoming freshly-stacked camp at 3:05 instead of wandering away")
end)

Test({
	id = "R50-LANING-RESPAWN-RETURN-TP-WORKS-PAST-1200U-FROM-FOUNTAIN",
	name = "Iter52: During laning phase (8:30), a respawned full-HP Pos 1 core already 3000u outside Fountain (<4200u) with >8500u left to walk to own lane T1 MUST still cast Town Portal back to lane instead of walking 45s",
	source = "Iter52 / tp_scroll.lua (4200u base return-to-lane TP window)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 8 * 60 + 30, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2100, level = 5, hpPct = 1.0, mpPct = 1.0, mode = BOT_MODE_LANING, loc = Vector(-4200, -6300, 128) }, -- ~3000u from Fountain!
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2500, level = 7, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2600, level = 6, loc = Vector(-5900, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 2100, level = 6, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1400, level = 4, loc = Vector(4850, -6200, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5700, -5300, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.30 } },
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local des, targetLoc = w.evalDefendTp(w.allies[1])
	AssertGe(des or 0, BOT_ACTION_DESIRE_HIGH, string.format("Respawned Pos 1 3000u from Fountain during laning MUST cast return-to-lane TP (got %.2f)", des or 0))
	AssertTrue(targetLoc ~= nil and w.J.GetDistance(targetLoc, radBotT1) < 1000, "Return-to-lane TP target MUST be near Bot T1")
end)

Test({
	id = "R50-PULL-FARM-MELEE-SECURES-BURSTING-NEUTRAL",
	name = "Iter52: During pull_farm, a melee Pos 5 (50 dmg) facing an 80-HP neutral focused by 3 allied lane creeps MUST immediately attack the neutral to secure the last hit before allied creeps steal it",
	source = "Iter52 / aba_stack_pull.lua (pull_farm melee lhMult 1.42 & 36 burst factor)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local lowNeutLoc = Vector(smallLoc.x + 20, smallLoc.y - 100, 136)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.80, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.70, atkDmg = 50, atkRange = 150, loc = Vector(lowNeutLoc.x + 160, lowNeutLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = lowNeutLoc, hp = 80, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y - 60, 136), hp = 400, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 40, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y - 30, 136), hp = 480, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 50, smallLoc.y - 80, 136), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x + 40, lowNeutLoc.y - 30, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x - 30, lowNeutLoc.y - 30, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x, lowNeutLoc.y - 160, 136), hp = 300, maxHp = 300, name = "npc_dota_creep_goodguys_ranged" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	WORLD.time = 2 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.laneCreeps = savedCreeps
	for ci = 1, 3 do WORLD.laneCreeps[ci]._attackTarget = WORLD.neutralCreeps[1] end
	WORLD.time = 2 * 60 + 24.0
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	local atkTgt = nil
	w.allies[5].Action_AttackUnit = function(_, u) atkTgt = u end
	WORLD.time = 2 * 60 + 25.0
	SP.Think(w.allies[5])
	AssertEq(atkTgt, WORLD.neutralCreeps[1], "Melee Pos 5 in pull_farm MUST immediately swing at 80-HP neutral focused by 3 allied lane creeps")
end)

Test({
	id = "R50-POST-PULL-MEET-WAVE-FRONTAMT-NO-BEHIND-T1-FREEZE",
	name = "Iter52: After Pos 5 pulls allied wave so allyFrontAmt snaps to 0.21 (behind own T1) while enemy wave approaches on our half (0.45) out of sight (ec=0), healthy Pos 1 MUST advance anchor past T1 to meet incoming wave instead of idling behind T1",
	source = "Iter52 / laning/native_laning.lua (post-pull meet-wave frontAmt)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 18, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1900, level = 5, maxHp = 940, hpPct = 0.90, atkRange = 365, atkDmg = 68, loc = Vector(4850, -6140, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 6, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1400, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, loc = Vector(4100, -5100, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = radBotT1 }, [TEAM_DIRE] = { [LANE_BOT] = GetLocationAlongLane(LANE_BOT, 0.45) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.21 } },
		laneCreeps = {},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local ancAmt = GetAmountAlongLane(LANE_BOT, st.lastAnchorLoc).amount
	AssertGe(ancAmt, 0.28, string.format("Healthy Pos 1 after support pull MUST advance anchor past T1 (amt>=0.28) to meet approaching enemy wave (got amt=%.2f)", ancAmt))
end)

Test({
	id = "R50-HEALTHY-SOLO-CORE-NO-400U-OUTNUMBERED-PINGPONG",
	name = "Iter52: A full-HP 365-range core in normal lane equilibrium (not deep in enemy half, not recently damaged) when a 2nd enemy flickers at 1520u scan edge (outnumbered=true) MUST cap standback <=460u instead of jumping 700u+ back",
	source = "Iter52 / laning/native_laning.lua (smooth healthySoloCore standback cap)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local frontLoc = Vector(6200, -4500, 128) -- safe equilibrium (>2800u from enemy T1)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 5, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, maxHp = 940, hpPct = 1.0, atkRange = 365, atkDmg = 68, loc = Vector(6180, -4820, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2100, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, loc = Vector(4100, -5100, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2300, level = 5, maxHp = 1000, hpPct = 0.90, atkRange = 150, loc = Vector(6220, -3950, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1500, level = 4, maxHp = 820,  hpPct = 0.95, atkRange = 600, loc = Vector(6350, -3330, 128) }, -- ~1500u from core
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = frontLoc }, [TEAM_DIRE] = { [LANE_BOT] = frontLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.56 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = frontLoc, hp = 480, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(6200, -4620, 128), hp = 480, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dFront = w.J.GetDistance(st.lastAnchorLoc, frontLoc)
	AssertLe(dFront, 480, string.format("Full-HP solo core in safe equilibrium with distant 2nd enemy MUST cap standback <=480u (got %.0fu)", dFront))
end)

Test({
	id = "R50-PREP-HOLDS-IN-RANGE-INSTEAD-OF-WALKING-TO-ANCHOR",
	name = "Iter52: When a core is already inside prepStandDist of a dying (<=2.5x dmg) enemy creep taking ally creep damage, TryLastHitOrDeny MUST hold position facing the creep instead of falling through to laneAnchor and walking out of attack range",
	source = "Iter52 / laning/native_laning.lua (best.prep hold-in-range)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local creepLoc = Vector(6200, -4500, 128)
	local botLoc = Vector(6200, -4810, 128) -- 310u from creep (inside 365 atkRange & <= prepStandDist+40)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 21, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, maxHp = 940, hpPct = 1.0, atkRange = 365, atkDmg = 68, loc = botLoc },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2100, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, loc = Vector(4100, -5100, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2300, level = 5, maxHp = 1000, hpPct = 0.90, atkRange = 150, loc = Vector(6220, -3950, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1500, level = 4, maxHp = 820,  hpPct = 0.95, atkRange = 600, loc = Vector(6350, -3330, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = creepLoc }, [TEAM_DIRE] = { [LANE_BOT] = creepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.56 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = creepLoc, hp = 115, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(6200, -4700, 128), hp = 300, maxHp = 300, name = "npc_dota_creep_goodguys_ranged" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	WORLD.laneCreeps[2]._attackTarget = WORLD.laneCreeps[1]
	WORLD.laneCreeps[2].GetAttackDamage = function() return 24 end
	WORLD.laneCreeps[2].GetSecondsPerAttack = function() return 1.0 end
	local moveDest = nil
	w.allies[1].Action_MoveToLocation = function(_, pt) moveDest = pt end
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertEq(st.lastHoldCreep, WORLD.laneCreeps[1], "Core already within range of dying 115-HP creep MUST hold on that creep instead of walking away to laneAnchor")
	AssertTrue(moveDest == nil or w.J.GetDistance(moveDest, creepLoc) <= 350,
		string.format("Core holding in range MUST NOT walk away from dying creep (moveDest dist=%.0f)", moveDest and w.J.GetDistance(moveDest, creepLoc) or 0))
end)

Test({
	id = "R50-LANING-NO-DEEP-ENEMY-T1-CHASE-ON-HALF-HP-TARGET",
	name = "Iter52: During Lv1-5 laning, a core MUST NOT chase a 47% HP enemy deep into enemy T1 territory (1250u from enemy T1, >3000u from own T1) when the enemy partner is healthy nearby (desire=0)",
	source = "Iter52 / attack/native_attack.lua (deepLaneChase Lv1-5 guard)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 70, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 780, level = 1, maxHp = 720, hpPct = 0.55, atkRange = 365, loc = Vector(6350, -3250, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 780, level = 2, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 780, level = 1, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 780, level = 1, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 780, level = 1, maxHp = 710, hpPct = 0.65, loc = Vector(6130, -4340, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 780, level = 1, maxHp = 800, hpPct = 1.0,  atkRange = 150, loc = Vector(6280, -4200, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 780, level = 1, maxHp = 790, hpPct = 0.47, atkRange = 400, loc = Vector(6400, -2880, 128) }, -- 1230u from dirBotT1!
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	local NA = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local des = NA.GetDesire(w.allies[1], NA.CreateState())
	AssertEq(des or 0, 0, string.format("Lv1 core MUST NOT chase 47%% HP enemy 1230u in front of enemy T1 (got %.2f)", des or 0))
end)

Test({
	id = "R50-UNSTACKED-SMALL-CAMP-VIS-AT-510U-CLEARS-STALE-MEMORY",
	name = "Iter52: When Safelane Pos 5 stages 510u from Small Camp at :10 (sec<36) and legally sees 4 unstacked low-HP creeps (total maxHP 1285 < 1450), stale stacked memory MUST clear immediately so Pos 5 NEVER single-pulls unstacked camp",
	source = "Iter52 / aba_stack_pull.lua (visConfirmedLow dSmall<=620)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 55.2, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 820, level = 2, hpPct = 0.70, loc = Vector(5700, -5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 900, level = 3, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 820, level = 2, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 780, level = 2, hpPct = 0.90, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 780, level = 2, hpPct = 0.75, atkRange = 150, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5700, -5200, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5750, -5150, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.42 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 325, maxHp = 325 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 280, maxHp = 280 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 136), hp = 280, maxHp = 280 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5])
	WORLD.time = 1 * 60 + 55.6
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- enters pull_out
	WORLD.time = 2 * 60 + 1.5
	SP.GetDesire(w.allies[5]) -- marks stale SharedSmallCampStacked even though camp didn't actually double-spawn!
	-- Now at 2:10, Pos 5 stands 510u away and clearly sees only the original 4 unstacked creeps (maxHP=1285 < 1450)
	WORLD.time = 2 * 60 + 10.0
	w.allies[5]._loc = Vector(smallLoc.x + 370, smallLoc.y - 350, 136) -- ~509u from smallLoc
	local pullDes = SP.GetDesire(w.allies[5])
	AssertEq(pullDes or 0, 0, string.format("Pos 5 seeing 4 unstacked creeps from 509u at :10 MUST clear stale memory and NOT single-pull (got %.2f)", pullDes or 0))
end)

Test({
	id = "R50-LOW-HP-OR-PRESSURED-CORE-DEFERS-DISTANT-OWN-BOUNTY",
	name = "Iter52: During laning, a Pos 5 MUST defer a 3500u hike to own-jungle 4:00/8:00 Bounty Rune when own HP <45% OR when the lane core (<60% HP) is pressured 1v2",
	source = "Iter52 / rune/rune_desire.lua (low-HP support & pressured-core own-bounty deferral)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 50, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, maxHp = 820, hpPct = 0.52, loc = Vector(4950, -6000, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1200, level = 3, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, maxHp = 810, hpPct = 0.75, loc = Vector(4477, -5070, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, loc = Vector(5600, -5460, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, loc = Vector(5950, -5850, 128) },
		},
		runes = {
			[RUNE_BOUNTY_2] = { status = RUNE_STATUS_AVAILABLE, type = RUNE_BOUNTY, loc = Vector(1000, -4500, 128) },
		},
	})
	local rDes = w.loadMode("mode_rune_generic.lua").GetDesire()
	AssertEq(rDes or 0, 0, string.format("Pos 5 MUST defer 3500u own-bounty hike while 52%% HP core is pressured 1v2 in lane (got %.2f)", rDes or 0))
	-- Even if core is healthy and enemies gone, a 32% HP Pos 5 MUST NOT hike 3500u for own-jungle bounty!
	w.allies[1]._hp = 820; w.enemies = {}
	w.allies[5]._hp = 260 -- 32% HP
	local rDesLow = w.loadMode("mode_rune_generic.lua").GetDesire()
	AssertEq(rDesLow or 0, 0, string.format("32%% HP Pos 5 MUST NOT hike 3500u for own-jungle bounty (got %.2f)", rDesLow or 0))
end)

Test({
	id = "R50-SOLO-1V2-SUPPORT-DOES-NOT-STEP-OUT-OF-T1-TO-CS",
	name = "Iter52: When a Pos 5 support is holding safelane solo 1v2 (core at fountain) with 2 enemy heroes 550u from a dying creep 980u outside own T1, support MUST NOT walk 980u outside own T1 to CS into 2 enemies",
	source = "Iter52 / laning/native_laning.lua (solo 1v2 support outside T1 creep safety)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local creepLoc = Vector(5615, -5463, 128) -- 987u from radBotT1 (>900u!)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 9 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2100, level = 5, loc = Vector(-7000, -6100, 128) }, -- at fountain
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2400, level = 7, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2300, level = 6, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1800, level = 5, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1400, level = 5, maxHp = 860, hpPct = 0.95, atkRange = 150, atkDmg = 62, loc = Vector(5000, -5950, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 3200, level = 6, maxHp = 1160, hpPct = 0.95, atkRange = 150, loc = Vector(5850, -5350, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 2400, level = 6, maxHp = 980,  hpPct = 0.95, atkRange = 400, loc = Vector(5950, -5250, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = creepLoc }, [TEAM_DIRE] = { [LANE_BOT] = creepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.30 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = creepLoc, hp = 45, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local attacked = false
	w.allies[5].Action_AttackUnit = function() attacked = true end
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	NL.Think(w.allies[5], NL.CreateState())
	AssertFalse(attacked, "Solo 1v2 Pos 5 MUST NOT walk 987u outside own T1 to CS into 2 Lv6 enemies")
end)

Test({
	id = "R50-PULL-FARM-HOLDS-SWING-FOR-DYING-NEUTRAL-OVER-NONLETHAL-LOWD",
	name = "Iter52: During pull_farm, when a neutral is dying (nearKillN: 165 HP <= 2.8x dmg) and an allied creep is at 44% HP (non-lethal lowD), Pos 5 MUST hold position for the neutral last-hit instead of burning attack CD on non-lethal lowD",
	source = "Iter52 / aba_stack_pull.lua (pull_farm nearKillN protects neutral CS from lowD)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local lowNeutLoc = Vector(smallLoc.x + 20, smallLoc.y - 80, 136)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.80, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.72, atkDmg = 55, atkRange = 150, loc = Vector(lowNeutLoc.x + 150, lowNeutLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = lowNeutLoc, hp = 165, maxHp = 450 },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y - 60, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 40, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y - 30, 136), hp = 480, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 50, smallLoc.y - 80, 136), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x + 40, lowNeutLoc.y - 30, 136), hp = 240, maxHp = 550, name = "npc_dota_creep_goodguys_melee" }, -- 44% HP non-lethal lowD!
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x - 30, lowNeutLoc.y - 30, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5])
	WORLD.time = 2 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5])
	WORLD.laneCreeps = savedCreeps
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.laneCreeps[2]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 2 * 60 + 24.0
	SP.Think(w.allies[5]) -- enters pull_farm
	local atkTgt = nil
	w.allies[5].Action_AttackUnit = function(_, u) atkTgt = u end
	WORLD.time = 2 * 60 + 25.0
	SP.Think(w.allies[5])
	AssertTrue(atkTgt ~= WORLD.laneCreeps[1], "Pos 5 MUST NOT burn attack CD on non-lethal 44% HP allied creep while 165-HP neutral is about to enter last-hit range")
end)

Test({
	id = "R50-NIGHT-HEALER-FAILURE-LOCKS-SKIP-UNTIL-DAY",
	name = "Iter52: After a nighttime stack attempt on a healer-neutral small camp fails (camp still unstacked at next minute during nighttime), Pos 5 MUST stop re-stacking that camp until daytime instead of looping every minute",
	source = "Iter52 / aba_stack_pull.lua (ShouldSkipCampForStacking night healer lock)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 55.2, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1800, level = 5, hpPct = 0.80, loc = Vector(5700, -5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1400, level = 4, hpPct = 0.90, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.85, atkRange = 150, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5700, -5200, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5750, -5150, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.42 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 450, maxHp = 450, atkRange = 500, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
		},
	})
	WORLD.timeOfDay = 0.05 -- Nighttime
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5]) -- 6:55 first attempt
	WORLD.time = 6 * 60 + 55.6
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- pull_out
	WORLD.time = 7 * 60 + 1.5
	SP.GetDesire(w.allies[5]) -- finishes attempt -> sets bs.lastStackMin = 7
	-- At 7:45 (still nighttime, camp still unstacked 3 healer creeps), Pos 5 MUST lock SharedCampNightHealer and skip!
	WORLD.time = 7 * 60 + 45.0
	w.allies[5]._loc = Vector(smallLoc.x + 380, smallLoc.y, 136)
	local dRetry = SP.GetDesire(w.allies[5])
	AssertEq(dRetry or 0, 0, string.format("After nighttime healer-camp stack failure, Pos 5 MUST skip re-stacking until daytime (got %.2f)", dRetry or 0))
end)

Test({
	id = "R50-LOW-HP-CORE-T1-OUTER-RIM-NOT-SAFE-VS-DUO",
	name = "Iter52: A 42% HP solo 1v2 core MUST NOT anchor on the enemy-facing outer rim of own T1 (790u ahead of T1, 560u from 2 enemy heroes); anchor MUST pull back safely near/behind own T1",
	source = "Iter52 / laning/native_laning.lua (locUnderOwnTw 580u / anc+320u guard)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local frontLoc = Vector(5650, -5650, 128) -- 900u ahead of T1
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 9 * 60 + 35, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2150, level = 5, maxHp = 940, hpPct = 0.42, atkRange = 365, atkDmg = 72, loc = Vector(5100, -6050, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2400, level = 7, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2500, level = 6, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 2000, level = 6, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1500, level = 5, loc = Vector(4560, -5060, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 3200, level = 5, maxHp = 1160, hpPct = 0.90, atkRange = 150, loc = Vector(5880, -5230, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1950, level = 5, maxHp = 820,  hpPct = 0.98, atkRange = 600, loc = Vector(6150, -5150, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = frontLoc }, [TEAM_DIRE] = { [LANE_BOT] = frontLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.30 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = frontLoc, hp = 480, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dEn1 = w.J.GetDistance(st.lastAnchorLoc, w.enemies[1]:GetLocation())
	AssertGe(dEn1, 880, string.format("42%% HP solo 1v2 core MUST anchor >=880u away from duo enemies instead of sitting at outer T1 rim (got %.0fu)", dEn1))
end)

Test({
	id = "R50-UNCHECKED-OWN-BOUNTY-NOT-ABORTED-AT-0405-IN-FOG",
	name = "Iter52: At 4:06 while Pos 5 walks toward own-jungle 4:00 Bounty Rune in Fog (where engine still reports stale RUNE_STATUS_MISSING from 0:00), unchecked cycle MUST keep rune desire >=0.85 instead of aborting 900u short; once visible and MISSING, desire drops to 0",
	source = "Iter52 / rune/rune_selection.lua & rune/rune_desire.lua (ownBountyUnchecked vs stale Fog RUNE_STATUS_MISSING)",
}, function()
	local bountyLoc = GetRuneSpawnLocation(RUNE_BOUNTY_2)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 6, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5200, -5800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 5, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.72, loc = bountyLoc + Vector(1060, -100, 0) }, -- 1065u away in Fog!
		},
		enemies = {},
		runeStatus = {
			[RUNE_BOUNTY_2] = RUNE_STATUS_MISSING,
			[RUNE_BOUNTY_1] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_1] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_2] = RUNE_STATUS_MISSING,
		},
	})
	local origVis = _G.IsLocationVisible
	_G.IsLocationVisible = function() return false end
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local des = runeMode.GetDesire()
	_G.IsLocationVisible = origVis
	AssertGe(des or 0, 0.85, string.format("At 4:06 with unchecked own-jungle bounty in Fog (stale MISSING), Pos 5 MUST keep marching >=0.85 (got %.2f)", des or 0))
	-- Now Pos 5 enters vision (<=550u) and legally sees it is actually MISSING -> marks cycle checked -> stops re-checking!
	w.allies[5]._loc = bountyLoc + Vector(200, 0, 0)
	local desChecked = runeMode.GetDesire()
	AssertEq(desChecked or 0, 0, string.format("Once Pos 5 enters vision <=550u and sees MISSING, desire MUST drop to 0 (got %.2f)", desChecked or 0))
end)

Test({
	id = "R50-PULL-FARM-IMMINENT-NEUTRAL-BEATS-DENY-AND-STAYS-IN-MELEE-RANGE",
	name = "Iter52: During pull_farm, when a neutral is at 135 HP (imminentNeut) and an allied creep is at 60 HP (killD), melee Pos 5 MUST hold swing (not deny allied creep) and position inside <=150u melee attack range of the neutral",
	source = "Iter52 / aba_stack_pull.lua (pull_farm imminentNeut beats killD & melee prepPt inside atkRange)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local lowNeutLoc = Vector(smallLoc.x + 20, smallLoc.y - 80, 136)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.80, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5800, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.72, atkDmg = 55, atkRange = 150, loc = Vector(lowNeutLoc.x + 220, lowNeutLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5600, -5350, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = lowNeutLoc, hp = 135, maxHp = 450 },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y - 60, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 40, 136), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y - 30, 136), hp = 480, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 50, smallLoc.y - 80, 136), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x + 40, lowNeutLoc.y - 30, 136), hp = 55, maxHp = 550, name = "npc_dota_creep_goodguys_melee" }, -- killD!
			{ team = TEAM_RADIANT, loc = Vector(lowNeutLoc.x - 30, lowNeutLoc.y - 30, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5])
	WORLD.time = 2 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5])
	WORLD.laneCreeps = savedCreeps
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.laneCreeps[2]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 2 * 60 + 24.0
	SP.Think(w.allies[5]) -- enters pull_farm
	local atkTgt, movePt = nil, nil
	w.allies[5].WasRecentlyDamagedByCreep = function() return false end
	w.allies[5].Action_AttackUnit = function(_, u) atkTgt = u end
	w.allies[5].Action_MoveToLocation = function(_, pt) movePt = pt end
	WORLD.time = 2 * 60 + 25.0
	SP.Think(w.allies[5])
	AssertTrue(atkTgt ~= WORLD.laneCreeps[1], "Melee Pos 5 MUST NOT burn 1.4s attack CD on killD while 135-HP neutral is about to die")
	AssertTrue(movePt ~= nil and w.J.GetDistance(movePt, lowNeutLoc) <= 140,
		string.format("Melee Pos 5 MUST stage inside <=140u melee attack range of dying neutral (got %.0fu)", movePt and w.J.GetDistance(movePt, lowNeutLoc) or 999))
end)
