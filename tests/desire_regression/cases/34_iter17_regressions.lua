-- ============================================================================
-- Suite 34: Iteration-17 Neutral Regressions
-- Zero hero/ability/buff/item names — pure role/state-machine contracts.
-- ============================================================================

Test({
	id = "R17-EXPOSED-ANCIENT-CREEP-EMERGENCY-DEFEND",
	name = "R17: Exposed Ancient (0 T4s) attacked by lane creeps with 0 enemy heroes MUST trigger >=0.95 defend panic AND abort team push",
	source = "R17 / defend/desire.ts & push_campaign.lua exposed-Ancient creep emergency",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3250, activeBotIdx = 4,
		allies = {
			{ pid = 5, pos = 1, nw = 28000, level = 25, hpPct = 0.95, tpCd = 0, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(-2000, -1800, 128) },
			{ pid = 6, pos = 2, nw = 26000, level = 25, hpPct = 0.95, tpCd = 0, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(-2200, -2000, 128) },
			{ pid = 7, pos = 3, nw = 21000, level = 23, hpPct = 0.95, tpCd = 0, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(-2100, -1900, 128) },
			{ pid = 8, pos = 4, nw = 15000, level = 21, hpPct = 0.95, tpCd = 0, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(-2300, -2100, 128) },
			{ pid = 9, pos = 5, nw = 14000, level = 20, hpPct = 0.95, tpCd = 0, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(-2400, -2200, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 22000, level = 23, alive = false, respawnRemaining = 40, loc = Vector(-7000, -6500, 256) },
			{ pid = 1, pos = 2, nw = 21000, level = 23, alive = false, respawnRemaining = 45, loc = Vector(-7000, -6500, 256) },
			{ pid = 2, pos = 3, nw = 19000, level = 22, hpPct = 0.9, loc = Vector(-5500, -5000, 256) },
			{ pid = 3, pos = 4, nw = 14000, level = 20, hpPct = 0.9, loc = Vector(-5400, -4900, 256) },
			{ pid = 4, pos = 5, nw = 13000, level = 20, hpPct = 0.9, loc = Vector(-5600, -5100, 256) },
		},
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BASE_1] = true, [TOWER_BASE_2] = true,
			},
			[TEAM_RADIANT] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true,
			},
		},
		deadBarracks = {
			[TEAM_DIRE] = { [BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(5520, 5020, 256) },
			{ team = TEAM_RADIANT, loc = Vector(5560, 5040, 256) },
			{ team = TEAM_RADIANT, loc = Vector(5480, 4980, 256) },
			{ team = TEAM_RADIANT, loc = Vector(5500, 4950, 256) },
			{ team = TEAM_RADIANT, loc = Vector(5550, 4960, 256) },
			{ team = TEAM_RADIANT, loc = Vector(5460, 5010, 256) },
		},
		laneFrontLoc = {
			[TEAM_DIRE] = { [LANE_MID] = Vector(5500, 5000, 256) },
		},
	})
	local ourAnc = GetAncient(TEAM_DIRE)
	ourAnc._hp = math.floor(ourAnc._maxHp * 0.72)
	local dMid = w.loadMode("mode_defend_tower_mid_generic.lua").GetDesire()
	AssertTrue(dMid >= 0.95,
		"Assigned TP-ready defender MUST get >=0.95 emergency defend desire when creeps melt exposed Ancient (got " .. tostring(dMid) .. ")")
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1], LANE_MID)
	AssertTrue(camp ~= nil and not camp.active and camp.reason == "abort_defend_ancient_creeps",
		"Push campaign MUST abort with abort_defend_ancient_creeps when bare Ancient is dropping to creeps (got active=" .. tostring(camp and camp.active) .. ", reason=" .. tostring(camp and camp.reason) .. ")")
end)

