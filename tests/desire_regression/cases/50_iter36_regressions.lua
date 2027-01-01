-- Suite 50: Iter-36 regressions (melee stack/pull walk-in leadTime, offlane :50.5 side-large anti-stack guard, 55% HP solo core CS)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R36-MELEE-SUPPORT-STARTS-STACK-WALKIN-EARLY",
	name = "R36: A 150-range melee Pos 5 staged 500u outside Radiant Small Camp starts walking in at 53.7s (accounting for 1.15s walk-in leadTime) so melee hits on time at 55.2s instead of 1.2s late",
	source = "R36 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 53.8, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1350, level = 4, hpPct = 0.70, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1400, level = 5, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.85, atkRange = 150, moveSpeed = 305, loc = Vector(smallLoc.x + 286, smallLoc.y + 409, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local d = SP.GetDesire(w.allies[5])
	AssertGe(d, 0.85, "Melee Pos 5 must be committed to stacking Radiant Small Camp at 3:53.8")
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	SP.Think(w.allies[5]) -- transitions approach -> aggro immediately because triggerSec = 55.2 - (0.45 + 1.15) = 53.6!
	SP.Think(w.allies[5]) -- in aggro, moves inward toward camp neutrals!
	AssertTrue(movedTo ~= nil, "Melee Pos 5 must begin walking inward to camp at 53.8s")
	local dGoal = math.sqrt((movedTo.x - smallLoc.x) ^ 2 + (movedTo.y - smallLoc.y) ^ 2)
	AssertLe(dGoal, 100, string.format("Melee Pos 5 at 53.8s must walk inward toward neutral camp (got dist=%.0fu from camp)", dGoal))
end)

Test({
	id = "R36-MID-HP-SOLO-CORE-STILL-LASTHITS-WHILE-SUPPORT-PULLS",
	name = "R36: A 55%-HP melee Pos 1 core (>600 HP) temporarily 1v2 while Pos 5 stacks/takes 4:00 bounty still steps up to last-hit a dying creep instead of freezing 90s",
	source = "R36 / laning/native_laning.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 5, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1400, level = 4, hpPct = 0.55, maxHp = 1050, atkDmg = 72, atkRange = 150, loc = Vector(5780, -5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 5, hpPct = 0.90, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1350, level = 4, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 950,  level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.85, loc = Vector(2713, -4849, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 1550, level = 4, hpPct = 0.95, atkRange = 150, loc = Vector(6380, -4700, 128) },
			{ pid = 6, pos = 4, lane = LANE_BOT, nw = 1200, level = 3, hpPct = 0.70, atkRange = 600, loc = Vector(6320, -4550, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5950, -5050, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6000, -5000, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(5900, -5080, 128), hp = 45, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(5860, -5110, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
		towers = {
			{ team = TEAM_RADIANT, slot = TOWER_BOT_1, loc = Vector(4950, -6080, 128), hp = 1800, maxHp = 1800 },
		},
	})
	local NL = require(GetScriptDirectory() .. '/FunLib/laning/native_laning')
	local hit = nil
	w.allies[1].Action_AttackUnit = function(_, u) hit = u end
	NL.Think(w.allies[1])
	AssertTrue(hit == WORLD.laneCreeps[1], "55%-HP (>600 HP) solo Pos 1 core must still step up and last-hit a 45-HP enemy creep 650u from offlaners")
end)

Test({
	id = "R36-LANING-NO-CHASE-BEHIND-ALIVE-ENEMY-T1",
	name = "R36: A Lv2 laner standing 2200u from an alive enemy T1 MUST NOT attack-chase a 35%-HP enemy who already retreated behind enemy T1 into enemy jungle",
	source = "R36 / attack/native_attack.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 75, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 900, level = 2, hpPct = 0.85, atkRange = 150, loc = Vector(6250, -2500, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 900, level = 2, hpPct = 0.90, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 900, level = 2, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 750, level = 2, hpPct = 0.85, loc = Vector(6200, -2650, 128) },
		},
		enemies = {
			{ pid = 5, pos = 4, lane = LANE_BOT, nw = 750, level = 2, hpPct = 0.35, loc = Vector(5850, -1050, 128) },
		},
		towers = {
			{ team = TEAM_DIRE, slot = TOWER_BOT_1, loc = Vector(6200, -1600, 128), hp = 1800, maxHp = 1800 },
		},
	})
	local NA = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')
	local des = NA.GetDesire(w.allies[1], {})
	AssertLe(des or 0, 0.10, string.format("Lv2 laner must NOT chase a 35%%-HP enemy behind an alive enemy T1 tower (got ATK=%.2f)", des or 0))
end)

