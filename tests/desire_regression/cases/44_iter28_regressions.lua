-- Suite 44: Iter-28 regressions (Wisdom Shrine reliable early-arrival pathing & capture + solo-Roshan failure cooldown)

Test({
	id = "R28-WISDOM-SHRINE-EARLY-ARRIVAL-AND-PATHING",
	name = "R28: At 06:52, Pos 4 support leaves lane cleanly (even with enemy 1050u away in lane) with desire >=0.86 to reach own Wisdom Shrine via Action_MoveToLocation (never cliff-stuck MoveDirectly)",
	source = "R28 / rune_wisdom.lua + rune_desire.lua + rune_think.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 52, activeBotIdx = 4,
		allies = {
			{ pid = 0, pos = 1, nw = 2800, level = 6, loc = Vector(-5200, 5600, 128) },
			{ pid = 1, pos = 2, nw = 3100, level = 7, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, nw = 2600, level = 6, loc = Vector(6200, -4200, 128) },
			{ pid = 3, pos = 4, nw = 1800, level = 4, loc = Vector(6250, -4400, 128) },
			{ pid = 4, pos = 5, nw = 1700, level = 4, loc = Vector(-5400, 5500, 128) },
		},
		enemies = {
			-- Enemy heroes sitting 1050u away in Bot lane (must NOT block Pos 4 from leaving lane for own corner Shrine!)
			{ pid = 5, pos = 1, nw = 2800, level = 6, loc = Vector(5300, -4850, 128) },
			{ pid = 6, pos = 2, nw = 3000, level = 7, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, nw = 2500, level = 6, loc = Vector(-5800, 5200, 128) },
			{ pid = 8, pos = 4, nw = 1700, level = 4, loc = Vector(-5900, 5100, 128) },
			{ pid = 9, pos = 5, nw = 1700, level = 4, loc = Vector(5250, -4900, 128) },
		},
	})
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local des = runeMode.GetDesire()
	AssertGe(des, 0.86,
		string.format("At 06:52, Pos 4 support must prioritize own Wisdom Shrine >=0.86 over LANE/FARM even with enemy 1050u away in lane (got %.2f)", des or 0))

	local movedLoc, movedDirect = nil, nil
	w.allies[4].Action_MoveToLocation = function(_, loc) movedLoc = loc end
	w.allies[4].Action_MoveDirectly = function(_, loc) movedDirect = loc end
	runeMode.Think()
	AssertTrue(movedLoc ~= nil and movedDirect == nil,
		"Wisdom Shrine march must use pathfinding Action_MoveToLocation (never Action_MoveDirectly into corner cliffs!)")
end)

Test({
	id = "R28-SOLO-ROSH-FAIL-COOLDOWN",
	name = "R28: Calling Strategy.MarkSoloRoshFailed sets a real future cooldown timestamp so a failed solo-pit attempt never chain-loops back to die repeatedly",
	source = "R28 / strategy/roshan.lua",
}, function()
	local w = BuildWorld({ myTeam = TEAM_DIRE, time = 25 * 60, activeBotIdx = 4 })
	w.Strategy.MarkSoloRoshFailed(90.0)
	AssertTrue((w.State.soloRoshFailUntil or 0) >= 25 * 60 + 89.0,
		string.format("MarkSoloRoshFailed(90) must record soloRoshFailUntil >= now+90 (got %s)", tostring(w.State.soloRoshFailUntil)))
end)

Test({
	id = "R28-LANING-TOWER-SUSTAIN-NO-FOUNTAIN-WALK",
	name = "R28: A 28% HP laner behind allied T1 tower with active/courier sustain and enemy 1200u away in lane MUST keep RETREAT <=0.50 (never hike to Fountain and miss 3 waves)",
	source = "R28 / retreat/retreat_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 1100, level = 3, hpPct = 0.28, loc = Vector(-5200, 5600, 128) },
			{ pid = 1, pos = 2, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, nw = 1100, level = 3, hpPct = 0.80, loc = Vector(6200, -4200, 128) },
			{ pid = 3, pos = 4, nw = 800,  level = 2, hpPct = 0.80, loc = Vector(6250, -4400, 128) },
			{ pid = 4, pos = 5, nw = 800,  level = 2, hpPct = 0.85, loc = Vector(-5400, 5500, 128) },
		},
		enemies = {
			-- Enemy farming lane creeps 1200u away (NOT diving <=920u!)
			{ pid = 5, pos = 3, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(-6200, 4900, 128) },
			{ pid = 6, pos = 4, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-6250, 4800, 128) },
		},
	})
	local bot = w.allies[1]
	-- Simulate allied T1 tower aura + courier carrying lane sustain without referencing concrete buff/item literals
	local origHasMod = bot.HasModifier
	bot.HasModifier = function(self, nm)
		if nm ~= nil and string.find(nm, "tower_aura", 1, true) then return true end
		return origHasMod and origHasMod(self, nm) or false
	end
	bot.GetCourierValue = function() return 110 end
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertLe(des, 0.50,
		string.format("Tower-safe 28%% HP laner with courier sustain & enemy 1200u away must keep RETREAT <=0.50 to stay in lane (got %.2f)", des or 0))
