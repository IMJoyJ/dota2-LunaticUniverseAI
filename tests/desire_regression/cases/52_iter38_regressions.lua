-- ============================================================================
-- Suite 52: Iter-38 Structural Regressions (100% Neutral, Lineup-Agnostic)
-- Covers:
--   1) R36-T1-SWARMED-MULTI-TP-GIVEUP: 5 enemies swarming a half-HP outer T1
--      while all 5 allies are scattered across the map (even with teleport
--      ready) MUST account for multi-TP stagger + swarmed-zone reroute and
--      trigger give_up instead of staggered 2v5 feeds.
--   2) R36-PRESTAGE-HG-STICKY-ON-RESPAWN: Once an outer T2 has been conceded
--      into prestage_hg, a dead support respawning in Fountain while enemies
--      are still actively sieging that battered T2 MUST NOT un-concede T2 and
--      march defenders downhill off High Ground into a wipe.
--   3) R36-PRESTAGE-HG-EXEMPTS-FAR-COUNTERPUSH-CORES: During outer T2
--      prestage_hg (T2 still standing, Ancient safe, zero enemies on HG),
--      Pos 1/2 cores already counter-pushing opposite lanes (>3800u from
--      Ancient, >3200u from T2) MUST stay unassigned even if 1-2 supports
--      are temporarily dead/respawning.
--   4) R36-BEHIND-4V5-FIVE-MAN-T2-PRESTAGES-HG: Behind team shorthanded 4v5
--      against a 5-man outer T2 siege (even with Pos 1 within 2800u) MUST
--      cleanly concede into prestage_hg rather than holding 4v5 on a doomed T2.
-- ============================================================================

Test({
	id = "R36-T1-SWARMED-MULTI-TP-GIVEUP",
	name = "Iter38: 5 enemies swarming a 900 HP outer T1 while all 5 allies are >4500u away MUST give_up despite ready teleports",
	source = "Iter38 / strategy/tower_defense.lua (multi-TP stagger + T1 swarmed ETA)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 14 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 4000, level = 8, hpPct = 0.58, tpCd = 0, loc = Vector(-2400, -6500, 128) },
			{ pid = 1, pos = 2, nw = 3800, level = 9, hpPct = 0.90, tpCd = 0, loc = Vector(-1500, -200, 128) },
			{ pid = 2, pos = 3, nw = 3200, level = 7, hpPct = 1.00, tpCd = 0, loc = Vector(-5600, -1500, 128) },
			{ pid = 3, pos = 4, nw = 2300, level = 7, hpPct = 1.00, tpCd = 0, loc = Vector(100, -2000, 128) },
			{ pid = 4, pos = 5, nw = 2600, level = 7, hpPct = 0.95, tpCd = 0, loc = Vector(-4700, 700, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 3200, level = 8, hpPct = 0.98, loc = Vector(4950, -6100, 128) },
			{ pid = 6, pos = 2, nw = 5200, level = 9, hpPct = 0.92, loc = Vector(4700, -5600, 128) },
			{ pid = 7, pos = 3, nw = 3200, level = 7, hpPct = 0.85, loc = Vector(5150, -6150, 128) },
			{ pid = 8, pos = 4, nw = 2100, level = 6, hpPct = 1.00, loc = Vector(4620, -5300, 128) },
			{ pid = 9, pos = 5, nw = 2500, level = 7, hpPct = 0.88, loc = Vector(5250, -5700, 128) },
		},
	})
	local botT1 = GetTower(TEAM_RADIANT, TOWER_BOT_1)
	botT1._hp = 920
	local ev = w.Strategy.EvaluateTowerDefense(w.allies[1], LANE_BOT, botT1, 1)
	AssertEq(ev.decision, "give_up",
		string.format("Scattered 5 allies vs 5 enemies swarming 920 HP outer Bot T1 must give_up (got %s)", tostring(ev.decision)))
	AssertFalse(ev.assigned, "Give-up T1 must not assign distant cores")
end)

