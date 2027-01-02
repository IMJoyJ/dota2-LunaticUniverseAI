-- Suite 68: Iter-55 regressions
--   1) Aegis carrier retreating critically low HP far from objective pauses active push stay-check
--   2) No-Aegis HG climb vs >=4 alive defenders requires real total NW lead (not 1-kill transient liveLead)
--   3) Outer T1 push campaign never skips defending our own full-HP outer T2 tower
--   4) Unstaged outer T2 push escort never walks closer to enemy T2 than the safe hold distance
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R53-AEGIS-CARRIER-LOW-HP-RETREAT-DISBANDS-STAYCHECK",
	name = "Iter55: When the revival-token carrier drops to 10% HP and retreats 8,000u toward Fountain while >=2 enemies are alive, active BuildPushSquad(isStayCheck=true) MUST disband instead of letting 4 teammates fight 4v4 at enemy T2 without their carry",
	source = "Iter55 / strategy/tracker_combat.lua (BuildPushSquad Aegis carrier low-HP retreat stay-check guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 15280, level = 21, hpPct = 0.10, hasAegis = true, loc = Vector(877, 4694, 128) },
			{ pid = 1, pos = 2, nw = 12150, level = 20, hpPct = 0.96, loc = Vector(-6517, -1424, 128) },
			{ pid = 2, pos = 3, nw = 16660, level = 21, hpPct = 0.88, loc = Vector(-6433, -1352, 128) },
			{ pid = 3, pos = 4, nw = 12980, level = 20, hpPct = 0.98, loc = Vector(-6667, -930, 128) },
			{ pid = 4, pos = 5, nw = 10400, level = 21, hpPct = 0.87, loc = Vector(-6594, -1016, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 20955, level = 25, hpPct = 0.88, loc = Vector(-111, 4545, 128) },
			{ pid = 6, pos = 2, nw = 13816, level = 19, hpPct = 1.00, loc = Vector(-4822, -886, 128) },
			{ pid = 7, pos = 3, nw = 12930, level = 21, hpPct = 1.00, loc = Vector(-4910, -924, 128) },
			{ pid = 8, pos = 4, nw = 10522, level = 15, alive = false, reviveTime = 22, loc = Vector(-1814, 2206, 128) },
			{ pid = 9, pos = 5, nw = 9195,  level = 14, hpPct = 0.82, loc = Vector(2598, -1432, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
	})
	local radTopT2 = GetTower(TEAM_RADIANT, TOWER_TOP_2)
	local staySq = w.Strategy.BuildPushSquad(LANE_TOP, 2, radTopT2:GetLocation(), true)
	AssertTrue(staySq == nil, "Active outer T2 push stay-check MUST disband when revival-token carrier is 10% HP retreating 8,000u away")

	-- Once carrier heals and regroups within 2,000u, stay-check resumes cleanly!
	w.allies[1]._hp = math.floor(w.allies[1]._maxHp * 0.90)
	w.allies[1]._loc = Vector(-5600, -1100, 128)
	WORLD.time = 44 * 60 + 35
	w.Strategy.UpdateTracker()
	local stayReady = w.Strategy.BuildPushSquad(LANE_TOP, 2, radTopT2:GetLocation(), true)
	AssertTrue(stayReady ~= nil, "Once revival-token carrier heals and regroups near T2, BuildPushSquad stay-check MUST succeed")
end)

