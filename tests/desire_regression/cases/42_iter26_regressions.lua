-- Suite 42: Iter-26 systemic regressions (no blind L25+ map-wide buyback, HG stagger-wait for core respawning <=18s, and enemy-HG buyback attrition disband)

Test({
	id = "R26-NO-BLIND-L25-MAPWIDE-BUYBACK",
	name = "R26: A dead L25+ core MUST NOT burn buyback on a distant teamfight inside enemy base with 0 enemies near own Ancient, while an actual base-defense fight near own Ancient DOES trigger buyback",
	source = "R26 / chat_buyback_glyph.lua",
}, function()
	-- Case 1: Dead L26 core (90s respawn), teamfight is 9000u away inside Dire base (0 enemies near Radiant Ancient) -> MUST NOT buyback!
	local wFar = BuildWorld({
		myTeam = TEAM_RADIANT, time = 60 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 26, nw = 24000, alive = false, respawnRemaining = 90, loc = Vector(4500, 3200, 256) },
			{ pid = 1, pos = 2, level = 27, nw = 25000, alive = false, respawnRemaining = 85, loc = Vector(4600, 3150, 256) },
			{ pid = 2, pos = 3, level = 25, nw = 22000, alive = false, respawnRemaining = 90, loc = Vector(4000, 3100, 256) },
			{ pid = 3, pos = 4, level = 23, nw = 11000, alive = true,  hpPct = 0.35, loc = Vector(4750, 3250, 256) },
			{ pid = 4, pos = 5, level = 24, nw = 10000, alive = true,  hpPct = 0.35, loc = Vector(4800, 3300, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 23, nw = 16000, loc = Vector(4800, 3300, 256) },
			{ pid = 6, pos = 2, level = 28, nw = 27000, loc = Vector(4900, 3350, 256) },
			{ pid = 7, pos = 3, level = 22, nw = 16000, loc = Vector(4700, 3200, 256) },
			{ pid = 8, pos = 4, level = 25, nw = 15000, loc = Vector(4650, 3100, 256) },
			{ pid = 9, pos = 5, level = 26, nw = 20000, loc = Vector(5000, 3400, 256) },
		},
	})
	wFar.allies[4]._recentHeroDmg = 0.5
	wFar.allies[5]._recentHeroDmg = 0.5
	wFar.enemies[1]._attackTarget = wFar.allies[4]
	local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
	AssertTrue(J.GetTeamFightLocation(wFar.allies[1]) ~= nil, "Setup check: distant Dire-base skirmish must produce non-nil teamfight location")
	local bbFar = wFar.evalBuyback(wFar.allies[1])
	AssertFalse(bbFar, "Dead L26 core must NOT burn buyback for a distant fight inside enemy base with 0 enemies near own Ancient")

	-- Case 2: Enemies actually fighting at our own High Ground (<=3400u of Radiant Ancient) with 2+ healthy allies -> MUST buyback!
	local wBase = BuildWorld({
		myTeam = TEAM_RADIANT, time = 60 * 60 + 30, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 26, nw = 24000, alive = false, respawnRemaining = 90, loc = Vector(-5800, -5300, 256) },
			{ pid = 1, pos = 2, level = 27, nw = 25000, alive = true,  hpPct = 0.85, loc = Vector(-4900, -4400, 256) },
			{ pid = 2, pos = 3, level = 25, nw = 22000, alive = true,  hpPct = 0.85, loc = Vector(-4950, -4450, 256) },
			{ pid = 3, pos = 4, level = 23, nw = 11000, alive = false, respawnRemaining = 45, loc = Vector(-500, -1500, 128) },
			{ pid = 4, pos = 5, level = 24, nw = 10000, alive = true,  hpPct = 0.90, loc = Vector(-5100, -4600, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 23, nw = 16000, loc = Vector(-4700, -4200, 256) },
			{ pid = 6, pos = 2, level = 28, nw = 27000, loc = Vector(-4600, -4100, 256) },
			{ pid = 7, pos = 3, level = 22, nw = 16000, loc = Vector(-4800, -4300, 256) },
			{ pid = 8, pos = 4, level = 25, nw = 15000, loc = Vector(-4750, -4250, 256) },
			{ pid = 9, pos = 5, level = 26, nw = 20000, loc = Vector(-4650, -4150, 256) },
		},
	})
	wBase.allies[2]._recentHeroDmg = 0.5
	wBase.allies[3]._recentHeroDmg = 0.5
	wBase.enemies[1]._attackTarget = wBase.allies[2]
	local bbBase = wBase.evalBuyback(wBase.allies[1])
	AssertTrue(bbBase, "Dead L26 core MUST buy back when 5 enemies are actively fighting inside our High Ground with teammates alive")
end)

