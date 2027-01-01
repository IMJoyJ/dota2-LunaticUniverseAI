-- Suite 58: Iter-44 regressions (Healer-neutral small camp daytime body-pull stacking without damaging neutrals)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R42-HEALER-NEUTRAL-CAMP-DAYTIME-BODY-PULL-STACK-NO-ATTACK",
	name = "Iter44: When stacking a small camp containing a healer neutral during daytime (0:00-5:00), a ranged Pos 5 MUST walk in to proximity-aggro WITHOUT attacking (so the healer never stalls inside the spawn box healing), then immediately pull out once aggroed",
	source = "Iter44 / aba_stack_pull.lua (bodyPullStack daytime healer-neutral proximity aggro & early pullout)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 52.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(6000, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 800,  level = 2, hpPct = 0.85, loc = Vector(-5900, 4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 800,  level = 2, hpPct = 0.80, atkRange = 400, ms = 300, loc = Vector(smallLoc.x + 360, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6000, -4900, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6100, -4800, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 450, maxHp = 450, atkRange = 500, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
			{ loc = Vector(smallLoc.x - 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d, r = SP.GetDesire(w.allies[5])
	AssertGe(d or 0, 0.88, "Pos 5 MUST arm support_jungle_stack on healer small camp (got " .. tostring(d) .. ")")
	AssertEq(r, "support_jungle_stack", "Expected support_jungle_stack")

	-- 1) At 1:53.0 within 360u (< 400u attack range!), ranged Pos 5 MUST walk in to proximity-aggro, NEVER attack!
	WORLD.time = 1 * 60 + 53.0
	w.allies[5]._actions = {}
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro tick: MUST move toward camp, NOT attack!
	local act = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(act ~= nil and act.kind == "move", "Daytime healer-neutral stack MUST proximity-move instead of attacking (got " .. tostring(act and act.kind) .. ")")
	AssertLe(w.J.GetDistance(act.loc, smallLoc), 100, "Daytime body-pull MUST move into camp proximity (got " .. tostring(w.J.GetDistance(act.loc, smallLoc)) .. ")")

	-- 2) Once neutrals proximity-aggro at 1:53.8, ranged Pos 5 MUST immediately sprint out along east stack ray (+x)!
	WORLD.time = 1 * 60 + 53.8
	WORLD.neutralCreeps[1]._attackTarget = w.allies[5]
	w.allies[5]._actions = {}
	SP.Think(w.allies[5])
	local actOut = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(actOut ~= nil and actOut.kind == "move", "Once proximity-aggroed at 1:53.8, ranged Pos 5 MUST immediately pull out")
	AssertGe(actOut.loc.x, smallLoc.x + 800, string.format("Pull-out destination MUST sprint east along stack ray (got x=%.0f vs camp x=%.0f)", actOut.loc.x, smallLoc.x))
end)

