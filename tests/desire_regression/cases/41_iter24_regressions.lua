-- Suite 41: Iter-24 systemic regressions (no empty-mana / critical-HP suicide defense TP to outer T1/T2 towers)

Test({
	id = "R24-NO-OOM-OR-LOWHP-OUTER-DEFENSE-TP",
	name = "R24: A mana-using mid/core hero at 5% mana (or <42% HP) MUST NOT TP across the map to defend an outer T1/T2 tower, while healthy mana-ready defenders and High-Ground T3 emergency TPs stay allowed",
	source = "R24 / tp_scroll.lua",
}, function()
	local topT1 = Vector(-4700, 6000, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 9 * 60 + 40, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, level = 6, nw = 2400, hpPct = 0.80, loc = Vector(topT1.x + 120, topT1.y + 80, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 7, nw = 2600, hpPct = 0.78, mpPct = 0.05, maxMp = 520, loc = Vector(400, 300, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, level = 6, nw = 2500, hpPct = 0.90, loc = Vector(6000, -4500, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, level = 5, nw = 1600, hpPct = 0.90, loc = Vector(5800, -4600, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, level = 4, nw = 1500, hpPct = 0.85, loc = Vector(topT1.x - 100, topT1.y + 60, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 6, nw = 2800, loc = Vector(5000, -5800, 128) },
			{ pid = 6, pos = 2, level = 7, nw = 3200, loc = Vector(-2000, -2000, 128) },
			{ pid = 7, pos = 3, level = 6, nw = 2900, loc = Vector(topT1.x - 180, topT1.y - 220, 128) },
			{ pid = 8, pos = 4, level = 6, nw = 2400, loc = Vector(topT1.x - 350, topT1.y - 160, 128) },
			{ pid = 9, pos = 5, level = 5, nw = 1800, loc = Vector(4800, -5900, 128) },
		},
	})
	local bot = w.allies[2]
	bot._activeMode = BOT_MODE_DEFEND_TOWER_TOP
	bot._activeModeDesire = 0.85
	bot._mp = 26
	bot._maxMp = 520

	-- Case 1: 5% mana (26/520) mid hero MUST NOT TP to outer T1 top!
	local dOom = w.evalDefendTp(bot)
	AssertEq(dOom, BOT_ACTION_DESIRE_NONE, "Hero at 5% mana (26/520) must NOT TP to defend an outer T1 tower")

	-- Case 2: 35% HP with full mana MUST NOT TP to outer T1 top!
	bot._mp = 480
	bot._hp = math.floor(bot._maxHp * 0.35)
	local dLowHp = w.evalDefendTp(bot)
	AssertEq(dLowHp, BOT_ACTION_DESIRE_NONE, "Hero at 35% HP must NOT TP to defend an outer T1 tower")

	-- Case 3: Healthy 80% HP + 75% mana hero MUST still TP to defend T1 top!
	bot._hp = math.floor(bot._maxHp * 0.80)
	bot._mp = 390
	local dReady = w.evalDefendTp(bot)
	AssertGt(dReady, 0, "Healthy mana-ready hero must still TP to defend threatened T1 tower")

	-- Case 4: High-Ground T3 emergency defense stays allowed even at low mana (outer tower guard exempts defTier >= 3)
	local topT3 = Vector(3550, 5770, 256)
	local wHg = BuildWorld({
		myTeam = TEAM_DIRE, time = 28 * 60, activeBotIdx = 2,
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, level = 15, nw = 12000, hpPct = 0.85, loc = Vector(topT3.x + 200, topT3.y - 100, 256) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 15, nw = 11000, hpPct = 0.78, mpPct = 0.05, maxMp = 700, loc = Vector(-200, -1200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, level = 14, nw = 9500, hpPct = 0.85, loc = Vector(topT3.x + 100, topT3.y - 150, 256) },
			{ pid = 3, pos = 4, lane = LANE_TOP, level = 12, nw = 6500, hpPct = 0.85, loc = Vector(topT3.x + 250, topT3.y - 150, 256) },
			{ pid = 4, pos = 5, lane = LANE_TOP, level = 11, nw = 5500, hpPct = 0.85, loc = Vector(topT3.x + 300, topT3.y - 200, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 15, nw = 13000, loc = Vector(topT3.x - 250, topT3.y, 128) },
			{ pid = 6, pos = 2, level = 15, nw = 12000, loc = Vector(topT3.x - 350, topT3.y - 100, 128) },
			{ pid = 7, pos = 3, level = 14, nw = 10000, loc = Vector(topT3.x - 400, topT3.y + 100, 128) },
			{ pid = 8, pos = 4, level = 12, nw = 7000, loc = Vector(topT3.x - 450, topT3.y - 50, 128) },
			{ pid = 9, pos = 5, level = 11, nw = 6000, loc = Vector(topT3.x - 500, topT3.y + 50, 128) },
		},
	})
	local botHg = wHg.allies[2]
	botHg._activeMode = BOT_MODE_DEFEND_TOWER_TOP
	botHg._activeModeDesire = 0.92
	botHg._mp = 35
	botHg._maxMp = 700
	local dHg = wHg.evalDefendTp(botHg)
	AssertGt(dHg, 0, "High-Ground T3 emergency defense TP must remain allowed even when low mana")
end)