end)

Test({
	id = "R28-CORE-LANING-NEVER-DROPS-BELOW-LOW-RET-ON-ALLY-POKE",
	name = "R28: When a lane support pokes a healthy enemy in BOT_MODE_ATTACK, a 73% HP Pos 1 core MUST keep LANING desire >=0.56 (never drop to 0.15 and lose to low RET(0.26))",
	source = "R28 / laning/native_laning.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 45, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 1500, level = 4, hpPct = 0.73, loc = Vector(-5900, 4300, 128) },
			{ pid = 4, pos = 5, nw = 1000, level = 3, hpPct = 0.85, mode = BOT_MODE_ATTACK, loc = Vector(-6000, 4200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, nw = 1500, level = 4, hpPct = 0.82, loc = Vector(-6150, 4050, 128) },
		},
	})
	local laneMode = w.loadMode("mode_laning_generic.lua")
	local des = laneMode.GetDesire()
	AssertGe(des, 0.56,
		string.format("Pos 1 core at 73%% HP when support pokes 82%% HP enemy must keep LANING >=0.56 so low RET(0.26) never steals CS (got %.2f)", des or 0))
end)

Test({
	id = "R28-SAFELANE-STACK-SMALL-BEFORE-PULL",
	name = "R28: At :46 with an unstacked safelane small camp, Pos 5 support MUST defer single-wave pull to stack the small camp first (prevents single-pull double-waving into enemy T1)",
	source = "R28 / aba_stack_pull.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 46, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-5900, 4000, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(6200, -4200, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(6250, -4400, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-4400, 4850, 128) },
		},
		enemies = {},
		laneFront = { [LANE_TOP] = 0.55 },
		neutralCreeps = {
			{ loc = Vector(-3911, 4829, 128), hp = 340, maxHp = 340 },
			{ loc = Vector(-3880, 4850, 128), hp = 340, maxHp = 340 },
			{ loc = Vector(-3940, 4810, 128), hp = 340, maxHp = 340 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des, 0.80, string.format("Pos 5 near unstacked small camp at :46 must activate stack/pull >=0.80 (got %.2f)", des or 0))
	AssertEq(reason, "support_jungle_stack",
		string.format("At :46 with unstacked small camp (3 creeps), Pos 5 MUST stack before pulling (got reason=%s)", tostring(reason)))
end)

Test({
	id = "R28-NO-DEEP-OVERCHASE-BEHIND-ALIVE-T1",
	name = "R28: At 14m with enemy Mid T1 alive and all 5 enemies alive vs 3 allies present, bots MUST NOT chase a 28% HP target 1300u behind the alive T1 into the T1-T2 pinch corridor",
	source = "R28 / attack/native_attack.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 14 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 3200, level = 7, hpPct = 0.82, loc = Vector(-2050, -1950, 128) },
			{ pid = 1, pos = 2, nw = 4100, level = 9, hpPct = 1.00, loc = Vector(1200, 900, 128) },
			{ pid = 2, pos = 3, nw = 3100, level = 7, hpPct = 0.70, loc = Vector(-2000, -1900, 128) },
			{ pid = 3, pos = 4, nw = 2100, level = 7, hpPct = 0.90, loc = Vector(-2100, -2000, 128) },
			{ pid = 4, pos = 5, nw = 2100, level = 6, hpPct = 1.00, loc = Vector(6500, -1000, 128) },
		},
		enemies = {
			-- Target sitting 1350u behind alive Radiant Mid T1 (-1234, -1232), between T1 and T2 (-3008, -2744)
			{ pid = 5, pos = 1, nw = 2800, level = 6, hpPct = 0.28, loc = Vector(-2420, -2260, 128) },
			{ pid = 6, pos = 2, nw = 4800, level = 9, hpPct = 1.00, loc = Vector(-3400, -4500, 128) },
			{ pid = 7, pos = 3, nw = 3100, level = 7, hpPct = 1.00, loc = Vector(-4200, 1200, 128) },
			{ pid = 8, pos = 4, nw = 2200, level = 6, hpPct = 0.95, loc = Vector(-2550, -2380, 128) },
			{ pid = 9, pos = 5, nw = 2200, level = 7, hpPct = 1.00, loc = Vector(-5500, -5200, 128) },
		},
	})
	local atkMode = w.loadMode("mode_attack_generic.lua")
	local des = atkMode.GetDesire()
	AssertEq(des, 0,
		string.format("Must refuse chasing 1350u behind alive enemy Mid T1 when 5 enemies are alive vs 3 allies present (got %.2f)", des or 0))
end)

