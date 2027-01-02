-- Suite 66: Iter-53 regressions (pull_farm IsFarming suppression, melee slow-BAT last-hit precision, overdue own-jungle bounty release)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R51-PULL-FARM-SUPPRESSES-ISFARMING-NO-MOBILITY-OR-NUKE-HIJACK",
	name = "Iter53: During Pos 5 pull_farm phase, J.IsFarming(bot) MUST stay false so BotLib farming spells (charges/nukes/blinks) never interrupt neutral last-hits or dive into 6 stacked neutrals",
	source = "Iter53 / aba_stack_pull.lua (SyncNoFarmFlag covers pull_farm)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1000, level = 2, hpPct = 0.80, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1000, level = 2, hpPct = 0.90, loc = Vector(5800, -4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 850,  level = 2, hpPct = 0.90, loc = Vector(5700, -4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 850,  level = 2, hpPct = 0.88, atkDmg = 64, atkRange = 150, loc = Vector(smallLoc.x - 120, smallLoc.y + 120, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 500, maxHp = 500 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 25, 128), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 60, smallLoc.y + 60, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local J = require(GetScriptDirectory() .. "/FunLib/jmz_func")
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5]) -- approach -> aggro
	WORLD.time = 2 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.laneCreeps = savedCreeps
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 2 * 60 + 24.0
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	w.allies[5]._activeMode = BOT_MODE_FARM
	w.allies[5]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 2 * 60 + 24.5
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	AssertFalse(J.IsFarming(w.allies[5]), "J.IsFarming MUST stay false during pull_farm so hero farming spells never hijack pulled neutrals")
	SP.OnEnd(w.allies[5])
	AssertTrue(J.IsFarming(w.allies[5]), "J.IsFarming MUST return true once pull_farm ends")
end)

Test({
	id = "R51-PULL-FARM-SLOW-MELEE-DOES-NOT-SWING-75HP-EARLY",
	name = "Iter53: During pull_farm, a slow-attack-point melee Pos 5 (64 dmg, 0.60s atkPoint) facing a 175-HP neutral targeted by 4 allied lane creeps MUST hold swing (not swing 60+ HP early and lose the kill on BAT cooldown), yet MUST swing at 115 HP",
	source = "Iter53 / aba_stack_pull.lua (pull_farm exact lhMult 1.12 & 26 DPS creep rate)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local neutLoc = Vector(smallLoc.x - 40, smallLoc.y + 40, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 21.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1400, level = 4, hpPct = 0.80, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 5, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1400, level = 4, hpPct = 0.90, loc = Vector(5800, -4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(5700, -4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.88, atkDmg = 64, atkRange = 150, loc = Vector(neutLoc.x - 105, neutLoc.y + 40, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		neutralCreeps = {
			{ loc = neutLoc, hp = 175, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 30, smallLoc.y, 128), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y - 20, 128), hp = 480, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y + 20, 128), hp = 500, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 10, smallLoc.y + 10, 128), hp = 500, maxHp = 500 },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(neutLoc.x - 40, neutLoc.y + 10, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(neutLoc.x - 20, neutLoc.y + 40, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(neutLoc.x + 30, neutLoc.y + 20, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(neutLoc.x - 180, neutLoc.y + 80, 128), hp = 300, maxHp = 300, name = "npc_dota_creep_badguys_ranged" },
		},
	})
	w.allies[5].GetAttackPoint = function() return 0.60 end
	w.allies[5].GetAttackSpeed = function() return 1.0 end
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5])
	WORLD.time = 4 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5])
	WORLD.laneCreeps = savedCreeps
	for ci = 1, 4 do WORLD.laneCreeps[ci]._attackTarget = WORLD.neutralCreeps[1] end
	WORLD.time = 4 * 60 + 24.0
	SP.Think(w.allies[5]) -- enters pull_farm
	w.allies[5].WasRecentlyDamagedByCreep = function() return false end
	local atkTgt = nil
	w.allies[5].Action_AttackUnit = function(_, u) atkTgt = u end
	WORLD.time = 4 * 60 + 25.0
	SP.Think(w.allies[5])
	AssertTrue(atkTgt == nil, "Slow-attack-point melee Pos 5 MUST NOT swing prematurely at 175-HP neutral (leaves ~60 HP alive during BAT cooldown)")
	WORLD.neutralCreeps[1]._hp = 115
	WORLD.time = 4 * 60 + 25.8
	SP.Think(w.allies[5])
	AssertEq(atkTgt, WORLD.neutralCreeps[1], "Slow-attack-point melee Pos 5 MUST swing cleanly at 115-HP neutral targeted by 4 allied creeps")
end)

Test({
	id = "R51-OVERDUE-OWN-BOUNTY-COLLECTED-WHEN-CORE-STABLE-ABOVE-48PCT",
	name = "Iter53: When own-jungle 8:00 Bounty Rune is overdue (>=70s past spawn, e.g. 9:20) and the lane core is stable at 57% HP (not recently hit by heroes), Pos 5 MUST collect the overdue own-jungle bounty (>=0.85) instead of starving team gold past 10:10",
	source = "Iter53 / rune/rune_desire.lua (overdueOwnBounty 0.48 duo threshold when core not recently damaged)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 9 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 2300, level = 6, maxHp = 1250, hpPct = 0.57, loc = Vector(-5000, 5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2700, level = 7, loc = Vector(300, 300, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 3000, level = 6, loc = Vector(5800, -4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 2000, level = 5, loc = Vector(5700, -4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1600, level = 5, maxHp = 1240, hpPct = 0.95, loc = Vector(-4200, 4900, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 2400, level = 5, loc = Vector(-6100, 4900, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 2100, level = 5, loc = Vector(-5800, 4600, 128) },
		},
		runes = {
			[RUNE_BOUNTY_1] = { status = RUNE_STATUS_AVAILABLE, type = RUNE_BOUNTY, loc = GetRuneSpawnLocation(RUNE_BOUNTY_1) },
		},
	})
	local rDes = w.loadMode("mode_rune_generic.lua").GetDesire()
	AssertGe(rDes or 0, 0.85, string.format("At 9:20 with 8:00 own-jungle bounty overdue and core stable at 57%% HP, Pos 5 MUST collect bounty (got %.2f)", rDes or 0))
	-- If core is actively taking hero damage at 57% HP, Pos 5 MUST still defer distant bounty (<0.80, never marching to bounty)!
	w.allies[1].WasRecentlyDamagedByAnyHero = function() return true end
	local rDesHit = w.loadMode("mode_rune_generic.lua").GetDesire()
	AssertLt(rDesHit or 0, 0.80, string.format("If 57%% HP core is actively taking hero damage 1v2, Pos 5 MUST still defer distant bounty (got %.2f)", rDesHit or 0))
end)
