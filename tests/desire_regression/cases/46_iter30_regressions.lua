-- Suite 46: Iter-30 regressions
-- Covers:
--  1. Losing-Mid laning farm fallback MUST stay anchored within 2600u of own Mid T1 and immediately
--     yield back to Mid lane when an enemy creep wave approaches within 1750u of Mid T1 (no chain-drift into sidelane jungle!).

Test({
	id = "R30-LOSING-MID-NO-JUNGLE-DRIFT-WHEN-WAVE-AT-T1",
	name = "R30: Losing-Mid fallback MUST NOT chain-drift to a sidelane jungle camp >2600u from Mid T1 OR abandon Mid when enemy creeps approach within 1750u of own Mid T1",
	source = "R30 / farm/farm_desire.lua",
}, function()
	local radMidT1 = Vector(-1540, -1408, 128)
	local farBotCamp = Vector(740, -4810, 128)
	local nearMidCamp = Vector(-2450, -2800, 128)

	-- Case 1: Mid hero already drifted near bot jungle; only camp within 2300u of bot is farBotCamp (>3800u from Mid T1!) -> MUST return 0!
	local wDrift = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 50, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, level = 5, nw = 2000, loc = Vector(5800, -5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 6, nw = 2100, hpPct = 0.85, loc = Vector(-900, -4500, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, level = 5, nw = 2400, loc = Vector(-6200, 3500, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, level = 4, nw = 1500, loc = Vector(-6100, 3600, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, level = 4, nw = 1500, loc = Vector(5700, -5300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 2, lane = LANE_MID, level = 7, nw = 3400, loc = Vector(-200, -200, 128) },
		},
	})
	local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
	J.Role['availableCampTable'] = {
		{ idx = 1, cattr = { team = TEAM_RADIANT, type = "medium", location = farBotCamp } },
	}
	J.Role['campCount'] = 1
	J.Role['lastCampRefreshMin'] = 7
	wDrift.Strategy.IsMidLosingLane = function() return true end
	local farmMode1 = wDrift.loadMode("mode_farm_generic.lua")
	local dDrift = farmMode1.GetDesire()
	AssertEq(dDrift, BOT_MODE_DESIRE_NONE,
		string.format("Losing-Mid fallback must NOT chain-drift to bot jungle camp >2600u from Mid T1 (got %.2f)", dDrift or 0))

	-- Case 2: Enemy Mid wave is pushing right onto our Mid T1 (<=1750u) while Mid is beside a close Mid camp -> MUST yield to LANE!
	local wWave = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 50, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, level = 5, nw = 2000, loc = Vector(5800, -5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 6, nw = 2100, hpPct = 0.85, loc = Vector(-2300, -2600, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, level = 5, nw = 2400, loc = Vector(-6200, 3500, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, level = 4, nw = 1500, loc = Vector(-6100, 3600, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, level = 4, nw = 1500, loc = Vector(5700, -5300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 2, lane = LANE_MID, level = 7, nw = 3400, loc = Vector(-800, -750, 128) },
		},
	})
	J.Role['availableCampTable'] = {
		{ idx = 2, cattr = { team = TEAM_RADIANT, type = "medium", location = nearMidCamp } },
	}
	J.Role['campCount'] = 1
	J.Role['lastCampRefreshMin'] = 7
	wWave.Strategy.IsMidLosingLane = function() return true end
	local origLaneFront = _G.GetLaneFrontLocation
	_G.GetLaneFrontLocation = function(team, lane, delta)
		if team == TEAM_DIRE and lane == LANE_MID then
			return Vector(radMidT1.x + 500, radMidT1.y + 450, 128)
		end
		return origLaneFront(team, lane, delta)
	end
	local farmMode2 = wWave.loadMode("mode_farm_generic.lua")
	local dWave = farmMode2.GetDesire()
	_G.GetLaneFrontLocation = origLaneFront
	AssertEq(dWave, BOT_MODE_DESIRE_NONE,
		string.format("Losing-Mid fallback must yield immediately to Mid lane when enemy creep wave approaches Mid T1 (got %.2f)", dWave or 0))
end)

Test({
	id = "R30-FARM-NO-YIELD-TO-ROAMING-ALLIES-WITH-ZERO-ENEMIES",
	name = "R30: Farming Pos 1/2 core MUST NOT drop to FARM=0 (LANE 0.01 idle) when nearby teammates are in BOT_MODE_ROAM with ZERO enemies in fight range",
	source = "R30 / farm/farm_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 33 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, level = 15, nw = 8800, hpPct = 1.0, activeMode = BOT_MODE_LANING, activeModeDesire = 0.01, loc = Vector(2350, -4820, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 15, nw = 8500, hpPct = 1.0, activeMode = BOT_MODE_ROAM, activeModeDesire = 0.95, loc = Vector(2450, -4950, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, level = 15, nw = 10200, hpPct = 0.95, activeMode = BOT_MODE_FARM, activeModeDesire = 0.70, loc = Vector(-3800, 550, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, level = 14, nw = 6300, hpPct = 1.0, activeMode = BOT_MODE_ROAM, activeModeDesire = 0.95, loc = Vector(2410, -4880, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, level = 14, nw = 6800, hpPct = 1.0, activeMode = BOT_MODE_ROAM, activeModeDesire = 0.95, loc = Vector(2470, -4880, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 16, nw = 11500, loc = Vector(4800, -5100, 128), lastSeenAgo = 1.0 },
			{ pid = 6, pos = 2, level = 17, nw = 12000, loc = Vector(200, 5200, 128), lastSeenAgo = 2.0 },
			{ pid = 7, pos = 3, level = 16, nw = 11200, loc = Vector(-4500, 4400, 128), lastSeenAgo = 2.0 },
			{ pid = 8, pos = 4, level = 14, nw = 7400, loc = Vector(900, 4500, 128), lastSeenAgo = 2.0 },
			{ pid = 9, pos = 5, level = 13, nw = 7000, loc = Vector(5000, 6000, 128), lastSeenAgo = 2.0 },
		},
	})
	local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
	J.Role['availableCampTable'] = {
		{ idx = 1, cattr = { team = TEAM_RADIANT, type = "medium", location = Vector(1600, -4400, 128) } },
		{ idx = 2, cattr = { team = TEAM_RADIANT, type = "large", location = Vector(-1500, -3900, 128) } },
	}
	J.Role['campCount'] = 2
	J.Role['lastCampRefreshMin'] = 33
	local farmMode = w.loadMode("mode_farm_generic.lua")
	local des = farmMode.GetDesire()
	AssertTrue(des >= 0.68,
		string.format("Pos 1 carry must keep farming (>=0.68) when nearby ROAM allies have 0 enemies in 1200u, got %.2f", des or 0))
end)

