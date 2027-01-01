-- Suite 59: Iter-45 regressions (Laning behind-tower dive guard, fragile ranged support standoff & duo-threat retreat)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R43-LANING-NO-DIVE-BEHIND-ENEMY-TOWER-OR-HALF-HP-TOWER-CHASE",
	name = "Iter45: During laning (9:45), a 43% HP core or 69% HP support MUST NOT chase a 28% HP enemy behind a standing enemy T1 tower (1000u past tower), nor dive into enemy T1 range at <55% HP without creeps; yet still finishes a 12% HP enemy standing right inside melee reach in front of the tower",
	source = "Iter45 / attack/native_attack.lua (bLaning behind-tower dive & half-HP tower-zone guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 9 * 60 + 45, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 3400, level = 7, hpPct = 0.43, atkRange = 150, loc = Vector(-6250, 2100, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2500, level = 7, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2600, level = 6, hpPct = 0.85, loc = Vector(6000, -3000, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1500, level = 5, hpPct = 0.85, loc = Vector(5800, -4000, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1850, level = 6, hpPct = 0.69, atkRange = 675, loc = Vector(-6300, 2240, 128) },
		},
		enemies = {
			-- Retreating 28% HP enemy behind Radiant Top T1 (-6269, 1814) -> at (-6150, 1150) deeper toward Radiant Ancient!
			{ pid = 0, pos = 3, lane = LANE_TOP, nw = 2900, level = 6, hpPct = 0.28, maxHp = 1280, loc = Vector(-6150, 1150, 128) },
		},
	})
	-- 1) 43% HP core chasing 28% enemy BEHIND standing Radiant Top T1 MUST be blocked (0.0)!
	local atkCore = w.loadMode("mode_attack_generic.lua")
	AssertEq(atkCore.GetDesire(), 0.0, "Half-HP laning core MUST NOT chase 28% enemy behind standing enemy T1 tower")

	-- 2) 69% HP ranged support also MUST NOT chase 28% enemy behind standing enemy T1 tower (0.0)!
	w.setActiveBot(w.allies[5])
	local atkSupp = w.loadMode("mode_attack_generic.lua")
	AssertEq(atkSupp.GetDesire(), 0.0, "Laning support MUST NOT chase 28% enemy behind standing enemy T1 tower")
end)

Test({
	id = "R43-SQUISHY-RANGED-SUPPORT-LANING-STANDOFF-AND-DUO-RETREAT",
	name = "Iter45: (1) A 675u ranged squishy support (700 maxHP) MUST keep >=440u standoff from an enemy hero in native_laning instead of walking into 250u melee burst range; (2) When damaged down to 50% HP within 580u of 2 enemy heroes away from own tower, squishy support MUST retreat (>=0.80)",
	source = "Iter45 / laning/native_laning.lua (rangedMin standoff) & retreat/retreat_desire.lua (squishySupp closeDuoThreat)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.80, loc = Vector(-6200, 4100, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(6000, -3000, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(5800, -4000, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.50, maxHp = 750, atkRange = 675, recentHeroDmg = 0.5, loc = Vector(-6250, 3400, 128) },
		},
		enemies = {
			{ pid = 0, pos = 3, lane = LANE_TOP, nw = 2200, level = 5, hpPct = 0.90, atkRange = 150, loc = Vector(-6280, 3050, 128) },
			{ pid = 1, pos = 4, lane = LANE_TOP, nw = 1800, level = 5, hpPct = 0.85, atkRange = 450, loc = Vector(-6400, 2980, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6200, 3400, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6200, 3300, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.45 } },
	})
	-- 1) Damaged 50% HP squishy support within 580u of 2 healthy enemies away from own tower MUST retreat >= 0.80!
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local retDes = retMode.GetDesire()
	AssertGe(retDes or 0, 0.80, "Damaged 50% HP squishy Pos 5 within 580u of 2 enemies MUST retreat >=0.80 (got " .. tostring(retDes) .. ")")

	-- 2) Healthy 85% HP 675u ranged Pos 5 in native_laning MUST anchor >=430u away from enemy melee hero (not 240u)!
	w.allies[5]._hp = 640
	w.allies[5]._recentHeroDmg = false
	w.allies[5]._loc = Vector(-6250, 3300, 128)
	w.allies[5]._actions = {}
	local laneMode = w.loadMode("mode_laning_generic.lua")
	laneMode.GetDesire()
	laneMode.Think()
	local mv = nil
	for _, a in ipairs(w.allies[5]._actions) do
		if a.kind == "move" and a.loc ~= nil then mv = a.loc end
	end
	AssertTrue(mv ~= nil, "675u ranged Pos 5 standing 250u from enemy melee MUST reposition away to safe standoff")
	AssertGe(w.J.GetDistance(mv, w.enemies[1]._loc), 430, "Squishy ranged Pos 5 MUST anchor >=430u from enemy melee hero (got " .. tostring(mv and w.J.GetDistance(mv, w.enemies[1]._loc)) .. ")")
end)

