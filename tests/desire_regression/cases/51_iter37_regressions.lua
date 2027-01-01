-- ============================================================================
-- Suite 51: Iteration-37 Neutral Regressions (R35 Dire Chaos Audit)
-- Zero hero/ability/buff/item names — pure general macro & farm contracts.
-- ============================================================================

Test({
	id = "R37-DISBAND-RETREATS-HEALTHY-ENEMY-SIDE-ALLIES",
	name = "R37: When push disband activates, healthy frontliners still on enemy half MUST retreat together instead of being abandoned 3v5, while already-home healthy allies stay free to farm",
	source = "R35 / retreat_desire.lua & push_campaign.lua unified enemy-side disband retreat",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1835, activeBotIdx = 3,
		allies = {
			{ pid = 5, pos = 1, nw = 9800, level = 14, hpPct = 0.95, loc = Vector(-2900, 4200, 128) },
			{ pid = 6, pos = 2, nw = 10800, level = 15, hpPct = 0.95, loc = Vector(-2600, 4000, 128) },
			{ pid = 7, pos = 3, nw = 9100, level = 14, hpPct = 0.98, loc = Vector(-5600, -1700, 128) },
			{ pid = 8, pos = 4, nw = 7000, level = 12, hpPct = 1.00, loc = Vector(-5500, -1600, 128) },
			{ pid = 9, pos = 5, nw = 7400, level = 12, hpPct = 0.85, loc = Vector(-4900, -800, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 8800, level = 14, hpPct = 1.0, loc = Vector(-6600, -1800, 128) },
			{ pid = 1, pos = 2, nw = 10300, level = 15, hpPct = 1.0, loc = Vector(-6400, -1100, 128) },
			{ pid = 2, pos = 3, nw = 7900, level = 13, hpPct = 1.0, loc = Vector(-2400, -2100, 128) },
			{ pid = 3, pos = 4, nw = 8700, level = 13, hpPct = 1.0, loc = Vector(-5900, -2000, 128) },
			{ pid = 4, pos = 5, nw = 6600, level = 12, hpPct = 1.0, loc = Vector(-6100, -2100, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true } },
	})
	w.State.lowHPDisbandUntil = WORLD.time + 10.0

	local RetDesire = require(GetScriptDirectory() .. "/FunLib/retreat/retreat_desire")
	local function mkRetState()
		return { fRetreatFromRoshanTime = 0, fCurrentRunTime = 0, fShouldRunTime = 0, fRetreatHoldUntil = -90, fRetreatHoldDesire = 0, bHardStay = false }
	end
	local dEnemySide = RetDesire.GetDesire(w.allies[3], mkRetState())
	AssertTrue(dEnemySide >= BOT_MODE_DESIRE_VERYHIGH,
		"Full-HP Pos 3 still deep on enemy half during push disband MUST retreat cleanly (got " .. tostring(dEnemySide) .. ")")

	-- Gank squad must ALSO yield during active disband window so Pos 3/4/5 never re-engage immediately!
	local gkOrder = w.Strategy.GetBotGankOrder(w.allies[3])
	AssertFalse(gkOrder and gkOrder.active,
		"Gank squad MUST stay suppressed during push-disband exit window")

	-- Healthy Pos 2 already back on own half must NOT be forced to retreat to fountain
	w.allies[2]._loc = Vector(3200, 4200, 128)
	local dOwnSide = RetDesire.GetDesire(w.allies[2], mkRetState())
	AssertTrue(dOwnSide < BOT_MODE_DESIRE_HIGH,
		"Healthy ally already back on own half during push disband MUST NOT march to fountain (got " .. tostring(dOwnSide) .. ")")
end)

Test({
	id = "R37-STAY-SQUAD-DISBAND-SETS-EXIT-WINDOW",
	name = "R37: When an active T2 push disbands via staySquad collapse while >=3 enemies are alive and allies are near enemy T2, lowHPDisbandUntil MUST be set so the whole squad disengages together",
	source = "R35 / push_campaign.lua staySquad collapse unified disengage",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1835, activeBotIdx = 3,
		allies = {
			{ pid = 5, pos = 1, nw = 9000, level = 14, hpPct = 0.95, loc = Vector(-6200, 1200, 128) },
			{ pid = 6, pos = 2, nw = 9500, level = 14, hpPct = 0.95, loc = Vector(-5800, 900, 128) },
			{ pid = 7, pos = 3, nw = 8500, level = 13, hpPct = 0.95, loc = Vector(-6200, -100, 128) },
			{ pid = 8, pos = 4, nw = 6500, level = 12, hpPct = 0.95, loc = Vector(-6100, 50, 128) },
			{ pid = 9, pos = 5, nw = 6500, level = 12, hpPct = 0.85, loc = Vector(-6300, -150, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 10500, level = 15, hpPct = 1.0, loc = Vector(-6700, -1500, 128) },
			{ pid = 1, pos = 2, nw = 10500, level = 15, hpPct = 1.0, loc = Vector(-6500, -1200, 128) },
			{ pid = 2, pos = 3, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(-5200, -1900, 128) },
			{ pid = 3, pos = 4, nw = 8000, level = 13, hpPct = 1.0, loc = Vector(-6000, -1400, 128) },
			{ pid = 4, pos = 5, nw = 7000, level = 12, hpPct = 1.0, loc = Vector(-6100, -1600, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true } },
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_TOP, targetTier = 2, startedAt = WORLD.time - 25,
		pushSquad = { [5] = true, [6] = true, [7] = true, [8] = true, [9] = true },
		isCounterPush = false,
	}
	local res = w.Strategy.EvaluatePushCampaign(w.allies[3], LANE_TOP)
	AssertFalse(res.active, "Disadvantaged T2 push vs 5 respawned enemies MUST disband")
	AssertTrue(w.Strategy.ShouldDisbandLowHPPush(w.allies[3]),
		"staySquad T2 push disband with allies on enemy T2 MUST trigger ShouldDisbandLowHPPush exit window")
end)

Test({
	id = "R37-SPLIT-TRAP-FIRES-ON-NON-HV-4TH-RESPAWN",
	name = "R37: <=3 split pushers on enemy T2 with <+4.5k lead MUST disband when a 4th enemy (even support NW) is respawning within warnWindow",
	source = "R35 / push_campaign.lua splitTrap imminentTotal coverage",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1610, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 8700, level = 13, hpPct = 0.42, loc = Vector(4200, 5400, 128) },
			{ pid = 6, pos = 2, nw = 9900, level = 14, hpPct = 0.95, loc = Vector(-2800, -2500, 128) },
			{ pid = 7, pos = 3, nw = 8200, level = 13, hpPct = 0.95, loc = Vector(-2900, -2400, 128) },
			{ pid = 8, pos = 4, nw = 6400, level = 12, hpPct = 0.95, loc = Vector(-2700, -2600, 128) },
			{ pid = 9, pos = 5, nw = 6300, level = 12, hpPct = 0.90, loc = Vector(-100, 100, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 8100, level = 13, alive = false, respawnRemaining = 25, loc = Vector(-7000, -6600, 256) },
			{ pid = 1, pos = 2, nw = 8000, level = 13, hpPct = 0.90, loc = Vector(-3500, -3100, 128) },
			{ pid = 2, pos = 3, nw = 7000, level = 12, hpPct = 0.95, loc = Vector(-3200, -2900, 128) },
			{ pid = 3, pos = 4, nw = 7500, level = 12, hpPct = 0.90, loc = Vector(-3300, -3000, 128) },
			{ pid = 4, pos = 5, nw = 5700, level = 11, alive = false, respawnRemaining = 4.0, loc = Vector(-7000, -6600, 256) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true } },
	})
	w.State.wasAlive[4] = false
	w.State.deathTime[4] = WORLD.time - 36
	w.State.fullRespawn[4] = 40
	w.State.lastTrackerUpdate = -999
	w.State.pushCampaign = {
		active = true, lane = LANE_MID, targetTier = 2, startedAt = WORLD.time - 20,
		pushSquad = { [6] = true, [7] = true, [8] = true, [9] = true },
		isCounterPush = false,
	}
	local res = w.Strategy.EvaluatePushCampaign(w.allies[2], LANE_MID)
	AssertFalse(res.active, "3-man split T2 push MUST disband before 4th enemy finishes 4s respawn into 3v4 trap")
end)

Test({
	id = "R37-NO-SKIRMISH-DIVE-BEHIND-ALIVE-ENEMY-T2",
	name = "R37: Outside a push campaign, an outnumbered 3-man skirmish/invade squad MUST NOT dive behind a standing enemy T2 toward enemy base when >=4 enemies are alive",
	source = "R35 / invade_routes.lua general alive-T2 behind-dive guard",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1330, activeBotIdx = 3,
		allies = {
			{ pid = 5, pos = 1, nw = 7500, level = 12, hpPct = 0.90, loc = Vector(2200, 7200, 128) },
			{ pid = 6, pos = 2, nw = 8000, level = 13, hpPct = 0.95, loc = Vector(6000, -800, 128) },
			{ pid = 7, pos = 3, nw = 6500, level = 11, hpPct = 0.95, loc = Vector(-5500, 200, 128) },
			{ pid = 8, pos = 4, nw = 5000, level = 10, hpPct = 0.90, loc = Vector(-5400, 300, 128) },
			{ pid = 9, pos = 5, nw = 5200, level = 10, hpPct = 0.85, loc = Vector(-5300, 400, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 7000, level = 12, hpPct = 0.45, loc = Vector(-6200, -1400, 128) },
			{ pid = 1, pos = 2, nw = 7000, level = 12, hpPct = 1.00, loc = Vector(-5600, -1600, 128) },
			{ pid = 2, pos = 3, nw = 6000, level = 11, hpPct = 0.85, loc = Vector(-6000, -1300, 128) },
			{ pid = 3, pos = 4, nw = 6200, level = 11, hpPct = 0.80, loc = Vector(-5500, -1500, 128) },
			{ pid = 4, pos = 5, nw = 5000, level = 10, alive = false, respawn = 20, loc = Vector(-7000, -6600, 256) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true } },
	})
	w.Strategy.UpdateTracker()
	-- Radiant Top T2 is at (-6501, -872); (-6200, -1400) is strictly BEHIND it toward Radiant Ancient!
	AssertTrue(w.Strategy.IsBehindAlivePushT2(Vector(-6200, -1400, 128), 0.45, 3),
		"Outnumbered 3-man squad MUST be blocked from diving behind alive Radiant Top T2 vs 4 alive enemies")
	-- Fighting IN FRONT of Radiant Top T2 (-6100, 400) stays allowed!
	AssertFalse(w.Strategy.IsBehindAlivePushT2(Vector(-6100, 400, 128), 0.45, 3),
		"Fighting IN FRONT of alive Radiant Top T2 MUST remain allowed")
	-- Full 5-man squad outnumbering 4 alive enemies stays allowed!
	AssertFalse(w.Strategy.IsBehindAlivePushT2(Vector(-6200, -1400, 128), 0.45, 5),
		"Outnumbering 5-man squad vs 4 alive enemies MUST NOT be blocked by outnumbered-skirmish guard")
end)

Test({
	id = "R37-ANCIENT-CAMP-HARD-GATE-NO-SUSTAIN-SUICIDE",
	name = "R37: Zero-sustain low-HP or non-ancient-ready core MUST hard-skip Ancient camps (never bleed to 32% HP and walk to Fountain), while healthy sustain/high-DPS core still claims them",
	source = "R35 / control_zone.lua & behind_safe_farm.lua Ancient camp hard readiness/HP gate",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1560, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 8200, level = 13, hpPct = 0.65, maxHp = 1480, loc = Vector(450, 7400, 128) },
			{ pid = 6, pos = 2, nw = 8800, level = 14, hpPct = 0.95, maxHp = 1400, loc = Vector(5000, -400, 128) },
			{ pid = 7, pos = 3, nw = 7400, level = 12, hpPct = 0.95, loc = Vector(-2000, 4000, 128) },
			{ pid = 8, pos = 4, nw = 5900, level = 12, hpPct = 0.95, loc = Vector(-1800, 4200, 128) },
			{ pid = 9, pos = 5, nw = 6000, level = 12, hpPct = 0.95, loc = Vector(-1600, 4100, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 7400, level = 13, loc = Vector(-4500, -4200, 128) },
			{ pid = 1, pos = 2, nw = 7300, level = 13, loc = Vector(-4200, -4100, 128) },
			{ pid = 2, pos = 3, nw = 6600, level = 11, loc = Vector(-4000, -4000, 128) },
			{ pid = 3, pos = 4, nw = 6900, level = 12, loc = Vector(-4100, -4300, 128) },
			{ pid = 4, pos = 5, nw = 5500, level = 10, loc = Vector(-4300, -4400, 128) },
		},
	})
	local ancientOnly = {
		{ cattr = { location = Vector(450, 7570, 128), type = "ancient", team = TEAM_DIRE } },
	}
	-- Case 1: Zero-sustain non-ancient-ready core (110 atk, 65% HP) MUST skip Ancient camp completely!
	w.allies[1].GetAttackDamage = function() return 110 end
	w.allies[1].GetHealthRegen = function() return 4.0 end
	AssertTrue(w.Strategy.PickControlZoneNeutralCamp(w.allies[1], ancientOnly) == nil,
		"Zero-sustain low-atk core MUST hard-skip Ancient camp even if it is the only camp in list")

	-- Case 2: High-DPS core WITHOUT sustain at only 65% HP MUST ALSO skip Ancient camp (avoids 32% HP fountain loop!)
	w.allies[1].GetAttackDamage = function() return 175 end
	AssertTrue(w.Strategy.PickControlZoneNeutralCamp(w.allies[1], ancientOnly) == nil,
		"Zero-sustain core at 65% HP MUST wait until >=78% HP before tanking Ancient camp")

	-- Case 3: High-DPS core WITH high sustain (>=14 regen) at 68% HP CAN cleanly farm Ancient camp!
	w.allies[1].GetHealthRegen = function() return 18.0 end
	local pickSust = w.Strategy.PickControlZoneNeutralCamp(w.allies[1], ancientOnly)
	AssertTrue(pickSust ~= nil and pickSust.cattr.type == "ancient",
		"High-DPS sustain core at 68% HP MUST be allowed to claim own-side Ancient camp")