Test({
	id = "R17-EXPOSED-ANCIENT-BASE-RACE-CONTINUES",
	name = "R17: When >=3 allies are already inside enemy base finishing a <45% HP enemy Ancient, do NOT abort base race for creep chip",
	source = "R17 / push_campaign.lua base-race finish exception",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3300, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 28000, level = 25, hpPct = 0.95, loc = Vector(-5600, -5200, 256) },
			{ pid = 6, pos = 2, nw = 26000, level = 25, hpPct = 0.95, loc = Vector(-5700, -5100, 256) },
			{ pid = 7, pos = 3, nw = 21000, level = 23, hpPct = 0.95, loc = Vector(-5500, -5300, 256) },
			{ pid = 8, pos = 4, nw = 15000, level = 21, hpPct = 0.95, loc = Vector(-5400, -5100, 256) },
			{ pid = 9, pos = 5, nw = 14000, level = 20, hpPct = 0.95, loc = Vector(-5800, -5200, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 22000, level = 23, alive = false, respawnRemaining = 40, loc = Vector(-7000, -6500, 256) },
			{ pid = 1, pos = 2, nw = 21000, level = 23, alive = false, respawnRemaining = 45, loc = Vector(-7000, -6500, 256) },
			{ pid = 2, pos = 3, nw = 19000, level = 22, alive = false, respawnRemaining = 35, loc = Vector(-7000, -6500, 256) },
			{ pid = 3, pos = 4, nw = 14000, level = 20, hpPct = 0.9, loc = Vector(-6200, -5800, 256) },
			{ pid = 4, pos = 5, nw = 13000, level = 20, hpPct = 0.9, loc = Vector(-6100, -5700, 256) },
		},
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BASE_1] = true, [TOWER_BASE_2] = true,
			},
			[TEAM_RADIANT] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_TOP_3] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BOT_1] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true,
				[TOWER_BASE_1] = true, [TOWER_BASE_2] = true,
			},
		},
		deadBarracks = {
			[TEAM_RADIANT] = {
				[BARRACKS_TOP_MELEE] = true, [BARRACKS_TOP_RANGED] = true,
				[BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true,
				[BARRACKS_BOT_MELEE] = true, [BARRACKS_BOT_RANGED] = true,
			},
		},
	})
	local ourAnc = GetAncient(TEAM_DIRE)
	ourAnc._hp = math.floor(ourAnc._maxHp * 0.72)
	local enAnc = GetAncient(TEAM_RADIANT)
	enAnc._hp = math.floor(enAnc._maxHp * 0.30)
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1], LANE_MID)
	AssertTrue(camp ~= nil and camp.reason ~= "abort_defend_ancient_creeps",
		"Base-race finishing <45% HP enemy Ancient with >=3 allies inside enemy base MUST NOT abort for creep chip (got reason=" .. tostring(camp and camp.reason) .. ")")
end)

Test({
	id = "R17-OUTER-CREEP-DEFEND-STILL-YIELDS-TO-TEAM-PUSH",
	name = "R17: Outer T2 lane with 0 enemy heroes and creeps STILL yields (0.0) when 4 teammates are actively pushing",
	source = "R17 / defend/desire.ts buildingTier<=2 team-push suppression preserved",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1800, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 15000, level = 18, hpPct = 0.95, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(2000, 1800, 128) },
			{ pid = 1, pos = 2, nw = 15000, level = 18, hpPct = 0.95, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(2100, 1900, 128) },
			{ pid = 2, pos = 3, nw = 13000, level = 17, hpPct = 0.95, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(1900, 1700, 128) },
			{ pid = 3, pos = 4, nw = 9000,  level = 15, hpPct = 0.95, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(2200, 1800, 128) },
			{ pid = 4, pos = 5, nw = 8500,  level = 15, hpPct = 0.95, activeMode = BOT_MODE_PUSH_TOWER_MID, loc = Vector(2050, 1850, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13000, level = 17, hpPct = 0.95, loc = Vector(4200, 3800, 128) },
			{ pid = 6, pos = 2, nw = 13000, level = 17, hpPct = 0.95, loc = Vector(4300, 3900, 128) },
			{ pid = 7, pos = 3, nw = 11000, level = 16, hpPct = 0.95, loc = Vector(4100, 3700, 128) },
			{ pid = 8, pos = 4, nw = 8000,  level = 14, hpPct = 0.95, loc = Vector(4400, 3800, 128) },
			{ pid = 9, pos = 5, nw = 7500,  level = 14, hpPct = 0.95, loc = Vector(4250, 3850, 128) },
		},
		deadTowers = {
			[TEAM_RADIANT] = { [TOWER_TOP_1] = true },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(-6150, -900, 128) },
			{ team = TEAM_DIRE, loc = Vector(-6120, -880, 128) },
			{ team = TEAM_DIRE, loc = Vector(-6180, -860, 128) },
		},
		laneFrontLoc = {
			[TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, -880, 128) },
		},
	})
	local dTop = w.loadMode("mode_defend_tower_top_generic.lua").GetDesire()
	AssertTrue(dTop <= 0.05,
		"Outer T2 lane with 0 enemy heroes MUST still yield to an active 4+ man team push (got " .. tostring(dTop) .. ")")