Test({
	id = "R53-NO-AEGIS-VS-FOUR-ALIVE-HG-REQUIRES-TOTAL-LEAD",
	name = "Iter55: Without revival token and with 1 enemy T2 still standing, killing 1 support (4 enemies still alive) at only +4.9k total lead MUST NOT greenlight a blind HG T3 climb; clearing the final T2 (+5.0k total lead) OR picking off a 2nd enemy (3 alive) unlocks HG",
	source = "Iter55 / strategy/push_campaign.lua (EvaluateHighGroundPush no-Aegis >=4 alive totalLead gate)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 34 * 60 + 10,
		allies = {
			{ pid = 0, pos = 1, nw = 12308, level = 17, loc = Vector(-208, -6260, 128) },
			{ pid = 1, pos = 2, nw = 10861, level = 17, loc = Vector(-387, -6257, 128) },
			{ pid = 2, pos = 3, nw = 12638, level = 17, loc = Vector(-438, -6235, 128) },
			{ pid = 3, pos = 4, nw = 8217,  level = 16, loc = Vector(-392, -6150, 128) },
			{ pid = 4, pos = 5, nw = 6618,  level = 15, loc = Vector(-509, -6163, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13195, level = 17, loc = Vector(-4377, -4171, 128) },
			{ pid = 6, pos = 2, nw = 8567,  level = 15, loc = Vector(-3062, -2962, 128) },
			{ pid = 7, pos = 3, nw = 7452,  level = 11, loc = Vector(-3212, -6158, 128) },
			{ pid = 8, pos = 4, nw = 9707,  level = 17, alive = false, reviveTime = 18, loc = Vector(-3587, -3183, 128) },
			{ pid = 9, pos = 5, nw = 6815,  level = 12, loc = Vector(-2583, -2259, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
	})
	local hgBlocked = w.Strategy.EvaluateHighGroundPush()
	AssertFalse(hgBlocked.allowed, "No-revival-token +4.9k total lead vs 4 alive defenders with Top T2 still up MUST NOT allow HG climb")

	-- Kill enemy Top T2 so all outer towers are down -> +4.9k + 1.5k outer-clear bonus >= 6.0k unlocks HG!
	WORLD.towers[TEAM_RADIANT][TOWER_TOP_2]._alive = false
	WORLD.towers[TEAM_RADIANT][TOWER_TOP_2]._hp = 0
	WORLD.time = 34 * 60 + 12
	w.Strategy.UpdateTracker()
	local hgAllT2Down = w.Strategy.EvaluateHighGroundPush()
	AssertTrue(hgAllT2Down.allowed, "Once all 3 enemy T2s are cleared at +4.9k lead with 1 enemy dead, HG push MUST be allowed")

	-- Restore Top T2, kill a 2nd enemy (only 3 alive) -> 5v3 unlocks HG!
	WORLD.towers[TEAM_RADIANT][TOWER_TOP_2]._alive = true
	WORLD.towers[TEAM_RADIANT][TOWER_TOP_2]._hp = 2500
	w.enemies[3]._alive = false
	w.enemies[3]._respawnRemaining = 35
	WORLD.time = 34 * 60 + 14
	w.Strategy.UpdateTracker()
	local hg5v3 = w.Strategy.EvaluateHighGroundPush()
	AssertTrue(hg5v3.allowed, "With 2 enemies dead (5v3), HG push MUST be allowed even with 1 enemy T2 alive")
end)

Test({
	id = "R53-T1-PUSH-CAMPAIGN-NEVER-SKIPS-OWN-T2-DEFENSE",
	name = "Iter55: An active outer T1 push campaign (targetTier=1) with +4.5k live lead MUST NOT trigger skip_push_priority to abandon our own full-HP outer T2 under a 3-man siege",
	source = "Iter55 / strategy/tower_defense.lua (EvaluateTowerDefense camp.targetTier >= tier guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 26 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 8500, level = 13, loc = Vector(-4000, 5600, 128), canTP = true },
			{ pid = 1, pos = 2, nw = 8200, level = 14, loc = Vector(4458, -406, 128), canTP = true },
			{ pid = 2, pos = 3, nw = 7400, level = 12, loc = Vector(-3600, 5400, 128), canTP = true },
			{ pid = 3, pos = 4, nw = 5500, level = 11, loc = Vector(-3400, 5200, 128), canTP = true },
			{ pid = 4, pos = 5, nw = 4500, level = 11, loc = Vector(1650, 6045, 128), canTP = true },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10500, level = 14, loc = Vector(5900, 100, 128) },
			{ pid = 6, pos = 2, nw = 6200,  level = 10, loc = Vector(6000, -100, 128) },
			{ pid = 7, pos = 3, nw = 5200,  level = 9,  loc = Vector(5850, -200, 128) },
			{ pid = 8, pos = 4, nw = 5100,  level = 9,  alive = false, reviveTime = 25, loc = Vector(-1600, -4000, 128) },
			{ pid = 9, pos = 5, nw = 4800,  level = 11, loc = Vector(-3300, 500, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_BOT_1] = true } },
	})
	w.State.pushCampaign = { active = true, lane = LANE_TOP, targetTier = 1, isCounterPush = false, startedAt = WORLD.time - 10 }
	local dirBotT2 = GetTower(TEAM_DIRE, TOWER_BOT_2)
	local eval = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_BOT, dirBotT2, 2)
	AssertTrue(eval.decision ~= "skip_push_priority",
		"T1 push campaign MUST NOT skip defending our own T2 tower (got " .. tostring(eval.decision) .. ")")

	-- By contrast, an active HG T3 campaign DOES still hold priority over outer T2 defense
	w.State.pushCampaign.targetTier = 3
	w.State.lastDefendEval = {}
	WORLD.time = WORLD.time + 1.0
	local evalHG = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_BOT, dirBotT2, 2)
	AssertTrue(evalHG.decision == "skip_push_priority",
		"Active HG T3 push campaign MUST keep skip_push_priority over outer T2 defense")
end)