end)

Test({
	id = "R37-FINISH-UNPROTECTED-LOW-HP-T2-NO-4200U-WALKBACK",
	name = "R37: When >=4 healthy allies stand next to an unprotected (backdoor off) 700-HP enemy T2 right after their creep wave dies, they MUST finish the tower instead of marching 4,200u backwards to escort the next wave",
	source = "R35 / push/think.ts canFinishLowUnprotectedObj",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2030, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 9000, level = 15, hpPct = 0.95, loc = Vector(200, -6150, 128) },
			{ pid = 6, pos = 2, nw = 10500, level = 16, hpPct = 0.95, loc = Vector(350, -6080, 128) },
			{ pid = 7, pos = 3, nw = 9500, level = 15, hpPct = 0.85, loc = Vector(-200, -6170, 128) },
			{ pid = 8, pos = 4, nw = 7200, level = 14, hpPct = 0.95, loc = Vector(240, -6100, 128) },
			{ pid = 9, pos = 5, nw = 6800, level = 14, hpPct = 0.95, loc = Vector(300, -6180, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 10000, level = 15, hpPct = 1.0, loc = Vector(-7100, -6100, 256) },
			{ pid = 1, pos = 2, nw = 8500, level = 15, hpPct = 0.90, loc = Vector(-1550, -6300, 128) },
			{ pid = 2, pos = 3, nw = 8000, level = 14, alive = false, respawnRemaining = 25, loc = Vector(-7000, -6600, 256) },
			{ pid = 3, pos = 4, nw = 7500, level = 14, hpPct = 1.0, loc = Vector(-6600, -6400, 256) },
			{ pid = 4, pos = 5, nw = 6000, level = 12, hpPct = 0.95, loc = Vector(-4900, -1000, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_BOT_1] = true } },
	})
	WORLD.laneFrontLoc[TEAM_DIRE][LANE_BOT] = Vector(3900, -6050, 128)
	WORLD.laneFrontLoc[TEAM_RADIANT][LANE_BOT] = Vector(-360, -6256, 128)
	local botT2 = GetTower(TEAM_RADIANT, TOWER_BOT_2)
	botT2._hp = 700
	botT2._maxHp = 2500
	botT2.HasModifier = function() return false end
	w.State.pushCampaign = {
		active = true, lane = LANE_BOT, targetTier = 2, startedAt = WORLD.time - 35,
		pushSquad = { [5] = true, [6] = true, [7] = true, [8] = true, [9] = true },
		isCounterPush = false,
	}
	local PushThink = require(GetScriptDirectory() .. "/FunLib/push/think")
	local attackedUnit, movedLoc = nil, nil
	w.allies[1].Action_AttackUnit = function(_, u) attackedUnit = u end
	w.allies[1].Action_MoveToLocation = function(_, loc) movedLoc = loc end
	PushThink.PushThink(w.allies[1], LANE_BOT)
	AssertTrue(attackedUnit == botT2,
		"5 healthy allies standing at unprotected 700-HP Bot T2 MUST attack and finish the tower (attacked=" .. tostring(attackedUnit) .. ", moved=" .. tostring(movedLoc) .. ")")