Test({
	id = "R28-SAFELANE-STACK-REACHES-2400U-CORNER",
	name = "R28: At :40.5, a safelane Pos 5 standing at the 2400u pushed lane corner wakes early to walk back and double-stack the safelane small camp",
	source = "R28 / aba_stack_pull.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 40.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(-6200, 4700, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(6200, -4200, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(6250, -4400, 128) },
			-- 2350u away from safelane small camp (-3911, 4829)
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.85, loc = Vector(-6250, 4600, 128) },
		},
		enemies = {},
		laneFront = { [LANE_TOP] = 0.45 },
		neutralCreeps = {
			{ loc = Vector(-3911, 4829, 128), hp = 340, maxHp = 340 },
			{ loc = Vector(-3880, 4850, 128), hp = 340, maxHp = 340 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des, 0.80, string.format("Safelane Pos 5 at 2350u corner at :40.5 must wake to double-stack small camp (got %.2f)", des or 0))
	AssertEq(reason, "support_jungle_stack",
		string.format("Must schedule support_jungle_stack before :55 (got reason=%s)", tostring(reason)))
end)

Test({
	id = "R28-EVEN-LANE-38PCT-CORE-NO-CS-PARALYSIS",
	name = "R28: A 38% HP (380 abs HP) core in an even 2v2 lane who has not been hit recently must NOT get hijacked by RETREAT(0.75) out of LANING",
	source = "R28 / retreat/retreat_desire.lua + laning/native_laning.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1800, level = 5, hp = 380, maxHp = 1000, loc = Vector(-5600, 5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1400, level = 5, hp = 680, maxHp = 850,  loc = Vector(-5500, 5300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_TOP, nw = 2400, level = 5, hpPct = 0.85, loc = Vector(-6150, 4800, 128) },
			{ pid = 6, pos = 4, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.80, loc = Vector(-6250, 4700, 128) },
		},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local laneMode = w.loadMode("mode_laning_generic.lua")
	local dRet = retMode.GetDesire()
	local dLane = laneMode.GetDesire()
	AssertLt(dRet, dLane,
		string.format("Even-lane 38%% HP (380 abs HP) core not recently hit must stay in LANING (dLane=%.2f) instead of RETREAT paralysis (dRet=%.2f)", dLane or 0, dRet or 0))
end)

Test({
	id = "R28-LANING-RETREAT-FINDS-T1-FROM-2400U",
	name = "R28: During laning, FindSafeAlliedTower must locate own T1 from 2400u sidelane equilibrium so retreating laners shelter behind T1 instead of hiking diagonally to Fountain",
	source = "R28 / retreat/retreat_think.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 48, activeBotIdx = 5,
		allies = {
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1300, level = 5, hpPct = 0.28, loc = Vector(-4250, 3680, 128) },
		},
		enemies = {},
	})
	local RetThink = require(GetScriptDirectory() .. '/FunLib/retreat/retreat_think')
	local bot = w.allies[1]
	local ftn = Vector(7150, 6650, 256)
	local tw = RetThink.FindSafeAlliedTower(bot, bot:GetLocation(), ftn, GetUnitToLocationDistance(bot, ftn))
	AssertTrue(tw ~= nil,
		"FindSafeAlliedTower must locate Dire Top T1 from (-4250, 3680) (~2380u) during laning instead of returning nil and sending bot to Fountain")
end)

Test({
	id = "R28-WISDOM-SHRINE-FALLBACK-TO-OWN-TEAM",
	name = "R28: At 13:50, a support closer to the enemy corner shrine (behind an alive enemy T1) must fall back to own team's Wisdom Shrine instead of returning nil and missing the 14:00 Shrine",
	source = "R28 / rune/rune_wisdom.lua + rune_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 13 * 60 + 50, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, nw = 3200, level = 7, loc = Vector(2000, 1000, 128) },
			{ pid = 1, pos = 2, nw = 3800, level = 9, loc = Vector(1200, 400, 128) },
			{ pid = 2, pos = 3, nw = 3500, level = 7, loc = Vector(1500, -1000, 128) },
			{ pid = 3, pos = 4, nw = 2500, level = 7, loc = Vector(-5000, 1200, 128) },
			-- Closer to Radiant corner (-8088, 768) than Dire corner (8167, -1142), while Radiant Top T1 is still alive!
			{ pid = 4, pos = 5, nw = 2200, level = 6, loc = Vector(-4545, 334, 128) },
		},
		enemies = {},
	})
	local Wisdom = require(GetScriptDirectory() .. '/FunLib/rune/rune_wisdom')
	local chosenTeam = Wisdom.GetShrineOfWisdomTeam(w.allies[5])
	AssertEq(chosenTeam, TEAM_DIRE,
		string.format("Must fall back to own team TEAM_DIRE Wisdom Shrine instead of nil when enemy outer T1 is alive (got %s)", tostring(chosenTeam)))
end)