Test({
	id = "R36-PRESTAGE-HG-STICKY-ON-RESPAWN",
	name = "Iter38: Conceded outer T2 prestage_hg stays sticky when a support respawns mid-siege instead of marching defenders off High Ground",
	source = "Iter38 / strategy/tower_defense.lua (stickyConcededT2)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 21 * 60 + 25, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 6000, level = 10, hpPct = 0.90, loc = Vector(-6400, -3550, 256) },
			{ pid = 1, pos = 2, nw = 5200, level = 10, hpPct = 1.00, loc = Vector(-6500, -3650, 256) },
			{ pid = 2, pos = 3, nw = 5500, level = 9,  hpPct = 1.00, loc = Vector(-6350, -3450, 256) },
			{ pid = 3, pos = 4, nw = 2600, level = 8,  hpPct = 1.00, loc = Vector(-6550, -3700, 256) },
			{ pid = 4, pos = 5, nw = 3400, level = 9,  hpPct = 1.00, loc = Vector(-6900, -6400, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 5500, level = 10, hpPct = 0.98, loc = Vector(-6250, -700, 128) },
			{ pid = 6, pos = 2, nw = 7800, level = 11, hpPct = 0.95, loc = Vector(3500, -1000, 128) },
			{ pid = 7, pos = 3, nw = 5900, level = 10, hpPct = 0.92, loc = Vector(-6350, -820, 128) },
			{ pid = 8, pos = 4, nw = 4300, level = 9,  hpPct = 0.88, loc = Vector(-6100, -600, 128) },
			{ pid = 9, pos = 5, nw = 4700, level = 9,  hpPct = 0.90, loc = Vector(-6150, -680, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
	})
	local topT2 = GetTower(TEAM_RADIANT, TOWER_TOP_2)
	topT2._hp = 1250
	w.State.undefendable[LANE_TOP] = { untilTime = WORLD.time + 10.0, tower = topT2 }
	local ev = w.Strategy.EvaluateTowerDefense(w.allies[3], LANE_TOP, topT2, 2)
	AssertEq(ev.decision, "prestage_hg",
		string.format("Already-conceded half-HP Top T2 under 4-man siege must stay prestage_hg on support respawn (got %s)", tostring(ev.decision)))
	AssertTrue(ev.undefendable and ev.preStageHG, "Sticky prestage_hg must keep T2 marked undefendable")
end)

Test({
	id = "R36-PRESTAGE-HG-EXEMPTS-FAR-COUNTERPUSH-CORES",
	name = "Iter38: Outer T2 prestage_hg MUST exempt Pos 1/2 cores already counter-pushing opposite lanes even when 2 supports are dead",
	source = "Iter38 / strategy/tower_defense.lua (farCounterCorePre)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 21 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 5900, level = 10, hpPct = 0.65, tpCd = 0, loc = Vector(5800, -2800, 128) },
			{ pid = 1, pos = 2, nw = 5200, level = 10, hpPct = 1.00, tpCd = 0, loc = Vector(-600, -200, 128) },
			{ pid = 2, pos = 3, nw = 5400, level = 9,  hpPct = 1.00, tpCd = 0, loc = Vector(-6300, -3200, 256) },
			{ pid = 3, pos = 4, nw = 2500, level = 8,  alive = false, respawnRemaining = 12, loc = Vector(-6900, -6400, 256) },
			{ pid = 4, pos = 5, nw = 3300, level = 9,  alive = false, respawnRemaining = 20, loc = Vector(-6900, -6400, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 5300, level = 9,  hpPct = 1.00, loc = Vector(-6200, -600, 128) },
			{ pid = 6, pos = 2, nw = 7500, level = 11, hpPct = 0.95, loc = Vector(4200, -200, 128) },
			{ pid = 7, pos = 3, nw = 5800, level = 9,  hpPct = 0.85, loc = Vector(-6350, -780, 128) },
			{ pid = 8, pos = 4, nw = 4200, level = 8,  hpPct = 1.00, loc = Vector(-6100, -500, 128) },
			{ pid = 9, pos = 5, nw = 4600, level = 8,  hpPct = 1.00, loc = Vector(-6150, -550, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
	})
	local topT2 = GetTower(TEAM_RADIANT, TOWER_TOP_2)
	local evP1 = w.Strategy.EvaluateTowerDefense(w.allies[1], LANE_TOP, topT2, 2)
	local evP2 = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_TOP, topT2, 2)
	local evP3 = w.Strategy.EvaluateTowerDefense(w.allies[3], LANE_TOP, topT2, 2)
	AssertEq(evP1.decision, "prestage_hg", string.format("3v4 Top T2 siege must trigger prestage_hg (got %s)", tostring(evP1.decision)))
	AssertFalse(evP1.assigned, "Pos 1 counter-pushing Bot 12000u away must NOT be pulled home by outer T2 prestage_hg")
	AssertFalse(evP2.assigned, "Pos 2 pushing Mid outside base must NOT be pulled home by outer T2 prestage_hg")
	AssertTrue(evP3.assigned, "Pos 3 near base MUST still pre-stage behind Top T3")
end)

Test({
	id = "R36-BEHIND-4V5-FIVE-MAN-T2-PRESTAGES-HG",
	name = "Iter38: Behind team shorthanded 4v5 vs 5-man outer T2 siege MUST prestage_hg even if Pos 1 is within 2800u",
	source = "Iter38 / strategy/tower_defense.lua (useBehind345Outer 4v5 guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 16 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 4100, level = 8, hpPct = 1.00, loc = Vector(-1900, -6200, 128) },
			{ pid = 1, pos = 2, nw = 3900, level = 9, hpPct = 0.90, loc = Vector(-4700, 800, 128) },
			{ pid = 2, pos = 3, nw = 3800, level = 7, hpPct = 0.95, loc = Vector(-1400, -5000, 128) },
			{ pid = 3, pos = 4, nw = 2300, level = 7, hpPct = 1.00, loc = Vector(-3600, -3300, 128) },
			{ pid = 4, pos = 5, nw = 2500, level = 8, alive = false, respawnRemaining = 18, loc = Vector(-6900, -6400, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 3800, level = 8, hpPct = 0.98, loc = Vector(-200, -6400, 128) },
			{ pid = 6, pos = 2, nw = 5800, level = 9, hpPct = 0.95, loc = Vector(-210, -6350, 128) },
			{ pid = 7, pos = 3, nw = 4000, level = 7, hpPct = 0.90, loc = Vector(-220, -6450, 128) },
			{ pid = 8, pos = 4, nw = 2700, level = 6, hpPct = 1.00, loc = Vector(170, -6200, 128) },
			{ pid = 9, pos = 5, nw = 2900, level = 7, hpPct = 1.00, loc = Vector(160, -6260, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_BOT_1] = true } },
	})
	local botT2 = GetTower(TEAM_RADIANT, TOWER_BOT_2)
	local evP1 = w.Strategy.EvaluateTowerDefense(w.allies[1], LANE_BOT, botT2, 2)
	local evP2 = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_BOT, botT2, 2)
	AssertEq(evP1.decision, "prestage_hg",
		string.format("Behind 4v5 vs 5-man outer Bot T2 siege must prestage_hg (got %s)", tostring(evP1.decision)))
	AssertFalse(evP2.assigned, "Pos 2 on Top lane must stay pushing opposite lane during Bot T2 prestage_hg")
end)

Test({
	id = "R36-AEGIS-STAY-CHECK-NO-MIDFIGHT-ABORT",
	name = "Iter38: Active 5-man Aegis push stay-check MUST NOT collapse mid-fight when 1 support dips low HP",
	source = "Iter38 / strategy/tracker_combat.lua (Aegis stayCheck margin)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 34 * 60 + 45, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 10700, level = 15, hpPct = 1.00, hasAegis = true, loc = Vector(-1200, 6000, 128) },
			{ pid = 1, pos = 2, nw = 10400, level = 16, hpPct = 1.00, loc = Vector(-1150, 6050, 128) },
			{ pid = 2, pos = 3, nw = 11600, level = 14, hpPct = 0.25, loc = Vector(-350, 5980, 128) },
			{ pid = 3, pos = 4, nw = 5150,  level = 13, hpPct = 0.90, loc = Vector(-500, 6000, 128) },
			{ pid = 4, pos = 5, nw = 6450,  level = 13, hpPct = 0.95, loc = Vector(-1250, 5920, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10550, level = 15, hpPct = 1.00, loc = Vector(900, 5600, 128) },
			{ pid = 6, pos = 2, nw = 13650, level = 16, hpPct = 1.00, loc = Vector(1200, 5200, 128) },
			{ pid = 7, pos = 3, nw = 8500,  level = 13, hpPct = 0.90, loc = Vector(600, 5500, 128) },
			{ pid = 8, pos = 4, nw = 7050,  level = 12, hpPct = 0.50, loc = Vector(700, 5400, 128) },
			{ pid = 9, pos = 5, nw = 7200,  level = 13, hpPct = 0.95, loc = Vector(500, 5300, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true } },
	})
	local topT2 = GetTower(TEAM_DIRE, TOWER_TOP_2)
	local staySq = w.Strategy.BuildPushSquad(LANE_TOP, 2, topT2:GetLocation(), true)
	AssertTrue(staySq ~= nil, "5-man Aegis push stay-check must NOT collapse mid-fight just because 1 ally dipped to 25% HP")
end)

Test({
	id = "R36-FOUR-VS-TWO-AT-T3-CONVERTS-HG-PUSH",
	name = "Iter38: 4 full-HP allies standing outside enemy Mid T3 with 3 enemies dead (20s+ respawn) MUST launch HG push instead of stalling in push=none",
	source = "Iter38 / strategy/tracker_combat.lua (closeWipeConvert HG siege discount)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 54 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 17000, level = 22, hpPct = 1.00, loc = Vector(2790, 2200, 128) },
			{ pid = 1, pos = 2, nw = 24000, level = 26, hpPct = 1.00, loc = Vector(2720, 2130, 128) },
			{ pid = 2, pos = 3, nw = 19200, level = 22, hpPct = 1.00, loc = Vector(2430, 1990, 128) },
			{ pid = 3, pos = 4, nw = 12500, level = 23, hpPct = 1.00, loc = Vector(2110, 1970, 128) },
			{ pid = 4, pos = 5, nw = 11000, level = 21, alive = false, respawnRemaining = 15, loc = Vector(-6900, -6400, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 24800, level = 25, hpPct = 1.00, loc = Vector(-4390, 4130, 128) },
			{ pid = 6, pos = 2, nw = 24100, level = 24, hpPct = 0.90, loc = Vector(1920, -4310, 128) },
			{ pid = 7, pos = 3, nw = 17500, level = 22, alive = false, respawnRemaining = 45, loc = Vector(6900, 6400, 256) },
			{ pid = 8, pos = 4, nw = 12900, level = 18, alive = false, respawnRemaining = 20, loc = Vector(6900, 6400, 256) },
			{ pid = 9, pos = 5, nw = 13300, level = 19, alive = false, respawnRemaining = 22, loc = Vector(6900, 6400, 256) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_MID] = 0.72 } },
	})
	local midT3 = GetTower(TEAM_DIRE, TOWER_MID_3)
	local sq = w.Strategy.BuildPushSquad(LANE_MID, 3, midT3:GetLocation(), false)
	AssertTrue(sq ~= nil, "4 full-HP allies standing outside Mid T3 vs 2 alive enemies (3 dead 20s+) MUST launch HG push")
