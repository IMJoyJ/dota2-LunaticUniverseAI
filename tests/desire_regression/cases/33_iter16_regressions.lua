-- ============================================================================
-- Suite 33: Iteration-16 Neutral Regressions
-- Zero hero/ability/buff/item names — pure role/state-machine contracts.
-- ============================================================================

Test({
	id = "R16-T2-DEFEND-VS-BATTERED-MARCH-AND-IMMINENT-RESPAWN",
	name = "R16: 4 full-HP allies + 1 ally respawning in 7s MUST defend healthy T2 vs 5 battered (35% HP) marching enemies instead of triggering prestage_hg",
	source = "R16 / tower_defense.lua enemy HP weighting & imminent allied respawn",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1120, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 5500, level = 10, hpPct = 1.0, tpCd = 0, loc = Vector(-2400, -1800, 128) },
			{ pid = 1, pos = 2, nw = 6000, level = 11, hpPct = 1.0, tpCd = 0, loc = Vector(-6200, -3200, 128) },
			{ pid = 2, pos = 3, nw = 5200, level = 10, alive = false, respawnRemaining = 7.0, tpCd = 0, loc = Vector(-6800, -6400, 256) },
			{ pid = 3, pos = 4, nw = 3200, level = 8,  hpPct = 0.90, tpCd = 0, loc = Vector(-2200, -1400, 128) },
			{ pid = 4, pos = 5, nw = 3100, level = 8,  hpPct = 1.0, tpCd = 0, loc = Vector(-2000, -1200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 4800, level = 9,  hpPct = 0.25, loc = Vector(-6170, 1200, 128) },
			{ pid = 6, pos = 2, nw = 5400, level = 10, hpPct = 0.90, loc = Vector(-5900, 1100, 128) },
			{ pid = 7, pos = 3, nw = 4700, level = 9,  hpPct = 0.28, loc = Vector(-6120, 1050, 128) },
			{ pid = 8, pos = 4, nw = 4400, level = 9,  hpPct = 0.48, loc = Vector(-6250, 950, 128) },
			{ pid = 9, pos = 5, nw = 4100, level = 8,  hpPct = 0.50, loc = Vector(-6100, 1150, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true } },
	})
	local topT2 = GetTower(TEAM_RADIANT, TOWER_TOP_2)
	w.Strategy.UpdateTracker()
	local ev = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_TOP, topT2, 2)
	AssertTrue(ev ~= nil and ev.decision ~= "prestage_hg" and ev.decision ~= "give_up",
		"Healthy 4+1(7s respawn) squad MUST defend Top T2 against 5 battered marching enemies (got decision=" .. tostring(ev and ev.decision) .. ")")
end)

Test({
	id = "R16-POST-ROSHAN-BATTERED-AEGIS-NO-INSTANT-PUSH",
	name = "R16: Battered post-Roshan squad (52% core avg HP, 53% HP Aegis carrier) MUST NOT immediately launch a new T2 push vs 3 alive enemies",
	source = "R16 / tracker_combat.lua BuildPushSquad post-Roshan Aegis core HP guard",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2290, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 12800, level = 17, hpPct = 0.53, hasAegis = true, loc = Vector(2700, -1100, 128) },
			{ pid = 1, pos = 2, nw = 13200, level = 18, hpPct = 0.50, loc = Vector(1400, -2200, 128) },
			{ pid = 2, pos = 3, nw = 11500, level = 17, hpPct = 0.55, loc = Vector(-3100, -200, 128) },
			{ pid = 3, pos = 4, nw = 6200,  level = 15, hpPct = 0.90, loc = Vector(1500, -2000, 128) },
			{ pid = 4, pos = 5, nw = 7400,  level = 16, hpPct = 0.70, loc = Vector(2100, 1600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13000, level = 17, alive = false, respawnRemaining = 25, loc = Vector(6500, 6200, 256) },
			{ pid = 6, pos = 2, nw = 12500, level = 17, alive = false, respawnRemaining = 28, loc = Vector(6500, 6200, 256) },
			{ pid = 7, pos = 3, nw = 11500, level = 16, hpPct = 1.0, loc = Vector(4100, -200, 128) },
			{ pid = 8, pos = 4, nw = 10200, level = 16, hpPct = 0.95, loc = Vector(6200, 5800, 256) },
			{ pid = 9, pos = 5, nw = 7800,  level = 14, hpPct = 1.0, loc = Vector(6100, 5700, 256) },
		},
	})
	local sq = w.Strategy.BuildPushSquad(LANE_MID, 2, Vector(2490, 2110, 128), false)
	AssertTrue(sq == nil,
		"Battered post-Roshan squad (52% core avg HP, 53% Aegis carrier) MUST heal/regroup before launching a new T2 push vs 3 alive enemies")
end)