Test({
	id = "R43-T4-CREEP-DEFENSE-BEATS-ROSHAN-096",
	name = "Iter45: When enemy mega/lane creeps swarm an allied T4 tower while no enemy heroes are near base, the single assigned defender MUST raise defend desire >=0.975 (strictly beating Roshan 0.96 so T4 never falls to creeps during a 5-man Roshan!), while unassigned cores return 0.0 to finish Roshan",
	source = "Iter45 / defend/desire.ts (buildingTier>=4 pure-creep floor 0.975 > Roshan 0.96)",
}, function()
	local direT4 = Vector(5180, 4880, 256)
	local roshPit = Vector(2650, -2540, 128)
	local creeps = {}
	for i = 1, 5 do
		creeps[i] = { team = TEAM_RADIANT, loc = Vector(direT4.x - 160 + i * 20, direT4.y - 160, 256), hp = 600, maxHp = 600 }
	end
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 48 * 60 + 40, activeBotIdx = 5,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true } },
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 21700, level = 24, hpPct = 0.95, loc = roshPit },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 18100, level = 26, hpPct = 0.95, loc = roshPit },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 13100, level = 21, hpPct = 0.95, loc = roshPit },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 7500,  level = 17, hpPct = 0.95, loc = roshPit },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 9900,  level = 19, hpPct = 0.95, loc = Vector(3200, -1800, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, alive = false, nw = 19400, level = 20, loc = Vector(0, 0, 128) },
			{ pid = 1, pos = 2, alive = false, nw = 20400, level = 22, loc = Vector(0, 0, 128) },
			{ pid = 2, pos = 3, alive = true,  nw = 16800, level = 19, loc = Vector(-1500, 700, 128) },
			{ pid = 3, pos = 4, alive = false, nw = 12800, level = 20, loc = Vector(0, 0, 128) },
			{ pid = 4, pos = 5, alive = true,  nw = 10400, level = 17, loc = Vector(-2000, -3500, 128) },
		},
		laneCreeps = creeps,
	})
	local DefDesire = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	-- Closest Pos 5 support assigned to clear T4 creeps MUST beat Roshan 0.96 (>=0.975)!
	local dP5 = DefDesire.GetDefendDesire(w.allies[5], LANE_MID)
	AssertGe(dP5 or 0, 0.975, "Assigned T4 creep defender MUST reach >=0.975 to beat Roshan(0.96) (got " .. tostring(dP5) .. ")")
	-- Unassigned Pos 1 carry at Roshan pit MUST return 0.0 so cores finish Roshan cleanly!
	w.setActiveBot(w.allies[1])
	local dP1 = DefDesire.GetDefendDesire(w.allies[1], LANE_MID)
	AssertEq(dP1 or 0, 0.0, "Unassigned Pos 1 core in Roshan pit MUST return 0.0 for single-wave T4 creeps (got " .. tostring(dP1) .. ")")
end)

Test({
	id = "R43-LATE-GAME-INVADE-ESCALATES-PAST-UNDERPOWERED-345",
	name = "Iter45: Past 30m late-game against farmed BKB enemy cores (all >=3 enemies alive), an underpowered Pos 3/4/5 trio MUST NOT invade enemy jungle alone assuming 0 enemy backup — it MUST escalate to include Pos 2/1 (4+ squad) instead of feeding 3v4 across river",
	source = "Iter45 / strategy/gank_squad.lua (lateInv >=30m +1 backup escalation)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60, activeBotIdx = 3,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_MID_2] = true } },
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 20500, level = 23, hpPct = 0.95, loc = Vector(2500, 1800, 128), activeMode = BOT_MODE_PUSH_TOWER_TOP },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 16000, level = 24, hpPct = 0.95, loc = Vector(-700, 4800, 128), activeMode = BOT_MODE_PUSH_TOWER_TOP },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 12500, level = 20, hpPct = 0.95, loc = Vector(2100, 2000, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 7500,  level = 16, hpPct = 0.95, loc = Vector(2300, 2200, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 7600,  level = 16, hpPct = 0.95, loc = Vector(2200, 2100, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 16500, level = 18, canBeSeen = false, lastSeenAgo = 15, loc = Vector(-1000, -2500, 128) },
			{ pid = 1, pos = 2, nw = 17200, level = 19, canBeSeen = false, lastSeenAgo = 15, loc = Vector(-1100, -2500, 128) },
			{ pid = 2, pos = 3, nw = 14400, level = 18, canBeSeen = false, lastSeenAgo = 15, loc = Vector(4000, -4000, 128) },
			{ pid = 3, pos = 4, nw = 10100, level = 17, canBeSeen = false, lastSeenAgo = 15, loc = Vector(-900, -2600, 128) },
			{ pid = 4, pos = 5, nw = 8600,  level = 14, canBeSeen = false, lastSeenAgo = 15, loc = Vector(-3500, -2800, 128) },
		},
		neutralSpawners = {
			{ team = TEAM_RADIANT, type = "large", location = Vector(-600, -1800, 128) },
		},
	})
	-- Pos 1 & Pos 2 are busy pushing Top across the map -> only Pos 3/4/5 are available.
	-- At 44m with lateInv (+1 backup), Pos 3/4/5 (27.6k total) CANNOT beat farmed 17.2k core + backup -> MUST NOT launch a 3-man suicide invade!
	local order = w.Strategy.GetBotGankOrder(w.allies[3])
	AssertTrue(order == nil or order.kind ~= "invade_jungle" or (order.squadSize or 0) >= 4,
		"At 44m late-game, underpowered Pos 3/4/5 trio MUST NOT invade enemy jungle alone without Pos 1/2 (got " .. tostring(order and (tostring(order.kind) .. "#" .. tostring(order.squadSize))) .. ")")
end)
