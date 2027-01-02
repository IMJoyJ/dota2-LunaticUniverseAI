-- Suite 61: Iter-48 regressions (Roshan ranged pit-rim reposition type safety)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R46-ROSHAN-RANGED-RIM-REPOSITION-NO-TYPE-MISMATCH",
	name = "Iter48: Inside Roshan pit during a 5-man team Roshan, a ranged ally standing <290u from Roshan while a higher-HP melee core tanks MUST cleanly reposition toward the outer pit rim (>=310u from Roshan) without throwing a GetUnitToLocationDistance(Vector) Parameter type mismatch error",
	source = "Iter48 / mode_roshan_generic.lua (J.GetDistance(rimSpot, rLoc) replacing GetUnitToLocationDistance(rimSpot, rLoc))",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 22 * 60 + 35, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 11500, level = 16, maxHp = 2400, hpPct = 0.95, atkRange = 150, atkDmg = 180, spa = 0.65, loc = Vector(2760, -2670, 64) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 12500, level = 17, maxHp = 1500, hpPct = 0.85, atkRange = 625, atkDmg = 170, spa = 0.65, loc = Vector(2700, -2610, 64) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 11000, level = 15, maxHp = 1800, hpPct = 0.90, atkRange = 600, atkDmg = 155, spa = 0.70, loc = Vector(2620, -2540, 64) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 7500,  level = 14, maxHp = 1400, hpPct = 0.95, atkRange = 600, atkDmg = 95,  spa = 1.00, loc = Vector(2580, -2500, 64) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 6000,  level = 13, maxHp = 1200, hpPct = 0.95, atkRange = 600, atkDmg = 85,  spa = 1.05, loc = Vector(2560, -2480, 64) },
		},
		enemies = {},
	})
	local pit = w.J.GetCurrentRoshanLocation()
	local rosh = w.spawnRoshan(0.75)
	-- Place melee tank at pit center + ranged Pos 2 inside pit at ~110u (<290u) from Roshan
	w.allies[1]._loc = Vector(pit.x + 40, pit.y - 30, pit.z)
	w.allies[2]._loc = Vector(pit.x - 80, pit.y + 70, pit.z)
	w.allies[3]._loc = Vector(pit.x - 180, pit.y + 160, pit.z)
	w.allies[4]._loc = Vector(pit.x - 200, pit.y + 180, pit.z)
	w.allies[5]._loc = Vector(pit.x - 220, pit.y + 200, pit.z)
	rosh._attackTarget = w.allies[1]
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 20, stage = "attack", reason = "rosh_lead", healFlags = {} }

	local roshMode = w.loadMode("mode_roshan_generic.lua")
	local des = roshMode.GetDesire()
	AssertGe(des or 0, 0.90, "Ranged Pos 2 inside active 5-man Roshan pit MUST keep >=0.90 Roshan desire (got " .. tostring(des) .. ")")

	local movedTo = nil
	w.allies[2].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "Ranged Pos 2 standing <290u inside pit while melee core tanks MUST step back to pit rim without throwing Parameter type mismatch")
	local dToRosh = w.J.GetDistance(movedTo, pit)
	AssertTrue(dToRosh >= 310 and dToRosh <= 400,
		string.format("Ranged pit-rim reposition MUST land in 310..400u band (got %.0fu)", dToRosh))
end)

Test({
	id = "R46-ROSHAN-RANGED-RIM-FALLBACK-NEVER-HUGS-110U-WHEN-PULLED-TO-MOUTH",
	name = "Iter48: When Roshan is pulled near the Top-Left pit mouth so mouthward 360u exits the pit, ranged pit fighters MUST reposition to interior/flank pit spots (>=310u outside Slam) instead of falling back to 110u in Roshan's face",
	source = "Iter48 / mode_roshan_generic.lua (PickRangedPitRimSpot multi-anchor interior/flank fallback)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 23 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 11500, level = 15, maxHp = 2200, hpPct = 0.85, atkRange = 150, atkDmg = 175, spa = 0.65, loc = Vector(-2920, 2200, 64) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 11500, level = 15, maxHp = 1400, hpPct = 0.90, atkRange = 600, atkDmg = 160, spa = 0.70, loc = Vector(-2850, 2140, 64) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 10500, level = 14, maxHp = 1500, hpPct = 0.90, atkRange = 600, atkDmg = 150, spa = 0.75, loc = Vector(-2880, 2170, 64) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 7200,  level = 13, maxHp = 1300, hpPct = 0.95, atkRange = 600, atkDmg = 85,  spa = 1.05, loc = Vector(-2500, 1850, 64) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 5800,  level = 12, maxHp = 1100, hpPct = 0.95, atkRange = 600, atkDmg = 75,  spa = 1.10, loc = Vector(-2460, 1820, 64) },
		},
		enemies = {},
	})
	-- Force Top-Left pit and place Roshan pulled near pit mouth (-2974, 2224)
	local rosh = w.spawnRoshan(0.55)
	rosh._loc = Vector(-2974, 2224, 64)
	rosh._attackTarget = w.allies[1]
	w.State.roshanLiveUnit = rosh
	w.State.roshanPitOverride = { loc = Vector(-2974, 2224, 64), untilTime = WORLD.time + 30 }
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 25, stage = "attack", reason = "rosh_lead", healFlags = {} }

	local roshMode = w.loadMode("mode_roshan_generic.lua")
	AssertGe(roshMode.GetDesire() or 0, 0.90, "Ranged Pos 2 must remain in Roshan mode")
	local movedTo = nil
	w.allies[2].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "Ranged Pos 2 standing 150u from pulled Roshan MUST reposition away from Slam")
	local dToRosh = w.J.GetDistance(movedTo, rosh._loc)
	AssertGe(dToRosh, 310, string.format("Ranged fallback MUST NOT hug 110u when mouthward rim is outside pit (got %.0fu)", dToRosh))