Test({
	id = "R36-UNSTACKED-SAFELANE-SMALL-CAMP-NEVER-SINGLE-PULLS",
	name = "R36: An unstacked Safelane Small Camp (3 creeps) NEVER single-pulls at :19 or :33->:49 even when pushed (eqAmt=0.72), keeping it intact for the :55 double-stack; once 6 creeps are stacked, it immediately pulls",
	source = "R36 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	for _, sec in ipairs({ 16.0, 33.5 }) do
		local w = BuildWorld({
			myTeam = TEAM_RADIANT, time = 3 * 60 + sec, activeBotIdx = 5,
			allies = {
				{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1350, level = 3, hpPct = 0.85, loc = Vector(6100, -3200, 128) },
				{ pid = 1, pos = 2, lane = LANE_MID, nw = 1400, level = 4, hpPct = 0.85, loc = Vector(-200, -150, 128) },
				{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1300, level = 3, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
				{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
				{ pid = 4, pos = 5, lane = LANE_BOT, nw = 950,  level = 3, hpPct = 0.90, loc = Vector(4400, -5000, 128) },
			},
			enemies = {},
			laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6200, -2400, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6250, -2300, 128) } },
			laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.72 } },
			neutralCreeps = {
				{ loc = smallLoc, hp = 400, maxHp = 400 },
				{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
				{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			},
		})
		local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
		local d, reason = SP.GetDesire(w.allies[5])
		AssertTrue(reason ~= "safelane_small_pull", string.format("Unstacked 3-creep Small Camp at 3:%.1f MUST NOT single-pull (got d=%.2f, reason=%s)", sec, d or 0, tostring(reason)))
	end

	local wStacked = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 16.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5800, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1050, level = 3, hpPct = 0.90, loc = Vector(4400, -5000, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5300, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5650, -5250, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.28 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 25, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y + 20, 136), hp = 400, maxHp = 400 },
		},
	})
	local SP2 = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local d2, reason2 = SP2.GetDesire(wStacked.allies[5])
	AssertGe(d2 or 0, 0.80, "Double-stacked 6-creep Small Camp MUST immediately pull at 4:16 even when wave is near our T1")
	AssertTrue(reason2 == "safelane_small_pull", "Expected safelane_small_pull on 6-creep stacked Small Camp")
end)

Test({
	id = "R36-MELEE-STACK-AGGRO-SURVIVES-NEUTRAL-HIT-TO-31PCT-HP",
	name = "R36: A melee Pos 5 already executing stack/aggro with 0 enemies nearby who dips from 41% to 31% HP from neutral hits finishes pull_out instead of aborting mid-swing",
	source = "R36 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 5 * 60 + 54.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1700, level = 5, hpPct = 0.75, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1800, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 4, hpPct = 0.41, atkRange = 150, moveSpeed = 320, loc = Vector(smallLoc.x + 280, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	AssertGe(SP.GetDesire(w.allies[5]), 0.85, "Pos 5 at 41% HP must start stack commit")
	SP.Think(w.allies[5]) -- enters aggro phase
	w.allies[5]._hp = math.floor(w.allies[5]._maxHp * 0.31)
	WORLD.time = 5 * 60 + 55.1
	local dAfterHit = SP.GetDesire(w.allies[5])
	AssertGe(dAfterHit or 0, 0.85, string.format("Pos 5 dipping to 31%% HP during active stack/aggro must finish stacking (got %.2f)", dAfterHit or 0))
end)

Test({
	id = "R36-LANING-NO-FOUNTAIN-TP-NEAR-OWN-TOWER-WITH-RECOVER",
	name = "R36: A Lv4 Pos 1 laner at 16% HP standing 1050u behind own Bot T1 with 0 nearby enemies and 120g for regen MUST NOT burn a Town Portal home to Fountain",
	source = "R36 / tp_scroll.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 5 * 60 + 58, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1700, level = 4, hpPct = 0.16, gold = 120, mode = BOT_MODE_RETREAT, modeDesire = 0.85, recentlyDamagedByHero = true, loc = Vector(5850, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1800, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 4, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 4, hpPct = 0.55, loc = Vector(4450, -5070, 128) },
		},
		enemies = {},
		towers = {
			{ team = TEAM_RADIANT, slot = TOWER_BOT_1, loc = Vector(4950, -6080, 128), hp = 1800, maxHp = 1800 },
		},
	})
	local tpDes = w.evalDefendTp(w.allies[1])
	AssertLe(tpDes or 0, 0.01, string.format("Pos 1 at 16%% HP behind own Bot T1 during laning with 120g MUST NOT TP home to Fountain (got %.2f)", tpDes or 0))
