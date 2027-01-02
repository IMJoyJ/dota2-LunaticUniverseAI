-- Suite 60: Iter-47 regressions (Pure-creep base/Ancient defense anti-multi-TP cascade)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R45-PURE-CREEP-BASE-DEFENSE-NO-MULTI-TP-CASCADE",
	name = "Iter47: When pure enemy creeps attack a standing allied T3 while all 5 allies push across the map (Pos 3 carrying Aegis), Defender #1 casting TP (putting TP on cooldown while still 9000u away) MUST NOT cascade-trigger TPs on Teammates #2..#5 — Defender #1 retains >=0.94 via incoming TP / Frame-0 intent stamp and all 4 teammates return 0.0",
	source = "Iter47 / defend/desire.ts (getIncomingAllyTpPids anti-multi-TP cascade)",
}, function()
	local direBotT3 = Vector(6336, 3032, 256)
	local radTopPush = Vector(-6200, 3500, 128)
	local creeps = {}
	for i = 1, 5 do
		creeps[i] = { team = TEAM_RADIANT, loc = Vector(direBotT3.x - 100, direBotT3.y - 260 + i * 20, 256), hp = 550, maxHp = 550 }
	end

	-- Case A: Defender #1 (Pos 4, pid=8) just started channeling TP -> TP on 70s CD & listed in incomingTPs
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 58, activeBotIdx = 4,
		deadTowers = { [TEAM_DIRE] = { [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 21000, level = 23, hpPct = 1.0, tpCd = 0,  loc = radTopPush },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 14600, level = 20, hpPct = 1.0, tpCd = 0,  loc = Vector(-6250, 3600, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 18000, level = 22, hpPct = 1.0, tpCd = 0,  hasAegis = true, loc = Vector(-6140, 2800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 12000, level = 22, hpPct = 1.0, tpCd = 70, loc = Vector(-6216, 3574, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 9000,  level = 20, hpPct = 1.0, tpCd = 0,  loc = Vector(-6005, 3153, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, alive = true, nw = 12000, level = 18, loc = Vector(1056, 3552, 128) },
			{ pid = 1, pos = 2, alive = true, nw = 22000, level = 24, loc = Vector(-3276, -2572, 128) },
			{ pid = 2, pos = 3, alive = true, nw = 13500, level = 16, loc = Vector(-5626, -1917, 128) },
			{ pid = 3, pos = 4, alive = true, nw = 10700, level = 19, loc = Vector(-6259, -1135, 128) },
			{ pid = 4, pos = 5, alive = true, nw = 12000, level = 18, loc = Vector(-5942, -1492, 128) },
		},
		laneCreeps = creeps,
		incomingTPs = {
			{ playerid = 8, location = direBotT3, time = 2.5 },
		},
	})
	local DefDesire = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	-- Defender #1 (Pos 4) MUST retain >= 0.94 while channeling TP (never self-cancels!)
	AssertGe(DefDesire.GetDefendDesire(w.allies[4], LANE_BOT) or 0, 0.94, "Channeling Pos 4 defender MUST keep >=0.94")
	-- Teammates Pos 5, Pos 2, Pos 1, Pos 3 MUST ALL return 0.0 (zero cascade TP!)
	for _, idx in ipairs({ 1, 2, 3, 5 }) do
		w.setActiveBot(w.allies[idx])
		AssertEq(DefDesire.GetDefendDesire(w.allies[idx], LANE_BOT) or 0, 0.0,
			"Unassigned teammate idx=" .. tostring(idx) .. " MUST return 0.0 once Pos 4 is TPing to clear T3 creeps")
	end

	-- Case B: Frame-0 pre-channel race (incomingTPs not populated yet, only _tpIssuedAt/_tpIssuedLoc stamped!)
	local w2 = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 58, activeBotIdx = 4,
		deadTowers = { [TEAM_DIRE] = { [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 21000, level = 23, hpPct = 1.0, tpCd = 0,  loc = radTopPush },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 14600, level = 20, hpPct = 1.0, tpCd = 0,  loc = Vector(-6250, 3600, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 18000, level = 22, hpPct = 1.0, tpCd = 0,  hasAegis = true, loc = Vector(-6140, 2800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 12000, level = 22, hpPct = 1.0, tpCd = 70, loc = Vector(-6216, 3574, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 9000,  level = 20, hpPct = 1.0, tpCd = 0,  loc = Vector(-6005, 3153, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, alive = true, nw = 12000, level = 18, loc = Vector(1056, 3552, 128) },
			{ pid = 1, pos = 2, alive = true, nw = 22000, level = 24, loc = Vector(-3276, -2572, 128) },
			{ pid = 2, pos = 3, alive = true, nw = 13500, level = 16, loc = Vector(-5626, -1917, 128) },
			{ pid = 3, pos = 4, alive = true, nw = 10700, level = 19, loc = Vector(-6259, -1135, 128) },
			{ pid = 4, pos = 5, alive = true, nw = 12000, level = 18, loc = Vector(-5942, -1492, 128) },
		},
		laneCreeps = creeps,
		incomingTPs = {},
	})
	w2.allies[4]._tpIssuedAt = 44 * 60 + 58
	w2.allies[4]._tpIssuedLoc = direBotT3
	local DefDesire2 = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	AssertGe(DefDesire2.GetDefendDesire(w2.allies[4], LANE_BOT) or 0, 0.94, "Frame-0 TP-stamped Pos 4 MUST keep >=0.94")
	for _, idx in ipairs({ 1, 2, 3, 5 }) do
		w2.setActiveBot(w2.allies[idx])
		AssertEq(DefDesire2.GetDefendDesire(w2.allies[idx], LANE_BOT) or 0, 0.0,
			"Frame-0 teammate idx=" .. tostring(idx) .. " MUST return 0.0 once Pos 4 stamped TP intent")
	end
end)

Test({
	id = "R45-ANCIENT-CREEP-EMERGENCY-NO-MULTI-TP-CASCADE",
	name = "Iter47: When T4s are down and 4 enemy creeps attack our Ancient with 0 enemy heroes near base, once the assigned defender starts TPing (TP on cooldown + incomingTPs), that defender retains >=0.98 and all 4 teammates pushing across the map return 0.0",
	source = "Iter47 / defend/desire.ts (ancientCreepEmergency incoming TP lock)",
}, function()
	local direAnc = Vector(5450, 5050, 256)
	local radPush = Vector(-4200, -3900, 256)
	local creeps = {}
	for i = 1, 4 do
		creeps[i] = { team = TEAM_RADIANT, loc = Vector(direAnc.x - 180 + i * 25, direAnc.y - 180, 256), hp = 600, maxHp = 600 }
	end
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 52 * 60 + 10, activeBotIdx = 5,
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BASE_1] = true, [TOWER_BASE_2] = true,
			},
		},
		deadBarracks = {
			[TEAM_DIRE] = { [BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true },
		},
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 24000, level = 25, hpPct = 0.95, tpCd = 0,  hasAegis = true, loc = radPush },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 19000, level = 24, hpPct = 0.95, tpCd = 0,  loc = radPush },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 17000, level = 23, hpPct = 0.95, tpCd = 0,  loc = radPush },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 11000, level = 21, hpPct = 0.95, tpCd = 0,  loc = radPush },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 10000, level = 20, hpPct = 0.95, tpCd = 70, loc = radPush },
		},
		enemies = {
			{ pid = 0, pos = 1, alive = true, nw = 18000, level = 22, loc = Vector(-5500, -5200, 256) },
			{ pid = 1, pos = 2, alive = true, nw = 20000, level = 24, loc = Vector(-5400, -5100, 256) },
			{ pid = 2, pos = 3, alive = true, nw = 15000, level = 20, loc = Vector(-5600, -5300, 256) },
			{ pid = 3, pos = 4, alive = false, nw = 11000, level = 19, loc = Vector(0, 0, 128) },
			{ pid = 4, pos = 5, alive = false, nw = 10000, level = 18, loc = Vector(0, 0, 128) },
		},
		laneCreeps = creeps,
		incomingTPs = {
			{ playerid = 9, location = direAnc, time = 2.2 },
		},
	})
	local DefDesire = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	AssertGe(DefDesire.GetDefendDesire(w.allies[5], LANE_MID) or 0, 0.98, "Channeling Pos 5 Ancient creep defender MUST keep >=0.98")
	for _, idx in ipairs({ 1, 2, 3, 4 }) do
		w.setActiveBot(w.allies[idx])
		AssertEq(DefDesire.GetDefendDesire(w.allies[idx], LANE_MID) or 0, 0.0,
			"Unassigned pushing teammate idx=" .. tostring(idx) .. " MUST return 0.0 while Pos 5 TPs to clear Ancient creeps")
	end