end)

Test({
	id = "R17-EXPOSED-ANCIENT-ZERO-CREEPS-ALLOWS-PUSH",
	name = "R17: Exposed 72% HP Ancient with 0 creeps at base MUST NOT trap allies in 0.98 defend panic or permanently block team push",
	source = "R17 / defend/desire.ts & push_campaign.lua anti-base-lock vs mega creeps",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3600, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 30000, level = 25, hpPct = 0.95, tpCd = 0, loc = Vector(3000, 2600, 128) },
			{ pid = 6, pos = 2, nw = 28000, level = 25, hpPct = 0.95, tpCd = 0, loc = Vector(3100, 2700, 128) },
			{ pid = 7, pos = 3, nw = 24000, level = 24, hpPct = 0.95, tpCd = 0, loc = Vector(2900, 2500, 128) },
			{ pid = 8, pos = 4, nw = 18000, level = 22, hpPct = 0.95, tpCd = 0, loc = Vector(3200, 2800, 128) },
			{ pid = 9, pos = 5, nw = 17000, level = 21, hpPct = 0.95, tpCd = 0, loc = Vector(5300, 4800, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 22000, level = 23, alive = false, respawnRemaining = 40, loc = Vector(-7000, -6500, 256) },
			{ pid = 1, pos = 2, nw = 21000, level = 23, alive = false, respawnRemaining = 45, loc = Vector(-7000, -6500, 256) },
			{ pid = 2, pos = 3, nw = 19000, level = 22, hpPct = 0.9, loc = Vector(-5500, -5000, 256) },
			{ pid = 3, pos = 4, nw = 14000, level = 20, hpPct = 0.9, loc = Vector(-5400, -4900, 256) },
			{ pid = 4, pos = 5, nw = 13000, level = 20, hpPct = 0.9, loc = Vector(-5600, -5100, 256) },
		},
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BASE_1] = true, [TOWER_BASE_2] = true,
			},
			[TEAM_RADIANT] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
			},
		},
		deadBarracks = {
			[TEAM_DIRE] = { [BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true },
			[TEAM_RADIANT] = { [BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true },
		},
		laneCreeps = {},
		laneFrontLoc = {
			[TEAM_DIRE] = { [LANE_MID] = Vector(2000, 1800, 128) },
		},
	})
	local ourAnc = GetAncient(TEAM_DIRE)
	ourAnc._hp = math.floor(ourAnc._maxHp * 0.72)
	local dMid = w.loadMode("mode_defend_tower_mid_generic.lua").GetDesire()
	AssertLe(dMid, 0.25, "Exposed 72% HP Ancient with 0 creeps MUST NOT trigger defend panic")
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1], LANE_MID)
	AssertTrue(camp ~= nil and camp.reason ~= "abort_defend_ancient_creeps",
		"Push campaign MUST NOT permanently abort when 0 creeps attack exposed Ancient (got reason=" .. tostring(camp and camp.reason) .. ")")
end)