end)

Test({
	id = "R37-BATTERED-T2-FINISH-OVER-FULL-HP-LANE",
	name = "R37: When choosing an outer T2 push target after a recent disband, a critically battered 24%-HP T2 MUST NOT be abandoned for a full-HP far-lane T2",
	source = "R35 / push_campaign.lua battered-T2 failPen softening",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1900, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 10000, level = 15, hpPct = 0.95, loc = Vector(-500, 1500, 128) },
			{ pid = 6, pos = 2, nw = 11000, level = 16, hpPct = 0.95, loc = Vector(-400, 1400, 128) },
			{ pid = 7, pos = 3, nw = 9500, level = 15, hpPct = 0.95, loc = Vector(-300, 1600, 128) },
			{ pid = 8, pos = 4, nw = 7500, level = 14, hpPct = 0.95, loc = Vector(-600, 1300, 128) },
			{ pid = 9, pos = 5, nw = 7200, level = 14, hpPct = 0.95, loc = Vector(-550, 1450, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 9500, level = 15, alive = false, respawnRemaining = 35, loc = Vector(-7000, -6600, 256) },
			{ pid = 1, pos = 2, nw = 8500, level = 14, alive = false, respawnRemaining = 30, loc = Vector(-7000, -6600, 256) },
			{ pid = 2, pos = 3, nw = 7500, level = 13, hpPct = 0.90, loc = Vector(-4500, -4500, 128) },
			{ pid = 3, pos = 4, nw = 7000, level = 13, hpPct = 0.90, loc = Vector(-4400, -4600, 128) },
			{ pid = 4, pos = 5, nw = 6000, level = 12, hpPct = 0.90, loc = Vector(-4600, -4400, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true } },
	})
	GetTower(TEAM_RADIANT, TOWER_TOP_2)._hp = 600
	GetTower(TEAM_RADIANT, TOWER_TOP_2)._maxHp = 2500
	GetTower(TEAM_RADIANT, TOWER_MID_2)._hp = 2400
	GetTower(TEAM_RADIANT, TOWER_MID_2)._maxHp = 2500
	GetTower(TEAM_RADIANT, TOWER_BOT_2)._hp = 2450
	GetTower(TEAM_RADIANT, TOWER_BOT_2)._maxHp = 2500
	w.State.failedPushLaneUntil = { [LANE_TOP] = WORLD.time + 60 }
	local res = w.Strategy.EvaluatePushCampaign(w.allies[1], LANE_MID)
	AssertTrue(res ~= nil and res.active and res.lane == LANE_TOP,
		"Regrouped squad MUST finish battered 600-HP Top T2 instead of switching to full-HP Mid/Bot T2 (got lane=" .. tostring(res and res.lane) .. ")")