Test({
	id = "R42-HEALER-NEUTRAL-CAMP-NIGHTTIME-PICKS-FULLEST-TARGET",
	name = "Iter44: During nighttime (5:00-10:00) when neutrals sleep and cannot proximity-aggro, stacking a healer-neutral camp MUST wake them by attacking the fullest-HP neutral (never repeatedly shooting an already-damaged neutral)",
	source = "Iter44 / aba_stack_pull.lua (nighttime healer-neutral fullest-HP target selection)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 52.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(6000, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(-5900, 4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.80, atkRange = 400, ms = 300, loc = Vector(smallLoc.x + 340, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6000, -4900, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6100, -4800, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = Vector(smallLoc.x + 80, smallLoc.y, 136), hp = 260, maxHp = 500, atkRange = 500 },
			{ loc = smallLoc, hp = 480, maxHp = 480, atkRange = 500, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x - 40, smallLoc.y, 136), hp = 530, maxHp = 530, atkRange = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	WORLD.time = 6 * 60 + 53.6
	w.allies[5]._actions = {}
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro -> attacks fullest-HP neutral (#3, 530 HP), NOT closest wounded #1 (260 HP)!
	local act = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(act ~= nil and act.kind == "attack", "Nighttime sleeping healer camp MUST wake with an attack (got " .. tostring(act and act.kind) .. ")")
	AssertEq(act.target, WORLD.neutralCreeps[3], "Nighttime healer camp MUST target fullest-HP neutral (530 HP) instead of wounded 260-HP neutral")
end)

Test({
	id = "R42-HIGH-ESCAPE-CARRY-HALF-COURT-SAFETY-GATES",
	name = "Iter44: A high-escape Pos 1 core MUST NOT solo-cross half-court (1) within 4400u of enemy Ancient while >=3 enemies live, (2) within 2200u of recently spotted enemies, or (3) into dark fog while behind without dispel; yet CAN split-push safe outer enemy lane once dispel is online and enemies are far away",
	source = "Iter44 / strategy/control_zone.lua (HasHighSoloEscape depth, spotted-enemy & behind-dark-fog gates)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 29 * 60 + 30, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 8100, level = 13, hpPct = 0.85, mpPct = 0.85, hasHighEscape = true, loc = Vector(1800, 1400, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 9200, level = 15, hpPct = 0.90, loc = Vector(-4500, 2000, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 8200, level = 13, hpPct = 0.90, loc = Vector(-2000, -4500, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 5500, level = 12, hpPct = 0.90, loc = Vector(-3000, -1800, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 4800, level = 13, hpPct = 0.90, loc = Vector(-5000, -4000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11000, level = 14, canBeSeen = false, lastSeenAgo = 20, loc = Vector(1200, 1200, 128) },
			{ pid = 6, pos = 2, nw = 9500,  level = 14, canBeSeen = false, lastSeenAgo = 20, loc = Vector(1500, 1300, 128) },
			{ pid = 7, pos = 3, nw = 8500,  level = 12, canBeSeen = false, lastSeenAgo = 20, loc = Vector(1000, 900, 128) },
			{ pid = 8, pos = 4, nw = 8200,  level = 12, canBeSeen = true,  lastSeenAgo = 0.5, loc = Vector(1100, 620, 128) },
			{ pid = 9, pos = 5, nw = 5800,  level = 11, canBeSeen = true,  lastSeenAgo = 0.5, loc = Vector(1040, 1070, 128) },
		},
	})
	-- 1) Deep near enemy Ancient (2548, 2092 -> ~4144u < 4400u) AND within 2200u of spotted enemies -> MUST be false!
	AssertFalse(w.Strategy.CanSoloCrossHalfCourt(w.allies[1], Vector(2548, 2092, 128)),
		"High-escape carry MUST NOT cross deep near enemy base (<4400u) / spotted enemies")
	-- 2) Behind without dispel in dark fog (3 enemies missing) even on outer lane (6200, -800) -> MUST be false!
	AssertFalse(w.Strategy.CanSoloCrossHalfCourt(w.allies[1], Vector(6200, -800, 128)),
		"Behind high-escape carry without dispel MUST NOT solo-cross into 3-missing dark fog")

	-- 3) Once dispel is online (hasDispelItem) and outer Bot lane (6200, -800) is >=4400u from enemy Ancient & >2200u from enemies -> MUST be true!
	local w2 = BuildWorld({
		myTeam = TEAM_RADIANT, time = 32 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 12500, level = 16, hpPct = 0.90, mpPct = 0.85, hasHighEscape = true, hasDispelItem = true, loc = Vector(5400, -1600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 10500, level = 16, hpPct = 0.90, loc = Vector(-4500, -3800, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 9000,  level = 14, hpPct = 0.90, loc = Vector(-4600, -3900, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 6000,  level = 13, hpPct = 0.90, loc = Vector(-4700, -4000, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 5500,  level = 13, hpPct = 0.90, loc = Vector(-4800, -4100, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 12000, level = 16, canBeSeen = false, lastSeenAgo = 18, loc = Vector(-1000, 2000, 128) },
			{ pid = 6, pos = 2, nw = 11000, level = 16, canBeSeen = false, lastSeenAgo = 18, loc = Vector(-1200, 2200, 128) },
			{ pid = 7, pos = 3, nw = 9500,  level = 14, canBeSeen = false, lastSeenAgo = 18, loc = Vector(-1500, 2100, 128) },
			{ pid = 8, pos = 4, nw = 8000,  level = 13, canBeSeen = true,  lastSeenAgo = 0.5, loc = Vector(-3500, -3100, 128) },
			{ pid = 9, pos = 5, nw = 6500,  level = 12, canBeSeen = true,  lastSeenAgo = 0.5, loc = Vector(-3600, -3000, 128) },
		},
	})
	AssertTrue(w2.Strategy.CanSoloCrossHalfCourt(w2.allies[1], Vector(6200, -800, 128)),
		"High-escape carry with dispel online MUST be allowed to split-push safe outer enemy lane >=4400u from Ancient and >2200u from enemies")
end)

Test({
	id = "R42-HG-ANTI-STAGGER-EXCLUDES-UNCAST-TP-AND-FOUNTAIN-RESPAWNERS",
	name = "Iter44: (1) CountTPReadyAlliesOutside MUST return 0 for outside allies who merely have TP off CD without channeling an incoming TP; (2) On T3 HG vs 5 full-HP enemies with only 2-3 local defenders (plus 1 respawner still in Fountain and 1 ally across the map with uncast TP), native_attack MUST return 0.0 instead of pulling staggered defenders into a 3v5 wipe",
	source = "Iter44 / tower_defense.lua (CountTPReadyAlliesOutside) & attack/native_attack.lua & defend/desire.ts",
}, function()
	local botT3 = Vector(-3950, -6112, 256)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 42 * 60 + 40, activeBotIdx = 3,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_1] = true, [TOWER_BOT_2] = true } },
		allies = {
			-- Pos 1 just respawned in Fountain (distance ~1850u from Radiant Ancient <2400u, but ~3200u from Bot T3!)
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 19000, level = 23, hpPct = 1.0, loc = Vector(-6800, -6400, 256) },
			-- Pos 2 pushing far Top lane across map with TP off CD (NOT channeling TP!)
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 16000, level = 21, hpPct = 1.0, hasTP = true, tpCd = 0, loc = Vector(-2400, 5800, 128) },
			-- Only Pos 3, 4, 5 locally present at Bot T3 HG (NOT yet attacked; enemies approaching Bot T3!)
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 10500, level = 17, hpPct = 0.95, loc = Vector(-4300, -6080, 256) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 7600,  level = 15, hpPct = 0.85, loc = Vector(-4550, -6050, 256) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 6400,  level = 14, hpPct = 0.90, loc = Vector(-4620, -6150, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 19500, level = 20, hpPct = 1.0, loc = Vector(-3450, -6050, 128) },
			{ pid = 6, pos = 2, nw = 16000, level = 19, hpPct = 1.0, loc = Vector(-3400, -5900, 128) },
			{ pid = 7, pos = 3, nw = 13500, level = 17, hpPct = 1.0, loc = Vector(-3500, -6180, 128) },
			{ pid = 8, pos = 4, nw = 9900,  level = 14, hpPct = 1.0, loc = Vector(-3550, -6000, 128) },
			{ pid = 9, pos = 5, nw = 6700,  level = 13, hpPct = 1.0, loc = Vector(-3580, -6120, 128) },
		},
		heightFn = function(loc) return (loc.x < -3800 and loc.y < -3400) and 256 or 128 end,
	})
	-- 1) Before an HG clash erupts, uncast TP across the map AND Fountain respawners MUST NOT inflate CountTPReadyAlliesOutside!
	AssertEq(w.Strategy.CountTPReadyAlliesOutside(botT3, 1550, false), 0,
		"Allies across the map with uncast TP MUST NOT inflate CountTPReadyAlliesOutside before active HG clash")
	-- 2) Even if an HG clash erupts, an ally sitting in Fountain MUST NOT be counted as an outside TP reinforcement!
	AssertEq(w.Strategy.CountTPReadyAlliesOutside(botT3, 1550, true), 1,
		"Only the outside map-pusher with ready TP (NOT the Fountain respawner!) counts when includeReadyTP=true")
	-- 3) Native attack MUST NOT pull staggered 3v5 T3 defender out >420u into 5 full-HP enemies while Pos 1 is in Fountain and Pos 2 hasn't TPed in!
	local atkMode = w.loadMode("mode_attack_generic.lua")
	local atkDes = atkMode.GetDesire()
	AssertEq(atkDes, 0.0, "Staggered 3v5 Bot T3 HG defender MUST hold (attack=0) while Pos 1 is in Fountain and Pos 2 has not TPed in (got " .. tostring(atkDes) .. ")")
	-- 4) Defend desire MUST keep HG control (>0.91) instead of handing 3v5 stagger over to ATK(0.95)!
	local DefDesire = require(GetScriptDirectory() .. "/FunLib/defend/desire")
	local defDes = DefDesire.GetDefendDesire(w.allies[3], LANE_BOT)
	AssertGt(defDes or 0, 0.91, "Staggered 3v5 Bot T3 HG defender MUST hold Defend control (>0.91) instead of yielding to ATK(0.95) (got " .. tostring(defDes) .. ")")
	-- 5) Once Pos 2 actively starts channeling TP directly to Bot T3, CountTPReadyAlliesOutside(includeReadyTP=false) MUST count +1!
	WORLD.incomingTPs = { { playerid = 1, location = Vector(-4200, -6100, 256) } }
	AssertEq(w.Strategy.CountTPReadyAlliesOutside(botT3, 1550, false), 1,
		"Actively channeling incoming ally TP to Bot T3 MUST count as +1 reinforcement")
end)