end)

Test({
	id = "R36-LV16-LOW-AD-CASTER-SKIPS-ANCIENTS",
	name = "Iter38: Level 17 low-AD spellcaster with zero farm items MUST hard-skip Ancient camps in both control-zone and behind-safe-farm pickers",
	source = "Iter38 / control_zone.lua & behind_safe_farm.lua (remove Lv16 Ancient bypass)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 40 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 11900, level = 17, hpPct = 0.95, maxHp = 2100, loc = Vector(-1500, -6400, 128) },
			{ pid = 1, pos = 2, nw = 14800, level = 20, hpPct = 1.00, loc = Vector(-500, 100, 128) },
			{ pid = 2, pos = 3, nw = 14500, level = 17, hpPct = 1.00, loc = Vector(-4500, 2000, 128) },
			{ pid = 3, pos = 4, nw = 7500,  level = 16, hpPct = 1.00, loc = Vector(-900, -5000, 128) },
			{ pid = 4, pos = 5, nw = 7800,  level = 16, hpPct = 1.00, loc = Vector(-1800, -5400, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 15600, level = 18, loc = Vector(4500, 4500, 128) },
			{ pid = 6, pos = 2, nw = 17700, level = 19, loc = Vector(4200, 4200, 128) },
			{ pid = 7, pos = 3, nw = 12200, level = 16, loc = Vector(4000, 4000, 128) },
			{ pid = 8, pos = 4, nw = 8900,  level = 14, loc = Vector(4800, 4800, 128) },
			{ pid = 9, pos = 5, nw = 10400, level = 16, loc = Vector(4600, 4600, 128) },
		},
	})
	w.allies[1].GetAttackDamage = function() return 105 end
	w.allies[1].GetHealthRegen = function() return 6.0 end
	local ancientOnly = {
		{ cattr = { location = Vector(-2400, -7800, 128), type = "ancient", team = TEAM_RADIANT } },
	}
	AssertTrue(w.Strategy.PickControlZoneNeutralCamp(w.allies[1], ancientOnly) == nil,
		"Lv17 low-AD spellcaster must hard-skip Ancient camp in PickControlZoneNeutralCamp")
	AssertTrue(w.Strategy.PickBestSafeNeutralCamp(w.allies[1], ancientOnly) == nil,
		"Lv17 low-AD spellcaster must hard-skip Ancient camp in PickBestSafeNeutralCamp")