end)

Test({
	id = "R37-NO-SPACE-PUSH-IN-LANING-PHASE",
	name = "R37: During laning phase (<10m normal), gank_squad space_push MUST NOT fire and hijack Pos 5 off safelane pulling/stacking",
	source = "R35 / gank_squad.lua post-laning space_push time gate",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 510, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 6, hpPct = 0.85, loc = Vector(-6200, 3500, 128) },
			{ pid = 6, pos = 2, nw = 2700, level = 7, hpPct = 0.90, loc = Vector(100, 100, 128) },
			{ pid = 7, pos = 3, nw = 2300, level = 5, hpPct = 0.95, loc = Vector(6400, -3200, 128) },
			{ pid = 8, pos = 4, nw = 1700, level = 5, hpPct = 0.95, loc = Vector(6500, -3100, 128) },
			{ pid = 9, pos = 5, nw = 1500, level = 5, hpPct = 0.85, loc = Vector(-5500, 4700, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 2200, level = 5, hpPct = 0.90, loc = Vector(-6100, 3300, 128) },
			{ pid = 1, pos = 2, nw = 2900, level = 7, hpPct = 0.95, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, nw = 2500, level = 6, hpPct = 0.95, loc = Vector(-6000, 3100, 128) },
			{ pid = 3, pos = 4, nw = 2400, level = 5, hpPct = 0.90, loc = Vector(-6300, 3200, 128) },
			{ pid = 4, pos = 5, nw = 1800, level = 5, hpPct = 0.90, loc = Vector(-400, -500, 128) },
		},
	})
	WORLD.laneFrontLoc[TEAM_DIRE][LANE_BOT] = Vector(6400, -3500, 128)
	local ord = w.Strategy.GetBotGankOrder(w.allies[5])
	AssertFalse(ord ~= nil and ord.active and ord.kind == "space_push",
		"space_push MUST NOT fire at 8:30 during laning phase and pull Pos 5 off safelane")