Test({
	id = "R30-FARM-NO-GLOBAL-BLACKOUT-ON-SOLO-ENEMY-NEAR-T3",
	name = "R30: Single lone enemy 2900u from Ancient MUST NOT blackout FARM for an unassigned far Pos 1 core (must still yield when Ancient is directly threatened)",
	source = "R30 / farm/farm_desire.lua",
}, function()
	-- Case 1: 1 lone enemy outside Bot T3 (2900u from Radiant Ancient), Pos 1 unassigned and >5000u away -> keep farming!
	local wSolo = BuildWorld({
		myTeam = TEAM_RADIANT, time = 36 * 60 + 15, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, level = 16, nw = 9800, hpPct = 1.0, activeMode = BOT_MODE_FARM, activeModeDesire = 0.74, loc = Vector(-2500, -1300, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 16, nw = 9200, hpPct = 1.0, loc = Vector(-4200, -5600, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, level = 16, nw = 11600, hpPct = 1.0, loc = Vector(-3400, -5900, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, level = 15, nw = 6800, hpPct = 0.90, loc = Vector(-6200, -1500, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, level = 14, nw = 7100, hpPct = 0.90, loc = Vector(-3800, -6100, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, level = 18, nw = 13400, loc = Vector(-3047, -6248, 128), lastSeenAgo = 0.2 },
			{ pid = 6, pos = 1, level = 18, nw = 14000, loc = Vector(-300, 4400, 128), lastSeenAgo = 1.0 },
			{ pid = 7, pos = 2, level = 18, nw = 13000, loc = Vector(-4400, 4700, 128), lastSeenAgo = 1.0 },
			{ pid = 8, pos = 4, level = 14, nw = 8300, loc = Vector(-500, -7700, 128), lastSeenAgo = 1.0 },
			{ pid = 9, pos = 5, level = 13, nw = 7500, loc = Vector(3900, -380, 128), lastSeenAgo = 1.0 },
		},
	})
	local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
	J.Role['availableCampTable'] = {
		{ idx = 1, cattr = { team = TEAM_RADIANT, type = "medium", location = Vector(-2800, -800, 128) } },
		{ idx = 2, cattr = { team = TEAM_RADIANT, type = "large", location = Vector(-1400, -1500, 128) } },
	}
	J.Role['campCount'] = 2
	J.Role['lastCampRefreshMin'] = 36
	local farmSolo = wSolo.loadMode("mode_farm_generic.lua")
	local dSolo = farmSolo.GetDesire()
	AssertTrue(dSolo >= 0.68,
		string.format("Unassigned far Pos 1 core must keep farming (>=0.68) when 1 lone enemy is 2900u from Ancient, got %.2f", dSolo or 0))

	-- Case 2: Enemy actually right on Ancient (<=1500u) -> MUST immediately yield farm (0.0)!
	local wAnc = BuildWorld({
		myTeam = TEAM_RADIANT, time = 36 * 60 + 15, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, level = 16, nw = 9800, hpPct = 1.0, loc = Vector(-2500, -1300, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, level = 16, nw = 9200, hpPct = 1.0, loc = Vector(-5600, -5200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, level = 18, nw = 13400, loc = Vector(-5200, -4800, 128), lastSeenAgo = 0.2 },
		},
	})
	J.Role['availableCampTable'] = {
		{ idx = 1, cattr = { team = TEAM_RADIANT, type = "medium", location = Vector(-2800, -800, 128) } },
	}
	J.Role['campCount'] = 1
	J.Role['lastCampRefreshMin'] = 36
	local farmAnc = wAnc.loadMode("mode_farm_generic.lua")
	local dAnc = farmAnc.GetDesire()
	AssertEq(dAnc, BOT_MODE_DESIRE_NONE,
		string.format("Far core MUST yield farm (0.0) when an enemy directly threatens Ancient (<=1650u), got %.2f", dAnc or 0))
end)

Test({
	id = "R30-ROSHAN-REJECT-AVG-LV11-ZERO-SUSTAIN-24M",
	name = "R30: 24m Avg-Lv11 zero-sustain 5-man squad (HP 1220-1510, no lifesteal/heal aura) MUST NOT approve Roshan",
	source = "R30 / strategy/roshan.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 24 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 11, nw = 6300, hp = 1080, maxHp = 1220, attackRange = 400, attackDamage = 115, spa = 0.90, armor = 10, loc = Vector(-2400, 1700, 128) },
			{ pid = 1, pos = 2, level = 11, nw = 5400, hp = 1200, maxHp = 1400, attackRange = 150, attackDamage = 105, spa = 0.95, armor = 11, loc = Vector(-2300, 1750, 128) },
			{ pid = 2, pos = 3, level = 12, nw = 7500, hp = 1350, maxHp = 1510, attackRange = 625, attackDamage = 145, spa = 0.85, armor = 12, loc = Vector(-2500, 1800, 128) },
			{ pid = 3, pos = 4, level = 11, nw = 4900, hp = 1300, maxHp = 1460, attackRange = 250, attackDamage = 85,  spa = 1.15, armor = 10, loc = Vector(-2450, 1650, 128) },
			{ pid = 4, pos = 5, level = 12, nw = 5000, hp = 1280, maxHp = 1380, attackRange = 150, attackDamage = 80,  spa = 1.15, armor = 11, loc = Vector(-2380, 1720, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 10, nw = 5800, loc = Vector(4400, -8000, 128) },
			{ pid = 6, pos = 2, level = 12, nw = 7300, alive = false, respawn = 35, loc = Vector(-2100, 4000, 128) },
			{ pid = 7, pos = 3, level = 11, nw = 6800, loc = Vector(6400, 5800, 128) },
			{ pid = 8, pos = 4, level = 8,  nw = 4100, loc = Vector(4200, -4900, 128) },
			{ pid = 9, pos = 5, level = 9,  nw = 4000, loc = Vector(2600, -800, 128) },
		},
	})
	local eval = w.Strategy.EvaluateRoshanSquadCanKill(w.allies, 24 * 60 + 10, false, false)
	AssertTrue(not eval.canKill,
		string.format("24m Avg-Lv11 zero-sustain squad must NOT approve Roshan (killSec=%.1f reason=%s)", eval.killSec or 999, tostring(eval.reason)))
end)