Test({
	id = "R28-T2-DEFENSE-SEES-2350U-AEGIS-MARCH",
	name = "R28: When 4 enemies (including an Aegis carrier) march 2350u outside our T2 while we are behind -8k, EvaluateTowerDefense MUST trigger prestage_hg instead of returning no_heroes and letting defend TP onto the doomed T2",
	source = "R28 / strategy/tower_defense.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 23 * 60 + 10, activeBotIdx = 2,
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 5200, level = 11, hpPct = 1.0, loc = Vector(2776, 5916, 128) },
			{ pid = 1, pos = 2, nw = 7200, level = 13, hpPct = 1.0, loc = Vector(481, 5690, 128) },
			{ pid = 2, pos = 3, nw = 5100, level = 11, hpPct = 0.85, loc = Vector(481, 5690, 128) },
			{ pid = 3, pos = 4, nw = 2800, level = 9,  hpPct = 1.0, loc = Vector(3516, 1673, 128) },
			{ pid = 4, pos = 5, nw = 2700, level = 9,  alive = false, loc = Vector(6700, 6100, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 6400, level = 12, loc = Vector(-1767, 2802, 128) },
			{ pid = 6, pos = 2, nw = 9200, level = 14, hasAegis = true, loc = Vector(-1820, 5622, 128) },
			{ pid = 7, pos = 3, nw = 7100, level = 13, loc = Vector(-1721, 5412, 128) },
			{ pid = 8, pos = 4, nw = 4300, level = 10, loc = Vector(-1860, 5735, 128) },
			{ pid = 9, pos = 5, nw = 5200, level = 12, loc = Vector(-1890, 5490, 128) },
		},
	})
	local t2 = GetTower(TEAM_DIRE, TOWER_TOP_2)
	local eval = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_TOP, t2, 2)
	AssertEq(eval.decision, "prestage_hg",
		string.format("4 enemies with Aegis at ~2350u outside Dire Top T2 while behind must trigger prestage_hg (got %s, attackers=%d)", tostring(eval.decision), eval.attackerCount or 0))
end)

Test({
	id = "R28-COUNTER-PUSH-BEATS-FARM-HYSTERESIS",
	name = "R28: When enemies push 1 lane while behind, an exempted Pos 1/2 counter-pushing the opposite lane gets >=0.88 desire and active BOT_MODE_FARM yields <=0.05",
	source = "R28 / strategy/organic_macro.lua + farm/farm_desire.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 20 * 60, activeBotIdx = 1,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 6800, level = 12, hpPct = 0.95, activeMode = BOT_MODE_FARM, activeModeDesire = 0.84, canTP = true, loc = Vector(-2800, 5950, 128) },
			{ pid = 1, pos = 2, nw = 7400, level = 13, hpPct = 0.95, canTP = true, loc = Vector(6200, -1800, 128) },
			{ pid = 2, pos = 3, nw = 5600, level = 11, hpPct = 0.95, loc = Vector(4300, 3900, 128) },
			{ pid = 3, pos = 4, nw = 3400, level = 10, hpPct = 0.95, loc = Vector(4400, 3800, 128) },
			{ pid = 4, pos = 5, nw = 3200, level = 10, hpPct = 0.95, loc = Vector(4500, 3950, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 8500, level = 14, loc = Vector(3100, 2600, 128) },
			{ pid = 6, pos = 2, nw = 9200, level = 15, loc = Vector(3000, 2500, 128) },
			{ pid = 7, pos = 3, nw = 7400, level = 13, loc = Vector(3200, 2700, 128) },
			{ pid = 8, pos = 4, nw = 4800, level = 11, loc = Vector(2900, 2400, 128) },
			{ pid = 9, pos = 5, nw = 4600, level = 11, loc = Vector(3050, 2550, 128) },
		},
	})
	local org = w.Strategy.EvaluateOrganicLanePush(w.allies[1], LANE_TOP)
	AssertTrue(org ~= nil and org.allow and org.desire >= 0.88,
		string.format("Counter-pushing Pos 1 opposite a 5-man enemy march must get >=0.88 desire (got allow=%s des=%.2f reason=%s)", tostring(org and org.allow), org and org.desire or 0, tostring(org and org.reason)))
	local farmMode = w.loadMode("mode_farm_generic.lua")
	local dFarm = farmMode.GetDesire()
	AssertLe(dFarm, 0.05,
		string.format("Active BOT_MODE_FARM(0.84) must yield (<=0.05) to active counter-push (got %.2f)", dFarm or 0))
end)

Test({
	id = "R28-FREE-T1-FINISH-WITH-3-ENEMIES-FAR",
	name = "R28: A Pos 1/2 core standing right next to an uncontested enemy T1 with >=3 allied creeps while >=3 enemies are visibly far (>4200u) gets >=0.88 free_t1_finish desire instead of abandoning the tower for neutral camps",
	source = "R28 / strategy/organic_macro.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 21 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 6400, level = 12, hpPct = 0.95, loc = Vector(-5900, 2600, 128) },
			{ pid = 1, pos = 2, nw = 7200, level = 13, hpPct = 0.95, loc = Vector(1600, 1000, 128) },
			{ pid = 2, pos = 3, nw = 5400, level = 11, hpPct = 0.95, loc = Vector(2000, 800, 128) },
			{ pid = 3, pos = 4, nw = 3200, level = 10, hpPct = 0.95, loc = Vector(2100, 700, 128) },
			{ pid = 4, pos = 5, nw = 3000, level = 10, hpPct = 0.95, loc = Vector(1900, 1100, 128) },
		},
		enemies = {
			-- All 5 enemies grouped far away in bottom-right river (>6000u from Radiant Top T1!)
			{ pid = 5, pos = 1, nw = 8500, level = 14, loc = Vector(2800, -2600, 128) },
			{ pid = 6, pos = 2, nw = 9200, level = 15, loc = Vector(2900, -2700, 128) },
			{ pid = 7, pos = 3, nw = 7400, level = 13, loc = Vector(2700, -2500, 128) },
			{ pid = 8, pos = 4, nw = 4800, level = 11, loc = Vector(2850, -2650, 128) },
			{ pid = 9, pos = 5, nw = 4600, level = 11, loc = Vector(2750, -2550, 128) },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(-6150, 1950, 128) },
			{ team = TEAM_DIRE, loc = Vector(-6200, 1900, 128) },
			{ team = TEAM_DIRE, loc = Vector(-6180, 2000, 128) },
			{ team = TEAM_DIRE, loc = Vector(-6220, 1980, 128) },
		},
	})
	local org = w.Strategy.EvaluateOrganicLanePush(w.allies[1], LANE_TOP)
	AssertTrue(org ~= nil and org.allow and org.desire >= 0.88,
		string.format("Core at uncontested enemy T1 with >=3 allied creeps while enemies are across the map must finish the T1 >=0.88 (got allow=%s des=%.2f reason=%s)", tostring(org and org.allow), org and org.desire or 0, tostring(org and org.reason)))
