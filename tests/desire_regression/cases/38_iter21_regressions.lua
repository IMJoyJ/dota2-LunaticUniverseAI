-- ============================================================================
-- Suite 38: Iteration-21 Neutral Regressions
-- Zero hero/ability/buff/item names — pure T2-push depth & stall contracts.
-- ============================================================================

Test({
	id = "R21-NO-CHASE-BEHIND-ALIVE-PUSH-T2",
	name = "R21: During an active T2 push with >=3 enemies alive, chasing a healthy hero behind the standing T2 toward enemy base MUST be blocked; fighting in front or vs <=2 alive enemies stays allowed",
	source = "R21 / invade_routes.lua IsBehindAlivePushT2 & native_attack.lua depth guard",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2260, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 13000, level = 17, hpPct = 0.95, loc = Vector(-1200, 5950, 128) },
			{ pid = 1, pos = 2, nw = 17000, level = 20, hpPct = 0.95, loc = Vector(-1100, 5900, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 16, hpPct = 0.90, loc = Vector(-1300, 5850, 128) },
			{ pid = 3, pos = 4, nw = 8000,  level = 15, hpPct = 0.95, loc = Vector(-1400, 5900, 128) },
			{ pid = 4, pos = 5, nw = 9000,  level = 16, hpPct = 0.95, loc = Vector(-1350, 5950, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 14000, level = 18, hpPct = 1.0, loc = Vector(3000, -1000, 128) },
			{ pid = 6, pos = 2, nw = 10000, level = 15, hpPct = 1.0, loc = Vector(5400, 4900, 256) },
			{ pid = 7, pos = 3, nw = 11000, level = 16, hpPct = 1.0, loc = Vector(5500, 5000, 256) },
			{ pid = 8, pos = 4, nw = 9000,  level = 15, hpPct = 0.75, loc = Vector(300, 5080, 128) },
			{ pid = 9, pos = 5, nw = 6000,  level = 13, hpPct = 0.85, loc = Vector(600, 5150, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true } },
	})
	-- Activate Top T2 push campaign directly via EvaluatePushCampaign
	local camp = w.Strategy.EvaluatePushCampaign(w.bot, LANE_TOP)
	AssertTrue(camp ~= nil and camp.active and camp.targetTier == 2 and camp.lane == LANE_TOP,
		"Expected active Top T2 push campaign (got lane=" .. tostring(camp and camp.lane) .. ", tier=" .. tostring(camp and camp.targetTier) .. ")")

	-- Dire T2 Top is at (-128, 6016); (300, 5080) is strictly BEHIND it toward Dire Ancient!
	AssertTrue(w.Strategy.IsBehindAlivePushT2(Vector(300, 5080, 128), 0.75),
		"Point (300, 5080) behind alive Dire T2 Top vs healthy target with 5 enemies alive MUST be blocked")
	-- Fighting IN FRONT of Dire T2 Top (-900, 5980) MUST stay allowed!
	AssertTrue(not w.Strategy.IsBehindAlivePushT2(Vector(-900, 5980, 128), 0.75),
		"Point (-900, 5980) in front of Dire T2 Top MUST stay allowed")
	-- Low-HP execute (<18% HP) behind T2 MUST stay allowed!
	AssertTrue(not w.Strategy.IsBehindAlivePushT2(Vector(300, 5080, 128), 0.12),
		"Low-HP execute (12% HP) behind T2 MUST stay allowed")
end)

Test({
	id = "R21-OUTER-PUSH-STALL-BREAKS-AFTER-75S-NO-DAMAGE",
	name = "R21: An outer T2 push campaign with 0 tower damage for >=75s against 5 alive enemies MUST abort instead of stalling indefinitely",
	source = "R21 / push_campaign.lua stalledNoProgress anti-deadlock timeout",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1800, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 14000, level = 17, hpPct = 0.95, loc = Vector(-1400, 5900, 128) },
			{ pid = 1, pos = 2, nw = 16000, level = 19, hpPct = 0.95, loc = Vector(-1350, 5920, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 16, hpPct = 0.90, loc = Vector(-1450, 5880, 128) },
			{ pid = 3, pos = 4, nw = 8000,  level = 14, hpPct = 0.95, loc = Vector(-1500, 5860, 128) },
			{ pid = 4, pos = 5, nw = 8500,  level = 15, hpPct = 0.95, loc = Vector(-1420, 5840, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10000, level = 15, hpPct = 1.0, loc = Vector(600, 5400, 128) },
			{ pid = 6, pos = 2, nw = 9000,  level = 14, hpPct = 1.0, loc = Vector(500, 5500, 128) },
			{ pid = 7, pos = 3, nw = 10500, level = 15, hpPct = 1.0, loc = Vector(400, 5600, 128) },
			{ pid = 8, pos = 4, nw = 7000,  level = 13, hpPct = 1.0, loc = Vector(450, 5550, 128) },
			{ pid = 9, pos = 5, nw = 6000,  level = 12, hpPct = 1.0, loc = Vector(550, 5450, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true } },
	})
	local c1 = w.Strategy.EvaluatePushCampaign(w.bot, LANE_TOP)
	AssertTrue(c1 ~= nil and c1.active and c1.targetTier == 2,
		"Outer T2 push campaign should start when team leads decisively")

	-- Advance 80s with ZERO tower damage and all 5 enemies still alive (waveclear stalemate)
	WORLD.time = 1880
	local c2 = w.Strategy.EvaluatePushCampaign(w.bot, LANE_TOP)
	AssertTrue(c2 == nil or not c2.active,
		"Stalled outer T2 push (0 damage for 80s vs 5 alive enemies) MUST abort instead of locking team forever")
end)
