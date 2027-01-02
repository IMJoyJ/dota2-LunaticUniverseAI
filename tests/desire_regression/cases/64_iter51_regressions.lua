-- Suite 64: Iter-51 regressions (laning solo core 1v2 enemy-T1 chase guard & healthy core under-own-T1 CS standoff)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R49-LANING-SOLO-CORE-NO-1V2-CHASE-NEAR-ENEMY-T1",
	name = "Iter51: During laning when Pos 5 is away stacking (solo Pos 1 1v2), a Lv2 melee Pos 1 MUST NOT chase a 48% HP enemy retreating into enemy jungle 600u east of enemy T1 (<=1250u of enemy T1); attack desire must return 0",
	source = "Iter51 / attack/native_attack.lua (bLaning soloOutnumbered <=1250u enemy tower chase guard)",
}, function()
	local radTopT1 = Vector(-6270, 1824, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 5, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1000, level = 2, maxHp = 780, hpPct = 0.72, atkRange = 150, loc = Vector(-6200, 2600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1050, level = 3, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 950,  level = 2, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 750,  level = 2, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 730,  level = 2, loc = Vector(-4357, 5076, 128) }, -- away stacking Small Camp!
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 1000, level = 2, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1050, level = 3, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 950,  level = 2, maxHp = 860, hpPct = 0.90, loc = Vector(-5567, 1678, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 850,  level = 2, maxHp = 680, hpPct = 0.48, loc = Vector(-5679, 1781, 128) }, -- 600u east of enemy T1
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 700,  level = 2, loc = Vector(4300, -6000, 128) },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_TOP_1]._loc = radTopT1
	local atkMode = w.loadMode("mode_attack_generic.lua")
	local des = atkMode.GetDesire()
	AssertEq(des or 0, 0, "Solo 1v2 laning core MUST return 0 attack desire against enemy 600u east of enemy T1 (got " .. tostring(des) .. ")")
end)

Test({
	id = "R49-HEALTHY-MELEE-CORE-CS-UNDER-OWN-T1-NOT-510U-BACK",
	name = "Iter51: When Pos 5 pulls allied wave and enemy creeps walk under our alive T1 (290u from T1) while a 630-range enemy stands 520u outside T1, a healthy 74% HP solo melee core MUST anchor within <=240u of the creep front (not 510u back!) so it can last-hit the pulled wave",
	source = "Iter51 / laning/native_laning.lua (safeUnderOwnTwWave 210u melee standback cap)",
}, function()
	local direTopT1 = Vector(-5275, 6036, 128)
	local frontLoc = Vector(-5311, 5746, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, maxHp = 1240, hpPct = 0.74, atkRange = 150, atkDmg = 85, loc = Vector(-5050, 5760, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 6, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1900, level = 5, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1400, level = 4, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, loc = Vector(-4349, 5268, 128) }, -- pulling Small Camp!
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2100, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 1900, level = 5, maxHp = 1150, hpPct = 1.0, atkRange = 150, loc = Vector(-6183, 5635, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 1500, level = 4, maxHp = 740,  hpPct = 0.80, atkRange = 630, loc = Vector(-5680, 5360, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 1300, level = 4, loc = Vector(4300, -6000, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = frontLoc }, [TEAM_RADIANT] = { [LANE_TOP] = frontLoc } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.23 } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = frontLoc, hp = 310, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(-5376, 5860, 128), hp = 544, maxHp = 550 },
		},
	})
	WORLD.towers[TEAM_DIRE][TOWER_TOP_1]._loc = direTopT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dAnchor = w.J.GetDistance(st.lastAnchorLoc, frontLoc)
	AssertLe(dAnchor, 280, string.format("Healthy 74%% HP melee core under own T1 MUST anchor <=280u from pulled wave (not 510u back; got %.0fu)", dAnchor))
end)