end)

Test({
	id = "R36-DISBAND-NO-ABANDON-HEALTHY-EVEN-TEAMFIGHT",
	name = "Iter38: Full-HP ally locked in an immediate even 4v4 clash MUST NOT abandon teammates via lowHPDisbandUntil 0.90 retreat override",
	source = "Iter38 / retreat_desire.lua (engagedEvenFight guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 34 * 60 + 48, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 10700, level = 15, hpPct = 1.00, loc = Vector(-1050, 5950, 128) },
			{ pid = 1, pos = 2, nw = 10400, level = 16, hpPct = 1.00, loc = Vector(-1000, 6000, 128) },
			{ pid = 2, pos = 3, nw = 11600, level = 14, hpPct = 0.45, loc = Vector(-800, 5950, 128) },
			{ pid = 3, pos = 4, nw = 5150,  level = 13, hpPct = 0.85, loc = Vector(-850, 5900, 128) },
			{ pid = 4, pos = 5, nw = 6450,  level = 13, hpPct = 0.90, loc = Vector(-1100, 5900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10550, level = 15, hpPct = 1.00, loc = Vector(-600, 5850, 128) },
			{ pid = 6, pos = 2, nw = 13650, level = 16, hpPct = 0.85, loc = Vector(-550, 5900, 128) },
			{ pid = 7, pos = 3, nw = 8500,  level = 13, hpPct = 0.80, loc = Vector(-650, 5800, 128) },
			{ pid = 8, pos = 4, nw = 7050,  level = 12, hpPct = 0.55, loc = Vector(-700, 5850, 128) },
			{ pid = 9, pos = 5, nw = 7200,  level = 13, hpPct = 0.90, loc = Vector(3500, 4500, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true } },
	})
	w.State.lowHPDisbandUntil = WORLD.time + 10.0
	local RetDesire = require(GetScriptDirectory() .. "/FunLib/retreat/retreat_desire")
	local st = { fRetreatFromRoshanTime = 0, fCurrentRunTime = 0, fShouldRunTime = 0, fRetreatHoldUntil = -90, fRetreatHoldDesire = 0, bHardStay = false }
	local d = RetDesire.GetDesire(w.allies[2], st)
	AssertTrue(d < BOT_MODE_DESIRE_VERYHIGH,
		string.format("Full-HP core inside immediate 5v4 teamfight must NOT flee via disband override (got %.2f)", d))
end)