Test({
	id = "R26-HG-STAGGER-WAIT-FOR-IMMINENT-CORE-RESPAWN",
	name = "R26: 3 defenders on own T3 facing 5 enemies MUST stagger-hold (keep defend control & clear target) instead of fighting 3v5 when a dead allied carry respawns in 9 seconds",
	source = "R26 / defend/desire.ts & defend/think.ts",
}, function()
	local midT3 = Vector(-4660, -4130, 256)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 61 * 60, activeBotIdx = 3,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true } },
		allies = {
			{ pid = 0, pos = 1, level = 26, nw = 22500, alive = true,  hpPct = 0.95, loc = Vector(-5200, -4600, 256) },
			{ pid = 1, pos = 2, level = 27, nw = 25000, alive = false, respawnRemaining = 9,  loc = Vector(4600, 3150, 256) },
			{ pid = 2, pos = 3, level = 25, nw = 20500, alive = true,  hpPct = 0.95, loc = Vector(-5000, -4450, 256) },
			{ pid = 3, pos = 4, level = 23, nw = 11400, alive = false, respawnRemaining = 36, loc = Vector(-580, -1750, 128) },
			{ pid = 4, pos = 5, level = 24, nw = 10100, alive = true,  hpPct = 0.95, loc = Vector(-5350, -4750, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 23, nw = 16000, loc = Vector(midT3.x + 250, midT3.y + 220, 256) },
			{ pid = 6, pos = 2, level = 28, nw = 28000, loc = Vector(midT3.x + 300, midT3.y + 260, 256) },
			{ pid = 7, pos = 3, level = 22, nw = 17000, loc = Vector(midT3.x + 180, midT3.y + 180, 256) },
			{ pid = 8, pos = 4, level = 26, nw = 15400, loc = Vector(midT3.x + 220, midT3.y + 150, 256) },
			{ pid = 9, pos = 5, level = 27, nw = 21300, loc = Vector(midT3.x + 320, midT3.y + 200, 256) },
		},
	})
	-- Simulate one ally taking poke damage on the ramp (must NOT cancel stagger-hold 9s before Pos 2 respawns!)
	w.allies[1]._recentHeroDmg = 1.0
	local bot = w.allies[3]
	bot._target = w.enemies[3]
	local DefDesire = require(GetScriptDirectory() .. '/FunLib/defend/desire')
	local DefThink = require(GetScriptDirectory() .. '/FunLib/defend/think')
	local d = DefDesire.GetDefendDesire(bot, LANE_MID)
	AssertGe(d, 0.92, string.format("3v5 on Mid T3 with Pos 2 respawning in 9s must keep high Defend control (got %.2f)", d or 0))
	DefThink.DefendThink(bot, LANE_MID)
	AssertTrue(bot._hgHoldUntil ~= nil and bot._hgHoldUntil > WORLD.time,
		"3v5 defender on Mid T3 must set _hgHoldUntil and stall 9s for respawning carry instead of charging in")
	AssertTrue(bot:GetTarget() == nil,
		"3v5 defender stalling 9s for respawning carry must clear offensive combat target")
end)

Test({
	id = "R26-HG-PUSH-DISBAND-AFTER-BUYBACK-ATTRITION",
	name = "R26: 3 half-HP attackers left on enemy High Ground facing 4 alive defenders after a core dies MUST disband push campaign instead of feeding a 3-man wipe",
	source = "R26 / strategy/push_campaign.lua",
}, function()
	local dirBotT3 = Vector(6250, 2750, 256)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 59 * 60 + 40, activeBotIdx = 1,
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BOT_1] = true, [TOWER_BOT_2] = true,
			},
		},
		allies = {
			{ pid = 0, pos = 1, level = 26, nw = 25000, alive = true,  hpPct = 0.48, loc = Vector(dirBotT3.x - 400, dirBotT3.y + 200, 256) },
			{ pid = 1, pos = 2, level = 27, nw = 25000, alive = false, respawnRemaining = 98, loc = Vector(dirBotT3.x - 700, dirBotT3.y + 150, 256) },
			{ pid = 2, pos = 3, level = 25, nw = 22800, alive = true,  hpPct = 0.55, loc = Vector(dirBotT3.x - 500, dirBotT3.y + 100, 256) },
			{ pid = 3, pos = 4, level = 23, nw = 11400, alive = true,  hpPct = 0.56, loc = Vector(5100, 300, 128) },
			{ pid = 4, pos = 5, level = 24, nw = 10100, alive = true,  hpPct = 0.47, loc = Vector(dirBotT3.x - 800, dirBotT3.y + 250, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 23, nw = 14800, alive = false, respawnRemaining = 10, loc = Vector(0, -3500, 128) },
			{ pid = 6, pos = 2, level = 27, nw = 26900, alive = true,  hpPct = 0.98, loc = Vector(dirBotT3.x - 200, dirBotT3.y + 350, 256) },
			{ pid = 7, pos = 3, level = 21, nw = 16000, alive = true,  hpPct = 0.80, loc = Vector(dirBotT3.x - 300, dirBotT3.y + 200, 256) },
			{ pid = 8, pos = 4, level = 25, nw = 14100, alive = true,  hpPct = 0.96, loc = Vector(dirBotT3.x - 450, dirBotT3.y + 250, 256) },
			{ pid = 9, pos = 5, level = 26, nw = 20400, alive = true,  hpPct = 0.92, loc = Vector(dirBotT3.x - 150, dirBotT3.y + 300, 256) },
		},
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_BOT, targetTier = 3, startedAt = WORLD.time - 25,
		phase = "push", isCounterPush = false,
		pushSquad = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true },
	}
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1])
	AssertFalse(camp and camp.active, "3 half-HP attackers outnumbered 3v4 on enemy HG after losing carry must disband push campaign")
	AssertTrue(w.Strategy.ShouldDisbandLowHPPush(w.allies[1]), "ShouldDisbandLowHPPush must activate on enemy-HG buyback attrition disband")
end)
