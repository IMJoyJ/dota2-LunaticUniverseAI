-- ============================================================================
-- Suite 35: Iteration-18 Neutral Regressions
-- Zero hero/ability/buff/item names — pure role/geometry/state-machine contracts.
-- ============================================================================

Test({
	id = "R18-OWN-JUNGLE-BOUNTY-SUPPORT-PRIORITY",
	name = "R18: Pos 5 support within 3200u of own-jungle 8:00 bounty gets >=0.85 desire (beats routine laning/ward)",
	source = "R18 / rune_desire.lua own-jungle bounty priority for supports",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 490, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 3200, level = 6, hpPct = 0.90, loc = Vector(-5500, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 3500, level = 7, hpPct = 0.90, loc = Vector(300, 300, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2800, level = 6, hpPct = 0.90, loc = Vector(5400, -4500, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1800, level = 4, hpPct = 0.90, loc = Vector(5200, -4300, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1700, level = 4, hpPct = 0.92, loc = Vector(-3100, 2200, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 3200, level = 6, hpPct = 0.90, loc = Vector(5600, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 3400, level = 7, hpPct = 0.90, loc = Vector(-400, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2900, level = 6, hpPct = 0.90, loc = Vector(-6000, 4600, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1900, level = 4, hpPct = 0.90, loc = Vector(-6100, 4500, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1800, level = 4, hpPct = 0.90, loc = Vector(5700, -5000, 128) },
		},
		runeStatus = {
			[RUNE_BOUNTY_1] = RUNE_STATUS_UNKNOWN,
			[RUNE_BOUNTY_2] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_1] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_2] = RUNE_STATUS_MISSING,
		},
	})
	local dRune = w.loadMode("mode_rune_generic.lua").GetDesire()
	AssertGe(dRune, 0.85,
		"Pos 5 within 1200u of own 8:00 jungle bounty MUST get >=0.85 rune desire to beat routine laning/ward (got " .. tostring(dRune) .. ")")
end)

Test({
	id = "R18-OPENING-RIVER-BOUNTY-NATIVE-HANDOFF-AND-RESTORE",
	name = "R18: At 0:00 within 360u of available opening river rune, yields to native pickup and immediately restores once collected",
	source = "R18 / rune_desire.lua & mode_item_generic.lua dynamic native fallback",
}, function()
	local rLoc = Vector(-1640, 1112, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 0.5, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 600, level = 1, hpPct = 1.0, loc = Vector(3500, -1750, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 600, level = 1, hpPct = 1.0, loc = Vector(rLoc.x + 60, rLoc.y - 40, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 600, level = 1, hpPct = 1.0, loc = Vector(rLoc.x + 260, rLoc.y - 120, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 600, level = 1, hpPct = 1.0, loc = Vector(rLoc.x + 310, rLoc.y - 140, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 600, level = 1, hpPct = 1.0, loc = Vector(3550, -1720, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-4000, 1600, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 600, level = 1, hpPct = 1.0, loc = Vector(1100, -1100, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 600, level = 1, hpPct = 1.0, loc = Vector(1200, -1150, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 600, level = 1, hpPct = 1.0, loc = Vector(1250, -1180, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-4050, 1620, 128) },
		},
		runeStatus = {
			[RUNE_POWERUP_1] = RUNE_STATUS_AVAILABLE,
			[RUNE_POWERUP_2] = RUNE_STATUS_AVAILABLE,
			[RUNE_BOUNTY_1] = RUNE_STATUS_AVAILABLE,
			[RUNE_BOUNTY_2] = RUNE_STATUS_AVAILABLE,
		},
	})
	local nativeOn = false
	w.bot._setNativeItemMode = function(flag) nativeOn = (flag == true) end
	local runeMode = w.loadMode("mode_rune_generic.lua")

	local d1 = runeMode.GetDesire()
	AssertLe(d1, 0.01, "Must yield rune mode desire during opening river native handoff (got " .. tostring(d1) .. ")")
	AssertTrue(nativeOn, "Must enable native pickup toggle while opening river rune is available at <=360u")

	-- Simulate rune collected immediately on next tick
	WORLD.runeStatus[RUNE_POWERUP_1] = RUNE_STATUS_MISSING
	WORLD.time = 1.0
	runeMode.GetDesire()
	AssertTrue(not nativeOn, "Must immediately restore Lua handler once opening river rune is collected")
end)

Test({
	id = "R18-WALL-HAZARD-SAME-SIDE-SIDESTEP-NO-CROSSING",
	name = "R18: Hero inside a replica-wall band MUST sidestep off to the SAME side without crossing the wall axis",
	source = "R18 / hazard_avoidance.lua same-side wall exit invariant",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1500, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 14000, level = 16, hpPct = 0.85, loc = Vector(0, 60, 128) },
			{ pid = 1, pos = 2, nw = 13000, level = 16, hpPct = 0.85, loc = Vector(-1500, -1500, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 15, hpPct = 0.85, loc = Vector(-1600, -1500, 128) },
			{ pid = 3, pos = 4, nw = 8000,  level = 13, hpPct = 0.85, loc = Vector(-1700, -1500, 128) },
			{ pid = 4, pos = 5, nw = 7500,  level = 12, hpPct = 0.85, loc = Vector(-1800, -1500, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13000, level = 16, hpPct = 0.90, loc = Vector(200, -500, 128) },
			{ pid = 6, pos = 2, nw = 12000, level = 16, hpPct = 0.90, loc = Vector(2500, 2500, 128) },
			{ pid = 7, pos = 3, nw = 11000, level = 15, hpPct = 0.90, loc = Vector(2600, 2600, 128) },
			{ pid = 8, pos = 4, nw = 8000,  level = 13, hpPct = 0.90, loc = Vector(2700, 2700, 128) },
			{ pid = 9, pos = 5, nw = 7500,  level = 12, hpPct = 0.90, loc = Vector(2800, 2800, 128) },
		},
	})
	w.Strategy.ResetHazardsForTest()
	-- Horizontal wall along y = 0 (x from -700 to +700); Radiant fountain is in (-x, -y) so crossing would look closer to fountain!
	w.Strategy.RegisterLineHazard("wall_test", Vector(-700, 0, 128), 1, 0, 1400, 220, 30.0, nil, true, false, true)
	local sideLoc = w.Strategy.GetLineHazardSidestepLocation(w.bot)
	AssertTrue(sideLoc ~= nil, "Hero standing 60u from active wall MUST receive a perpendicular sidestep target")
	AssertGe(sideLoc.y, 260,
		"Hero on +y side of wall MUST exit to +y side without crossing y=0 toward fountain (got y=" .. tostring(sideLoc.y) .. ")")
end)

Test({
	id = "R18-WALL-HAZARD-CHASE-BYPASS-AND-EXECUTE",
	name = "R18: Chasing a healthy enemy across a wall routes around endpoint on same side, while <18% HP close kill is allowed",
	source = "R18 / hazard_avoidance.lua GetWallBypassLocation",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1500, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 14000, level = 16, hpPct = 0.90, loc = Vector(450, 320, 128) },
			{ pid = 1, pos = 2, nw = 13000, level = 16, hpPct = 0.90, loc = Vector(-1500, -1500, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 15, hpPct = 0.90, loc = Vector(-1600, -1500, 128) },
			{ pid = 3, pos = 4, nw = 8000,  level = 13, hpPct = 0.90, loc = Vector(-1700, -1500, 128) },
			{ pid = 4, pos = 5, nw = 7500,  level = 12, hpPct = 0.90, loc = Vector(-1800, -1500, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13000, level = 16, hpPct = 0.85, loc = Vector(450, -320, 128) },
			{ pid = 6, pos = 2, nw = 12000, level = 16, hpPct = 0.90, loc = Vector(2500, 2500, 128) },
			{ pid = 7, pos = 3, nw = 11000, level = 15, hpPct = 0.90, loc = Vector(2600, 2600, 128) },
			{ pid = 8, pos = 4, nw = 8000,  level = 13, hpPct = 0.90, loc = Vector(2700, 2700, 128) },
			{ pid = 9, pos = 5, nw = 7500,  level = 12, hpPct = 0.90, loc = Vector(2800, 2800, 128) },
		},
	})
	w.Strategy.ResetHazardsForTest()
	w.Strategy.RegisterLineHazard("wall_test", Vector(-700, 0, 128), 1, 0, 1400, 220, 30.0, nil, true, false, true)
	local target = w.enemies[1]
	local bypass = w.Strategy.GetWallBypassLocation(w.bot, target, target:GetLocation())
	AssertTrue(bypass ~= nil, "Chasing healthy target across active wall MUST return a bypass waypoint")
	AssertGe(bypass.y, 200, "Wall bypass MUST stay on bot's +y safe side (got y=" .. tostring(bypass.y) .. ")")
	AssertGe(bypass.x, 700, "Wall bypass near +x end MUST route around +x endpoint (got x=" .. tostring(bypass.x) .. ")")

	-- Instant execute exception (<18% HP and <=420u)
	target._hp = math.floor(target._maxHp * 0.10)
	target._loc = Vector(450, -40, 128)
	local execBypass = w.Strategy.GetWallBypassLocation(w.bot, target, target:GetLocation())
	AssertTrue(execBypass == nil, "Close <18% HP instant kill MUST NOT be blocked by wall bypass")
end)