end)

Test({
	id = "R46-ROSHAN-FRAGILE-MELEE-PEELS-BEFORE-23M-BASH-LETHAL",
	name = "Iter48: At 23m with Roshan at 45% HP, a 1400-maxHP melee core dropping to 570 HP (inside 23m Bash+Slam lethal zone) MUST immediately peel out beyond Roshan's leash (>=800u) instead of tanking down to 480 HP and dying in a 1.65s Bash",
	source = "Iter48 / mode_roshan_generic.lua (minute-scaled bashLethalFloor peel-out)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 23 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 8500, level = 12, maxHp = 1400, hpPct = 570 / 1400, atkRange = 150, atkDmg = 135, spa = 0.80, loc = Vector(-3110, 2340, 64) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 8000, level = 13, maxHp = 1200, hpPct = 0.55,       atkRange = 600, atkDmg = 125, spa = 0.85, loc = Vector(-2890, 2150, 64) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 8000, level = 11, maxHp = 1360, hpPct = 0.30,       atkRange = 600, atkDmg = 120, spa = 0.85, loc = Vector(-2600, 1900, 64) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 7500, level = 12, maxHp = 1320, hpPct = 0.95,       atkRange = 600, atkDmg = 70,  spa = 1.15, loc = Vector(-2500, 1820, 64) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 5000, level = 9,  maxHp = 1040, hpPct = 0.95,       atkRange = 600, atkDmg = 65,  spa = 1.20, loc = Vector(-2480, 1800, 64) },
		},
		enemies = {},
	})
	local rosh = w.spawnRoshan(0.45)
	rosh._loc = Vector(-3143, 2398, 64)
	rosh._attackTarget = w.allies[1]
	w.State.roshanLiveUnit = rosh
	w.State.roshanPitOverride = { loc = Vector(-3143, 2398, 64), untilTime = WORLD.time + 30 }
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 30, stage = "attack", reason = "rosh_lead", healFlags = {} }

	local roshMode = w.loadMode("mode_roshan_generic.lua")
	local movedTo = nil
	w.allies[1].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.GetDesire()
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "Melee core at 570 HP at 23m with Roshan at 45% MUST peel out before Bash lethal")
	AssertGe(w.J.GetDistance(movedTo, rosh._loc), 900, "Peel-out destination MUST exceed Roshan's ~850u leash")
end)

Test({
	id = "R46-ROSHAN-SQUAD-BATTERED-ABORTS-WHEN-ALL-CORES-IN-BASH-LETHAL",
	name = "Iter48: When Roshan is still at 45% HP (>15s remaining) and every pit core has dropped below the minute-scaled Bash lethal threshold (e.g. 570/540/296 HP at 23m), EvaluateRoshanDecision MUST abort cleanly via squad_battered instead of sacrificing the last low-HP melee core",
	source = "Iter48 / strategy/roshan.lua (bashAbortHp squad_battered guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 23 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 8500, level = 12, maxHp = 1400, hpPct = 570 / 1400, atkRange = 150, atkDmg = 135, spa = 0.80, loc = Vector(-3020, 2260, 64) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 8000, level = 13, maxHp = 1180, hpPct = 538 / 1180, atkRange = 600, atkDmg = 125, spa = 0.85, loc = Vector(-2400, 1750, 64) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 8000, level = 11, maxHp = 1360, hpPct = 296 / 1360, atkRange = 600, atkDmg = 120, spa = 0.85, loc = Vector(-2820, 2120, 64) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 7500, level = 12, maxHp = 1320, hpPct = 1.00,       atkRange = 600, atkDmg = 70,  spa = 1.15, loc = Vector(-2550, 1800, 64) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 5000, level = 9,  maxHp = 1040, hpPct = 1.00,       atkRange = 600, atkDmg = 65,  spa = 1.20, loc = Vector(-2470, 1680, 64) },
		},
		enemies = {},
	})
	local rosh = w.spawnRoshan(0.45)
	rosh._loc = Vector(-3050, 2290, 64)
	w.State.roshanLiveUnit = rosh
	w.State.roshanPitOverride = { loc = Vector(-3050, 2290, 64), untilTime = WORLD.time + 30 }
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 30, pitEngagedAt = WORLD.time - 28, stage = "attack", reason = "rosh_lead", healFlags = {} }

	local dec = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertFalse(dec.active, "Roshan campaign MUST abort when all 3 pit cores are battered below 23m Bash lethal HP (reason=" .. tostring(dec.reason) .. ")")
	AssertEq(dec.reason, "squad_battered", "Expected squad_battered abort reason")
end)