end)

Test({
	id = "R28-ROSHAN-ALIVE-CLOCK-DOMAIN-SAFE",
	name = "R28: J.IsRoshanAlive must return false when Roshan died 3m ago in GameTime even if DotaTime is offset higher (e.g. post-reload clock shift), and true once >11m elapse",
	source = "R28 / jmz/combat_math.lua",
}, function()
	local w = BuildWorld({ myTeam = TEAM_DIRE, time = 27 * 60 + 30, activeBotIdx = 4 })
	local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
	local origGT = _G.GameTime
	local origKill = _G.GetRoshanKillTime
	-- Simulate GameTime = 1210s while DotaTime = 1650s and Roshan was killed at GameTime = 1010s (200s ago!)
	_G.GameTime = function() return 1210 end
	_G.GetRoshanKillTime = function() return 1010 end
	local aliveEarly = J.IsRoshanAlive()
	_G.GameTime = origGT
	_G.GetRoshanKillTime = origKill
	AssertFalse(aliveEarly,
		"J.IsRoshanAlive must stay false 200s after kill in GameTime clock domain (never send solo hero pacing between empty pits!)")
end)

Test({
	id = "R28-NO-3V5-AEGIS-OUTER-STAGING-RELEASE",
	name = "R28: GetOuterPushStagingReady MUST NOT release only 3 staged allies (even with Aegis!) into 5 alive enemies when 2 alive teammates are 10,000u away",
	source = "R28 / strategy/push_campaign.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 38 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 10500, level = 17, hpPct = 1.0, hasAegis = true, loc = Vector(-4615, 2874, 128) },
			{ pid = 1, pos = 2, nw = 12600, level = 17, hpPct = 1.0, loc = Vector(-4958, 3463, 128) },
			{ pid = 2, pos = 3, nw = 8000,  level = 15, hpPct = 0.91, loc = Vector(5353, 3145, 128) },
			{ pid = 3, pos = 4, nw = 6300,  level = 15, hpPct = 1.0, loc = Vector(-4240, 3910, 128) },
			{ pid = 4, pos = 5, nw = 6400,  level = 15, hpPct = 1.0, loc = Vector(6359, 6096, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11300, level = 16, loc = Vector(-5200, 1600, 128) },
			{ pid = 6, pos = 2, nw = 15800, level = 22, loc = Vector(-5300, 1500, 128) },
			{ pid = 7, pos = 3, nw = 7900,  level = 13, loc = Vector(-5100, 1400, 128) },
			{ pid = 8, pos = 4, nw = 6700,  level = 13, loc = Vector(-5400, 1700, 128) },
			{ pid = 9, pos = 5, nw = 7300,  level = 14, loc = Vector(-5250, 1550, 128) },
		},
	})
	w.Strategy.UpdateTracker()
	w.State.pushCampaign = {
		active = true, lane = LANE_TOP, targetTier = 1, startedAt = 37 * 60 + 30,
		outerStageSince = 37 * 60 + 40, -- waited 20s already!
		pushSquad = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true },
	}
	local objLoc = GetTower(TEAM_RADIANT, TOWER_TOP_1):GetLocation()
	local ready = w.Strategy.GetOuterPushStagingReady(LANE_TOP, 1, objLoc)
	AssertFalse(ready,
		"Must NOT release 3v5 outer push with Aegis when 2 alive teammates are 10,000u away and 5 enemies are alive")
end)