end)

Test({
	id = "R37-PULL-FARM-NO-LOW-HP-SOLO-NEUTRAL-TANK",
	name = "R37: During Pos 5 pull_farm, once all allied creeps die leaving >260 HP of neutrals, a <52% HP support MUST exit pull_farm cleanly instead of face-tanking neutrals down to 14% HP",
	source = "R35 / aba_stack_pull.lua pull_farm noTankDanger guard",
}, function()
	local smallLoc = Vector(-4398, 4831, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 20.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1800, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5000, 5500, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(100, 100, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1300, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5100, 128) },
			{ pid = 9, pos = 5, nw = 1200, level = 4, hpPct = 0.88, atkDmg = 52, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 120, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6100, 4100, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 4050, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.45 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 320, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 350, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 25, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y + 20, 128), hp = 400, maxHp = 400 },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 80, smallLoc.y, 128), hp = 220, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	AssertGe(SP.GetDesire(w.allies[5]), 0.80, "Arm double-stacked Small Camp pull")
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- issues aggro attack
	WORLD.time = 5 * 60 + 21.2
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	-- All allied lane creeps die leaving 670 HP of neutrals while Pos 5 dropped to 44% HP -> MUST exit pull_farm cleanly!
	WORLD.laneCreeps = {}
	WORLD.neutralCreeps = { WORLD.neutralCreeps[1], WORLD.neutralCreeps[2] }
	w.allies[5]._hp = math.floor((w.allies[5]._maxHp or 750) * 0.44)
	WORLD.time = 5 * 60 + 34.0
	local dAfter = SP.GetDesire(w.allies[5])
	AssertTrue(dAfter == 0,
		"At 44% HP with 0 allied creeps and 670 HP of neutrals left, Pos 5 MUST exit pull_farm instead of face-tanking to 14% HP (got " .. tostring(dAfter) .. ")")
end)