end)

Test({
	id = "R36-SAFELANE-POS5-PEELS-BACK-FOR-2MIN-STACK-DESPITE-LANE-POKE",
	name = "R36: A healthy (60% HP) Safelane Pos 5 poked once by a lane enemy at 1:42 STILL peels back to double-stack our uncontested Small Camp instead of resetting stack state",
	source = "R36 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 42.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 900, level = 2, hpPct = 0.85, loc = Vector(5900, -4800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 900, level = 2, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 900, level = 2, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 2, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 790, level = 2, hpPct = 0.60, recentlyDamagedByHero = true, loc = Vector(5400, -4200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 4, lane = LANE_BOT, nw = 850, level = 2, hpPct = 0.80, loc = Vector(5850, -3900, 128) },
		},
		neutralCreeps = {
			{ loc = smallLoc, hp = 450, maxHp = 450 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 500, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 500, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local d = SP.GetDesire(w.allies[5])
	AssertGe(d or 0, 0.85, string.format("Healthy Safelane Pos 5 poked once at 1:42 must still peel back to double-stack uncontested Small Camp (got %.2f)", d or 0))
end)

Test({
	id = "R36-PULL-FARM-FINISHES-LOW-HP-LEFTOVER-NEUTRALS-AT-53S",
	name = "R36: At :53 with 2 low-HP leftover neutrals (450 total HP) and 1 allied creep inside the Small Camp, Pos 5 stays in pull_farm to finish them cleanly before :58 instead of abandoning at :52 and blocking :00 respawn",
	source = "R36 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 5 * 60 + 20.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1650, level = 4, hpPct = 0.85, loc = Vector(5900, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1600, level = 4, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1050, level = 4, hpPct = 0.90, atkDmg = 60, atkRange = 150, loc = Vector(smallLoc.x + 120, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5900, -4900, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5950, -4850, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.45 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 165, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 285, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 25, 136), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y + 20, 136), hp = 400, maxHp = 400 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 80, smallLoc.y, 136), hp = 220, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	AssertGe(SP.GetDesire(w.allies[5]), 0.80, "Arm double-stacked Small Camp pull")
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- issues aggro attack
	WORLD.time = 5 * 60 + 21.2
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	-- Advance to 5:53.0 with only 2 low-HP neutrals (450 total HP) and 1 allied creep remaining
	WORLD.neutralCreeps = { WORLD.neutralCreeps[1], WORLD.neutralCreeps[2] }
	WORLD.time = 5 * 60 + 53.0
	local dLate = SP.GetDesire(w.allies[5])
	AssertGe(dLate or 0, 0.80, string.format("Pos 5 at 5:53 with 450 total neutral HP left MUST stay in pull_farm to clear before :00 (got %.2f)", dLate or 0))
	local hit = nil
	w.allies[5].Action_AttackUnit = function(_, u) hit = u end
	SP.Think(w.allies[5])
	AssertTrue(hit == WORLD.neutralCreeps[1], "Pos 5 at 5:53 must actively attack the 165-HP leftover neutral to clear before :00")
end)

Test({
	id = "R36-GATHERED-OWN-CORNER-TORMENTOR-NOT-ABORTED-BY-SOLO-OUTER-POKE",
	name = "R36: Once 4-5 allies are ALREADY gathered at our own-half Tormentor under soft lock with zero HG/Ancient threat and no grouped enemy push, a solo outer-T2 poke MUST NOT abort Tormentor",
	source = "R36 / strategy/tormentor_decision.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 21 * 60 + 10, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 8500, level = 14, hpPct = 0.95, maxHp = 2300, atkDmg = 220, loc = Vector(6200, -6100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 8000, level = 14, hpPct = 0.95, maxHp = 2100, atkDmg = 200, loc = Vector(6350, -6150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 7200, level = 13, hpPct = 0.95, maxHp = 2000, atkDmg = 175, loc = Vector(6100, -6220, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 5000, level = 11, hpPct = 0.95, maxHp = 1650, atkDmg = 135, loc = Vector(6400, -6120, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 4000, level = 10, hpPct = 0.95, maxHp = 1550, atkDmg = 115, loc = Vector(6550, -6080, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 7800, level = 13, hpPct = 1.0, loc = Vector(-2000, 5500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 10200, level = 15, hpPct = 1.0, loc = Vector(-5900, -400, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 7200, level = 13, hpPct = 1.0, loc = Vector(1000, 4500, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 5800, level = 11, hpPct = 1.0, loc = Vector(3500, 1200, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 4500, level = 10, hpPct = 1.0, loc = Vector(1200, 2600, 128) },
		},
		towers = {
			{ team = TEAM_RADIANT, slot = TOWER_TOP_2, loc = Vector(-6160, -870, 128), hp = 2500, maxHp = 2500 },
			{ team = TEAM_RADIANT, slot = TOWER_BOT_1, loc = Vector(4950, -6080, 128), hp = 1800, maxHp = 1800 },
			{ team = TEAM_RADIANT, slot = TOWER_BOT_2, loc = Vector(-100, -6220, 128), hp = 2500, maxHp = 2500 },
		},
	})
	local st = w.Strategy.UpdateTracker()
	-- Simulate soft lock (past 1st cycle + 1 prior fail + slight deficit) AND 2 bots marked as outer defenders for the solo Top T2 poke
	st.tormentorDriverLastTick = DotaTime()
	st.tormentorFailCount = 1
	st.tormentorLockActive = true
	st.tormentorGatherStartedAt = DotaTime() - 25
	st.assignedDefenders[2] = { lane = LANE_TOP, untilTime = DotaTime() + 10 }
	st.assignedDefenders[3] = { lane = LANE_TOP, untilTime = DotaTime() + 10 }
	local dec = w.Strategy.EvaluateTormentorDecision(w.allies[3])
	AssertTrue(dec.active == true, string.format("5 allies already gathered at own-half Tormentor must finish it instead of aborting for a 1-man Top T2 poke (got phase=%s)", tostring(dec.phase)))
end)

Test({
	id = "R36-EVEN-3MAN-T2-SPLIT-DISBANDS-WHEN-5-ENEMIES-ALIVE",
	name = "R36: In an even game (-500 NW) with only 3 allies at enemy Mid T2 (2 teammates 6500u away) and all 5 enemies alive, push campaign MUST disband before a 3v5 collapse",
	source = "R36 / strategy/push_campaign.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 20 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 6500, level = 11, hpPct = 1.0,  loc = Vector(2520, 2300, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 6300, level = 10, hpPct = 1.0,  loc = Vector(2580, 2150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 6050, level = 10, hpPct = 0.58, loc = Vector(2520, 2300, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 3960, level = 10, hpPct = 1.0,  loc = Vector(-2600, -1880, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 3210, level = 7,  hpPct = 1.0,  loc = Vector(-2780, -2390, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 4600, level = 9,  alive = true, loc = Vector(5740, 2920, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 7900, level = 12, alive = true, loc = Vector(4070, 3030, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 5580, level = 9,  alive = true, loc = Vector(5940, -1110, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 5080, level = 9,  alive = true, loc = Vector(6080, -1860, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 3410, level = 8,  alive = true, loc = Vector(5610, -560, 128) },
		},
		towers = {
			{ team = TEAM_DIRE, slot = TOWER_MID_2, loc = Vector(2500, 2100, 128), hp = 2400, maxHp = 2500 },
		},
	})
	local st = w.Strategy.UpdateTracker()
	st.pushCampaign = { active = true, lane = LANE_MID, targetTier = 2, isCounterPush = false, startedAt = DotaTime() - 25, lastProgressAt = DotaTime() - 5, pushSquad = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true } }
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1])
	AssertFalse(camp ~= nil and camp.active, "3 allies at enemy Mid T2 in an even game with 2 teammates 6500u away and 5 enemies alive must disband immediately before a 3v5 wipe")
end)

Test({
	id = "R36-AEGIS-CARRIER-NO-FOUNTAIN-TP-AT-30PCT-HP",
	name = "R36: A post-laning Pos 1 Aegis carrier at 30% HP pushing enemy High Ground (>6200u from Fountain) MUST NOT burn a Town Portal home to Fountain and desert the team",
	source = "R36 / tp_scroll.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 40 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 16500, level = 21, hpPct = 0.30, hasAegis = true, mode = BOT_MODE_RETREAT, modeDesire = 0.85, recentlyDamagedByHero = true, loc = Vector(3200, 2600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 15800, level = 21, hpPct = 0.90, loc = Vector(3500, 2900, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 12800, level = 20, hpPct = 0.85, loc = Vector(3400, 2800, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 8500,  level = 19, hpPct = 0.85, loc = Vector(3300, 2700, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 9200,  level = 17, hpPct = 0.90, loc = Vector(3100, 2500, 128) },
		},
		enemies = {},
	})
	local tpDes = w.evalDefendTp(w.allies[1])
	AssertLe(tpDes or 0, 0.01, string.format("Aegis carrier at 30%% HP during an enemy HG siege MUST NOT TP home to Fountain (got %.2f)", tpDes or 0))
end)