end)

Test({
	id = "R45-TWO-CREEPS-AT-T3-NEVER-LEAK-DEFEND-095-TO-AEGIS-OR-TEAM",
	name = "Iter47: When only 1-2 pure enemy creeps remain near a standing allied T3 while Pos 5 is already defending on-site, Pos 5 retains >=0.88 and all 4 teammates pushing across the map (including Pos 3 carrying Aegis) MUST return 0.0 (never falling through to 0.95!)",
	source = "Iter47 / defend/desire.ts (creepsNearBaseBld >= 1 single-defender lock sealing 1-2 creep 0.95 fallthrough)",
}, function()
	local direBotT3 = Vector(6336, 3032, 256)
	local radTopPush = Vector(-6000, 1200, 128)
	local creeps = {
		{ team = TEAM_RADIANT, loc = Vector(direBotT3.x - 140, direBotT3.y - 220, 256), hp = 400, maxHp = 550 },
		{ team = TEAM_RADIANT, loc = Vector(direBotT3.x - 100, direBotT3.y - 240, 256), hp = 350, maxHp = 550 },
	}
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 45 * 60 + 25, activeBotIdx = 5,
		deadTowers = { [TEAM_DIRE] = { [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 21300, level = 23, hpPct = 1.0, loc = radTopPush },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 14600, level = 20, hpPct = 1.0, loc = Vector(-6100, 1100, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 18000, level = 22, hpPct = 1.0, hasAegis = true, loc = Vector(-5900, 1000, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 12000, level = 22, hpPct = 1.0, loc = Vector(-5800, 900, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 9000,  level = 20, hpPct = 1.0, loc = Vector(5844, 3164, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, alive = true, nw = 12000, level = 18, loc = Vector(1056, 3552, 128) },
			{ pid = 1, pos = 2, alive = true, nw = 22000, level = 24, loc = Vector(-6147, -504, 128) },
			{ pid = 2, pos = 3, alive = true, nw = 13500, level = 16, loc = Vector(-6356, -1108, 128) },
			{ pid = 3, pos = 4, alive = true, nw = 10700, level = 19, loc = Vector(-6309, -194, 128) },
			{ pid = 4, pos = 5, alive = true, nw = 12000, level = 18, loc = Vector(-6428, -332, 128) },
		},
		laneCreeps = creeps,
	})
	local DefDesire = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	-- Pos 5 on-site stays assigned (>=0.88) to finish the 2 creeps
	AssertGe(DefDesire.GetDefendDesire(w.allies[5], LANE_BOT) or 0, 0.88, "On-site Pos 5 MUST keep >=0.88 to finish remaining 2 T3 creeps")
	-- All 4 pushing teammates (especially Aegis Pos 3!) MUST return 0.0!
	for _, idx in ipairs({ 1, 2, 3, 4 }) do
		w.setActiveBot(w.allies[idx])
		AssertEq(DefDesire.GetDefendDesire(w.allies[idx], LANE_BOT) or 0, 0.0,
			"Pushing teammate idx=" .. tostring(idx) .. " MUST return 0.0 for 2 T3 creeps already covered by Pos 5")
	end
end)

Test({
	id = "R45-PUSH-CAMPAIGN-TICK1-NO-STALE-TEAM-OBJECTIVE-CACHE",
	name = "Iter47: On the exact tick GetPushDesire starts a new team push campaign (after GetTeamObjective cached isDefaultFocus=true), ShouldJoinPushCampaign MUST return true immediately for all squad members instead of returning 0.0 (ret_4p1_carry_farm)",
	source = "Iter47 / strategy/team_objective.lua & push_campaign.lua (live pushCampaign check before stale cache)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 40, activeBotIdx = 1,
		deadTowers = {
			[TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true },
			[TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true },
		},
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 21300, level = 23, hpPct = 1.0, loc = Vector(-6325, 3676, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 14600, level = 20, hpPct = 1.0, loc = Vector(-6253, 3682, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 18075, level = 22, hpPct = 1.0, hasAegis = true, loc = Vector(-6138, 2761, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 12000, level = 22, hpPct = 1.0, loc = Vector(-6216, 3574, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 9000,  level = 19, hpPct = 1.0, loc = Vector(-6005, 3153, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 12200, level = 18, loc = Vector(1056, 3552, 128), visible = false, lastSeenAgo = 30 },
			{ pid = 1, pos = 2, nw = 22980, level = 24, loc = Vector(-3276, -2572, 128), visible = true, lastSeenAgo = 0 },
			{ pid = 2, pos = 3, nw = 13600, level = 15, loc = Vector(-5626, -1917, 128), visible = false, lastSeenAgo = 15 },
			{ pid = 3, pos = 4, nw = 10700, level = 19, loc = Vector(-6259, -1135, 128), visible = false, lastSeenAgo = 15 },
			{ pid = 4, pos = 5, nw = 12000, level = 18, loc = Vector(-5942, -1492, 128), visible = false, lastSeenAgo = 15 },
		},
		roshanKillTime = 43 * 60 + 30,
		laneFrontAmount = { [TEAM_DIRE] = { 0.75, 0.50, 0.40 }, [TEAM_RADIANT] = { 0.25, 0.50, 0.60 } },
	})
	local PushDesire = require(GetScriptDirectory() .. "/FunLib/push/desire")
	-- On VERY FIRST Tick (no time advance!), all 5 allies pushing Top with Aegis MUST get >=0.75 immediately!
	for idx = 1, 5 do
		w.setActiveBot(w.allies[idx])
		local d = PushDesire.GetPushDesire(w.allies[idx], LANE_TOP)
		AssertGe(d or 0, 0.75, "Tick-1 push desire for ally idx=" .. tostring(idx) .. " MUST be >=0.75 (got " .. tostring(d) .. ", reason=" .. tostring(w.allies[idx]._pushReasons and w.allies[idx]._pushReasons[LANE_TOP]) .. ")")
	end
end)