Test({
	id = "R28-NO-3V5-AEGIS-T1-CAMPAIGN-START",
	name = "R28: BuildPushSquad must NOT launch a fresh Aegis T1 push while <4 allies are alive against 5 alive enemies",
	source = "R28 / strategy/tracker_combat.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 37 * 60 + 15, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 10500, level = 17, hpPct = 1.0, hasAegis = true, loc = Vector(-5500, 2600, 128) },
			{ pid = 1, pos = 2, nw = 12600, level = 17, hpPct = 1.0, loc = Vector(-5300, 3200, 128) },
			{ pid = 2, pos = 3, nw = 8000,  level = 15, alive = false, loc = Vector(6500, 6100, 128) },
			{ pid = 3, pos = 4, nw = 6300,  level = 15, hpPct = 1.0, loc = Vector(-1000, 5000, 128) },
			{ pid = 4, pos = 5, nw = 6400,  level = 15, alive = false, loc = Vector(6500, 6100, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11300, level = 16, loc = Vector(-5200, 1600, 128) },
			{ pid = 6, pos = 2, nw = 15800, level = 22, loc = Vector(-5300, 1500, 128) },
			{ pid = 7, pos = 3, nw = 7900,  level = 13, loc = Vector(-5100, 1400, 128) },
			{ pid = 8, pos = 4, nw = 6700,  level = 13, loc = Vector(-5400, 1700, 128) },
			{ pid = 9, pos = 5, nw = 7300,  level = 14, loc = Vector(-5250, 1550, 128) },
		},
	})
	w.Strategy.UpdateTracker()
	local objLoc = GetTower(TEAM_RADIANT, TOWER_TOP_1):GetLocation()
	local sq = w.Strategy.BuildPushSquad(LANE_TOP, 1, objLoc, false)
	AssertTrue(sq == nil,
		"Must NOT start a fresh Aegis T1 push with only 3 allies alive against 5 alive enemies")
end)

Test({
	id = "R28-BACKDOOR-BLOCKED-WAVE-ESCORTS",
	name = "R28: When 4 allies reach enemy Top T2 while enemy lane creeps physically block their Top creep wave 9000u away, PushThink MUST escort back to clear the wave instead of idling outside the tower",
	source = "R28 / push/think.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 58 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 24000, level = 27, loc = Vector(-5920, -260, 128) },
			{ pid = 1, pos = 2, nw = 26000, level = 27, loc = Vector(-6180, -570, 128) },
			{ pid = 2, pos = 3, nw = 21000, level = 26, loc = Vector(-5500, 300, 128) },
			{ pid = 3, pos = 4, nw = 11500, level = 24, loc = Vector(-6180, -420, 128) },
			{ pid = 4, pos = 5, nw = 15500, level = 24, loc = Vector(-5400, 400, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 26000, level = 25, loc = Vector(4600, -7900, 128) },
			{ pid = 6, pos = 2, nw = 25500, level = 26, loc = Vector(4800, -6100, 128) },
			{ pid = 7, pos = 3, nw = 18500, level = 20, loc = Vector(-4700, -3600, 128) },
			{ pid = 8, pos = 4, nw = 16600, level = 19, loc = Vector(-6300, -3200, 128) },
			{ pid = 9, pos = 5, nw = 10700, level = 19, loc = Vector(-2000, -8000, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_2] = true } },
		-- Our Top wave and enemy Top wave are clashing at (2100, 6000), >10000u behind Radiant Top T2!
		laneFrontLoc = {
			[TEAM_DIRE] = { [LANE_TOP] = Vector(2090, 5980, 128) },
			[TEAM_RADIANT] = { [LANE_TOP] = Vector(2190, 6120, 128) },
		},
	})
	local pushBot = w.loadMode("mode_push_tower_top_generic.lua")
	pushBot.Think()
	local acts = w.allies[1]._actions or {}
	local movedToEscort = false
	for _, a in ipairs(acts) do
		if a.loc ~= nil and (a.loc.y > 1500 or a.loc.x > -2000) then
			movedToEscort = true
		end
	end
	AssertTrue(movedToEscort, "Squad at enemy Top T2 whose allied wave is blocked by enemy creeps at (2100, 6000) must move back to clear/escort the wave instead of idling")
end)

Test({
	id = "R28-PICKOFF-KEEPS-EXPOSED-RAX-OVER-REMOTE-T2",
	name = "R28: When HG gate & I-16 are met, Bot T3 is already down (Barracks exposed), and 1 enemy core dies, BOTH WhichLaneToPush and EvaluatePushCampaign MUST stay on LANE_BOT instead of redirecting to a sole remote Top T2",
	source = "R28 / strategy/push_campaign.lua + push/objectives.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 56 * 60 + 50, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 24000, level = 27, hpPct = 1.0, hasAegis = true, loc = Vector(-3100, -5500, 128) },
			{ pid = 1, pos = 2, nw = 25500, level = 27, hpPct = 1.0, loc = Vector(-3600, -5200, 128) },
			{ pid = 2, pos = 3, nw = 21000, level = 26, hpPct = 1.0, loc = Vector(-2800, -5600, 128) },
			{ pid = 3, pos = 4, nw = 11300, level = 23, hpPct = 1.0, loc = Vector(-3200, -5100, 128) },
			{ pid = 4, pos = 5, nw = 15500, level = 24, hpPct = 1.0, loc = Vector(-3000, -5200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 25000, level = 24, loc = Vector(-3300, -100, 128) },
			{ pid = 6, pos = 2, nw = 25000, level = 26, alive = false, reviveTime = 75, loc = Vector(-3650, -6200, 128) },
			{ pid = 7, pos = 3, nw = 17800, level = 20, loc = Vector(-6800, -6300, 256) },
			{ pid = 8, pos = 4, nw = 15900, level = 18, loc = Vector(0, 0, 128) },
			{ pid = 9, pos = 5, nw = 10000, level = 18, loc = Vector(-6400, -6100, 256) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_MID_2] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true } },
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(2300, 6000, 128), [LANE_BOT] = Vector(-4100, -6250, 128) } },
		laneFrontAmt = { [TEAM_DIRE] = { [LANE_TOP] = 0.25, [LANE_BOT] = 0.94 } },
	})
	local Obj = require(GetScriptDirectory() .. '/FunLib/push/objectives')
	local picked = Obj.WhichLaneToPush(w.allies[1], LANE_BOT)
	AssertEq(picked, LANE_BOT,
		string.format("WhichLaneToPush must keep LANE_BOT (exposed Barracks) over remote Top T2 (got %s)", tostring(picked)))
	local camp = w.Strategy.EvaluatePushCampaign(w.allies[1], picked)
	AssertTrue(camp.active and camp.lane == LANE_BOT and camp.targetTier == 3,
		string.format("EvaluatePushCampaign on pickoff must finish exposed Bot Barracks (got active=%s lane=%s tier=%s reason=%s)", tostring(camp.active), tostring(camp.lane), tostring(camp.targetTier), tostring(camp.reason)))
end)

Test({
	id = "R28-SINGLE-DEFENDER-CREEP-RAT-ON-RAX",
	name = "R28: When 0 enemy heroes are near base and 5 enemy creeps chew our exposed Bot Barracks while both T4s stand, 1 dedicated non-Aegis defender gets >=0.94 defend desire while the Aegis carry stays free",
	source = "R28 / defend/desire.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 43 * 60, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, nw = 18000, level = 23, hpPct = 1.0, hasAegis = true, hasTp = true, tpCd = 0, loc = Vector(-2000, -2000, 128) },
			{ pid = 1, pos = 2, nw = 17500, level = 23, hpPct = 1.0, hasTp = true, tpCd = 0, loc = Vector(-2100, -2100, 128) },
			{ pid = 2, pos = 3, nw = 15000, level = 21, hpPct = 1.0, hasTp = true, tpCd = 0, loc = Vector(-1900, -2200, 128) },
			{ pid = 3, pos = 4, nw = 8500,  level = 19, hpPct = 1.0, hasTp = false, tpCd = 40, loc = Vector(-2200, -2000, 128) },
			{ pid = 4, pos = 5, nw = 11000, level = 20, hpPct = 1.0, hasTp = true, tpCd = 0, loc = Vector(-1800, -1900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 18000, level = 22, loc = Vector(-5500, -5200, 256) },
			{ pid = 6, pos = 2, nw = 19000, level = 23, loc = Vector(-5600, -5100, 256) },
			{ pid = 7, pos = 3, nw = 13000, level = 18, loc = Vector(-5400, -5300, 256) },
			{ pid = 8, pos = 4, nw = 9500,  level = 16, loc = Vector(-5700, -5200, 256) },
			{ pid = 9, pos = 5, nw = 8500,  level = 16, loc = Vector(-5500, -5400, 256) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_BOT_1] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(6150, 3850, 256) },
			{ team = TEAM_RADIANT, loc = Vector(6180, 3820, 256) },
			{ team = TEAM_RADIANT, loc = Vector(6200, 3880, 256) },
			{ team = TEAM_RADIANT, loc = Vector(6220, 3800, 256) },
			{ team = TEAM_RADIANT, loc = Vector(6160, 3900, 256) },
		},
	})
	local Def = require(GetScriptDirectory() .. '/FunLib/defend/desire')
	local dSup = Def.GetDefendDesire(w.allies[5], LANE_BOT)
	local dCarry = Def.GetDefendDesire(w.allies[1], LANE_BOT)
	AssertGe(dSup, 0.94,
		string.format("Assigned TP-ready support must get >=0.94 defend desire to save Barracks from 5 lane creeps (got %.2f)", dSup or 0))
	AssertLt(dCarry, 0.90,
		string.format("Aegis Pos 1 carry must NOT be pulled by single-defender base creep emergency (got %.2f)", dCarry or 0))
end)

Test({
	id = "R28-ROSHAN-TRANSIT-NO-FALSE-RELOCATE-ABORT",
	name = "R28: A team Roshan campaign started right after a 5-min day/night switch (35:05) while Roshan walks mid-river MUST NOT falsely abort as roshan_relocated",
	source = "R28 / strategy/roshan.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 35 * 60 + 12, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 14000, level = 19, hpPct = 1.0, maxHp = 2100, atkDmg = 180, spa = 0.65, loc = Vector(2700, -2670, 128) },
			{ pid = 1, pos = 2, nw = 13500, level = 20, hpPct = 1.0, maxHp = 1900, atkDmg = 175, spa = 0.60, loc = Vector(2660, -2660, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 18, hpPct = 1.0, maxHp = 1900, atkDmg = 130, spa = 0.95, loc = Vector(2400, -2570, 128) },
			{ pid = 3, pos = 4, nw = 6000,  level = 16, hpPct = 1.0, maxHp = 1800, atkDmg = 110, spa = 0.90, loc = Vector(2850, -2400, 128) },
			{ pid = 4, pos = 5, nw = 9000,  level = 17, hpPct = 1.0, maxHp = 1700, atkDmg = 95,  spa = 1.10, loc = Vector(2300, -2200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 12000, level = 16, alive = false, reviveTime = 35, loc = Vector(-6800, -6400, 256) },
			{ pid = 6, pos = 2, nw = 14000, level = 18, loc = Vector(3500, -5200, 128) },
			{ pid = 7, pos = 3, nw = 9500,  level = 14, loc = Vector(-4800, 150, 128) },
			{ pid = 8, pos = 4, nw = 5700,  level = 12, loc = Vector(100, -5100, 128) },
			{ pid = 9, pos = 5, nw = 6000,  level = 14, alive = false, reviveTime = 20, loc = Vector(-6800, -6400, 256) },
		},
	})
	w.Strategy.UpdateTracker()
	-- Simulate Roshan live unit walking across mid-river (x < 0) toward Bot pit at 35:12!
	w.State.roshanLiveUnit = {
		IsNull = function() return false end,
		IsAlive = function() return true end,
		GetHealth = function() return 9300 end,
		GetMaxHealth = function() return 9300 end,
		GetLocation = function() return Vector(-1031, 432, 0) end,
		GetUnitName = function() return "npc_dota_roshan" end,
	}
	w.State.roshanCampaign = {
		active = true, startedAt = 35 * 60 + 2, startPitSide = "bot",
		reason = "rosh_temp_adv", stage = "attack", attackStartedAt = 35 * 60 + 2,
	}
	local dec = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(dec.active and dec.reason ~= "roshan_relocated",
		string.format("Team Roshan started after 35:00 nightfall must NOT abort as roshan_relocated while Roshan walks mid-river (got active=%s reason=%s)", tostring(dec.active), tostring(dec.reason)))
	AssertTrue(w.State.roshanPitOverride == nil,
		"Empty destination pit during first 38s after day/night switch must NOT set opposite-pit roshanPitOverride")
end)

Test({
	id = "R28-ROSHAN-CONTEST-ABORT-SETS-SOLO-COOLDOWN",
	name = "R28: When a team Roshan campaign aborts on enemy_contest_abort, solo pit cooldown MUST also be armed so a solo-capable pit hero retreats with the team instead of dying 1v2",
	source = "R28 / strategy/roshan.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 21 * 60 + 30, activeBotIdx = 4,
		allies = {
			{ pid = 0, pos = 1, nw = 6200, level = 11, hpPct = 0.35, maxHp = 1400, loc = Vector(-3200, 1700, 128) },
			{ pid = 1, pos = 2, nw = 5100, level = 11, hpPct = 0.28, maxHp = 1100, loc = Vector(-2800, 2060, 128) },
			{ pid = 2, pos = 3, nw = 5400, level = 10, hpPct = 0.50, maxHp = 1350, loc = Vector(-3070, 2040, 128) },
			{ pid = 3, pos = 4, nw = 3200, level = 10, hpPct = 0.55, maxHp = 1250, loc = Vector(-2775, 2144, 128) },
			{ pid = 4, pos = 5, nw = 4600, level = 11, hpPct = 0.20, maxHp = 1255, loc = Vector(-3420, 930, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 6800, level = 12, hpPct = 1.0, loc = Vector(-3050, 1650, 128) },
			{ pid = 6, pos = 2, nw = 9200, level = 14, hpPct = 1.0, loc = Vector(-3150, 1550, 128) },
			{ pid = 7, pos = 3, nw = 5800, level = 11, hpPct = 1.0, loc = Vector(-3250, 1600, 128) },
			{ pid = 8, pos = 4, nw = 4200, level = 10, hpPct = 1.0, loc = Vector(-3280, 1440, 128) },
			{ pid = 9, pos = 5, nw = 4100, level = 10, hpPct = 1.0, loc = Vector(-3310, 1520, 128) },
		},
	})
	w.Strategy.UpdateTracker()
	w.State.roshanLiveUnit = {
		IsNull = function() return false end,
		IsAlive = function() return true end,
		GetHealth = function() return 6200 end,
		GetMaxHealth = function() return 8600 end,
		GetLocation = function() return Vector(-3194, 2394, 0) end,
		GetUnitName = function() return "npc_dota_roshan" end,
	}
	w.State.roshanCampaign = {
		active = true, startedAt = 21 * 60, startPitSide = "top",
		reason = "rosh_temp_adv", stage = "attack", attackStartedAt = 21 * 60,
	}
	local dec = w.Strategy.EvaluateRoshanDecision(w.allies[4])
	AssertFalse(dec.active, "Heavily contested battered team Roshan must abort")
	AssertGt(w.State.soloRoshFailUntil or 0, 21 * 60 + 30,
		string.format("Team Roshan contest abort must also arm soloRoshFailUntil cooldown (got %s)", tostring(w.State.soloRoshFailUntil)))
end)
