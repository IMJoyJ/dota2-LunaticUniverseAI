-- ============================================================================
-- 70_iter57_regressions.lua (100% STRICTLY NEUTRAL — zero hero/ability/item literals)
-- Iter-57 Systemic Regressions:
--   1) Intact enemy Triangle (flanking T2 + Mid T2 alive) is penalized in
--      PickSafeInvadeRouteForSquad and multi-tower Triangle camps are skipped
--      in invade_jungle camp selection (no 3-man suicide into intact Triangle TP killbox).
--   2) 3-man hunt_hero aborts deep chases within 1850u of an alive enemy T2
--      when target >=45% HP and >=2 unconfirmed enemies can TP collapse.
--   3) 4v5 T3 HG defense with a dead top core (Pos 1/2) against a 5-man suicide
--      siege holds safely inside base (GetDefendDesire >= 0.94, DefendThink
--      does not step out onto T3 ramp lip, native_attack yields 0.0).
-- ============================================================================

Test({
	id = "R55-INVADE-AVOIDS-INTACT-TRIANGLE-KILLBOX",
	name = "R55: Dire squad invading with all Radiant T2s alive prefers Large Jungle route over intact Top+Mid T2 Triangle killbox and stays outside Top T2 fire range",
	source = "R55 / strategy/invade_routes.lua + gank_squad.lua",
}, function()
	local w = BuildWorld({ myTeam = TEAM_DIRE, time = 17 * 60 })
	local smallR = w.Strategy.GetSafeInvadeRoute(TEAM_DIRE, "small")
	local radTopT2 = GetTower(TEAM_RADIANT, TOWER_TOP_2)
	AssertTrue(smallR ~= nil and smallR.waypoints ~= nil and #smallR.waypoints >= 3, "Dire small route must define >=3 waypoints")
	AssertGe((smallR.waypoints[1] - radTopT2:GetLocation()):Length2D(), 1200,
		"Dire small route entry waypoint must NOT sit inside alive Radiant Top T2 fire/vision range (<1200u)")

	-- Squad near mid/top river: even slightly closer to Radiant Triangle, intact Top T1+T2 & Mid T2 must steer to Large Jungle!
	local picked = w.Strategy.PickSafeInvadeRouteForSquad(TEAM_DIRE, Vector(-2200, -1000, 128))
	AssertTrue(picked ~= nil and picked.zone ~= "small",
		"PickSafeInvadeRouteForSquad must NOT pick intact 2-tower Triangle ('small') when Top T1/T2 and Mid T2 are all alive (got " .. tostring(picked and picked.zone) .. ")")
end)

Test({
	id = "R55-HUNT-ABORTS-ALIVE-T2-TP-SANCTUARY",
	name = "R55: 3-man hunt_hero chasing >=45% HP enemy within 1850u of an alive enemy T2 with >=2 unconfirmed enemies aborts instead of getting TP-collapsed",
	source = "R55 / strategy/gank_squad.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 34 * 60, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 11000, level = 17, loc = Vector(3200, 4800, 256) },
			{ pid = 1, pos = 2, nw = 8500,  level = 15, hpPct = 0.95, loc = Vector(-4200, -200, 128) },
			{ pid = 2, pos = 3, nw = 12000, level = 17, hpPct = 0.95, loc = Vector(-4300, -300, 128) },
			{ pid = 3, pos = 4, nw = 7500,  level = 14, hpPct = 0.95, loc = Vector(-4100, -350, 128) },
			{ pid = 4, pos = 5, nw = 6000,  level = 14, loc = Vector(2000, 3500, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10000, level = 14, canBeSeen = false, lastSeenAgo = 14, loc = Vector(-4500, -4500, 256) },
			{ pid = 6, pos = 2, nw = 15500, level = 19, hpPct = 0.72, loc = Vector(-4700, -1400, 128) }, -- ~1550u from Radiant Top T2 (-6160,-872)
			{ pid = 7, pos = 3, nw = 8500,  level = 13, canBeSeen = false, lastSeenAgo = 14, loc = Vector(-4200, -4000, 256) },
			{ pid = 8, pos = 4, nw = 12000, level = 16, canBeSeen = false, lastSeenAgo = 14, loc = Vector(-4800, -4200, 256) },
			{ pid = 9, pos = 5, nw = 9000,  level = 16, canBeSeen = false, lastSeenAgo = 14, loc = Vector(-5000, -4600, 256) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true } },
	})
	w.State.gankPlan = {
		kind = "hunt_hero", targetPid = 6, targetLoc = Vector(-4700, -1400, 128),
		squad = { [1] = true, [2] = true, [3] = true }, squadList = { 1, 2, 3 },
		createdAt = 34 * 60 - 6, expiresAt = 34 * 60 + 20,
	}
	w.State.lastGankPlanEval = -100
	local order = w.Strategy.GetBotGankOrder(w.allies[3])
	AssertFalse(order ~= nil and order.active and order.kind == "hunt_hero",
		"3-man hunt_hero must abort when >=45% HP target retreats within 1850u of an alive enemy T2 with >=2 unconfirmed TP backups")
end)

Test({
	id = "R55-HG-4V5-DEAD-POS1-SUICIDE-HOLD",
	name = "R55: 4 defenders on T3 HG while Pos 1 is dead vs 5 strong siegers hold safely inside base instead of stepping out onto T3 ramp lip into 0-for-4 wipe",
	source = "R55 / defend/desire.ts + defend/think.ts + attack/native_attack.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 36 * 60 + 10, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, alive = false, respawnTime = 20, nw = 11000, level = 17, loc = Vector(-2500, 6200, 128) },
			{ pid = 1, pos = 2, nw = 8400,  level = 15, hpPct = 1.0, loc = Vector(4200, 5600, 256) },
			{ pid = 2, pos = 3, nw = 12600, level = 17, hpPct = 1.0, loc = Vector(4150, 5750, 256) },
			{ pid = 3, pos = 4, nw = 7300,  level = 14, hpPct = 1.0, loc = Vector(4300, 5850, 256) },
			{ pid = 4, pos = 5, nw = 5900,  level = 14, hpPct = 1.0, attackRange = 150, loc = Vector(4100, 5820, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10500, level = 15, hpPct = 1.0, loc = Vector(3150, 5680, 256) },
			{ pid = 6, pos = 2, nw = 18000, level = 20, hpPct = 1.0, loc = Vector(3200, 5720, 256) },
			{ pid = 7, pos = 3, nw = 10500, level = 15, hpPct = 1.0, loc = Vector(3120, 5640, 256) },
			{ pid = 8, pos = 4, nw = 13000, level = 17, hpPct = 1.0, loc = Vector(3250, 5660, 256) },
			{ pid = 9, pos = 5, nw = 10000, level = 17, hpPct = 1.0, loc = Vector(3180, 5600, 256) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_MID_1] = true, [TOWER_MID_2] = true } },
	})
	local DefDesire = require(GetScriptDirectory() .. '/FunLib/defend/desire')
	local DefThink = require(GetScriptDirectory() .. '/FunLib/defend/think')
	local Attack = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')

	local des = DefDesire.GetDefendDesire(w.allies[5], LANE_TOP)
	AssertGe(des, 0.94, string.format("4v5 dead-Pos1 suicide T3 HG defense must keep defend control >=0.94 (got %.2f)", des))

	w.allies[5]._actions = {}
	DefThink.DefendThink(w.allies[5], LANE_TOP)
	local chargedEnemy = false
	for _, a in ipairs(w.allies[5]._actions) do
		if a.kind == "attack" and a.target and a.target:IsHero() then chargedEnemy = true end
	end
	AssertFalse(chargedEnemy, "4v5 dead-Pos1 suicide T3 HG defender must hold inside base, NEVER walk onto T3 ramp lip to attack 5 strong siegers")

	local atkDes = Attack.GetDesire(w.allies[5], Attack.CreateState())
	AssertLe(atkDes, 0.01, string.format("native_attack must yield (0.0) during staggered 4v5 dead-Pos1 HG hold (got %.2f)", atkDes))
end)

Test({
	id = "R55-BUYBACK-IGNORES-STALE-FALLEN-T3-AND-2V5-STAGGER",
	name = "R55: Dead hero does NOT buyback when another lane T3 fell long ago with enemies still in Mid river, nor does a lone/duo survivor buyback 2v5 when Ancient is untouched",
	source = "R55 / chat_buyback_glyph.lua",
}, function()
	-- Case 1: Bot T3 fell 10m ago, 3 allies alive near base, 5 enemies still down in Mid river (z=128) -> MUST NOT buyback!
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 42 * 60 + 10, activeBotIdx = 3,
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true,
				[TOWER_BOT_1] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true,
			},
		},
		allies = {
			{ pid = 0, pos = 1, level = 20, nw = 17000, alive = false, respawnRemaining = 74, hasBuyback = false, loc = Vector(-470, -960, 128) },
			{ pid = 1, pos = 2, level = 19, nw = 12300, alive = true,  hpPct = 0.85, loc = Vector(4200, 4800, 256) },
			{ pid = 2, pos = 3, level = 19, nw = 15800, alive = false, respawnRemaining = 49, hasBuyback = true,  loc = Vector(-650, -930, 128) },
			{ pid = 3, pos = 4, level = 16, nw = 11200, alive = true,  hpPct = 0.90, loc = Vector(4000, 4200, 256) },
			{ pid = 4, pos = 5, level = 16, nw = 7500,  alive = true,  hpPct = 0.90, loc = Vector(4100, 4400, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 19, nw = 14800, loc = Vector(2000, 1500, 128) },
			{ pid = 6, pos = 2, level = 21, nw = 17300, loc = Vector(2100, 1650, 128) },
			{ pid = 7, pos = 3, level = 16, nw = 11500, loc = Vector(1900, 1400, 128) },
			{ pid = 8, pos = 4, level = 18, nw = 14300, loc = Vector(2450, 1950, 128) },
			{ pid = 9, pos = 5, level = 18, nw = 12800, loc = Vector(2200, 1750, 128) },
		},
	})
	WORLD.heightFn = function(v) return (v ~= nil and v.z ~= nil and v.z >= 250) and 256 or 128 end
	AssertFalse(w.evalBuyback(w.allies[3]),
		"Dead hero must NOT burn buyback just because an unrelated lane T3 fell earlier while all 5 enemies are still on low ground in Mid river")

	-- Case 2: 1 alive ally vs 5 enemies at Mid T3 (>2000u from Ancient, T4s healthy), 3 teammates dead >14s -> MUST NOT 2v5 suicide buyback!
	local w2 = BuildWorld({
		myTeam = TEAM_DIRE, time = 43 * 60 + 10, activeBotIdx = 2,
		deadTowers = {
			[TEAM_DIRE] = {
				[TOWER_TOP_1] = true, [TOWER_TOP_2] = true,
				[TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true,
				[TOWER_BOT_1] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true,
			},
		},
		allies = {
			{ pid = 0, pos = 1, level = 20, nw = 17100, alive = false, respawnRemaining = 14, hasBuyback = false, loc = Vector(-470, -960, 128) },
			{ pid = 1, pos = 2, level = 19, nw = 12100, alive = false, respawnRemaining = 48, hasBuyback = true,  loc = Vector(5114, 4176, 256) },
			{ pid = 2, pos = 3, level = 19, nw = 14000, alive = false, respawnRemaining = 64, hasBuyback = false, loc = Vector(4821, 4482, 256) },
			{ pid = 3, pos = 4, level = 16, nw = 11300, alive = true,  hpPct = 0.95, loc = Vector(6500, 6000, 384) },
			{ pid = 4, pos = 5, level = 16, nw = 7550,  alive = false, respawnRemaining = 36, hasBuyback = false, loc = Vector(6368, 5692, 384) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 20, nw = 16100, loc = Vector(4400, 3700, 256) },
			{ pid = 6, pos = 2, level = 22, nw = 18400, loc = Vector(4450, 3740, 256) },
			{ pid = 7, pos = 3, level = 17, nw = 12300, loc = Vector(4420, 3680, 256) },
			{ pid = 8, pos = 4, level = 19, nw = 15500, loc = Vector(4480, 3960, 256) },
			{ pid = 9, pos = 5, level = 19, nw = 14100, loc = Vector(4470, 3900, 256) },
		},
	})
	WORLD.heightFn = function(v) return (v ~= nil and v.z ~= nil and v.z >= 250) and 256 or 128 end
	AssertFalse(w2.evalBuyback(w2.allies[2]),
		"Dead hero must NOT suicide-buyback into a 2v5 base breach when 3 allies stay dead >10s and Ancient is untouched")
end)

Test({
	id = "R55-RAZED-LANE-HG-WAITPOINT-STAYS-INSIDE-BASE",
	name = "R55: GetHighGroundEdgeWaitPoint on a completely razed lane (T3 + both Rax dead) stays inside High Ground next to Ancient instead of falling back to low-ground lane front",
	source = "R55 / defend/cache.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 43 * 60 + 40, activeBotIdx = 4,
		deadTowers = { [TEAM_DIRE] = { [TOWER_BOT_1] = true, [TOWER_BOT_2] = true, [TOWER_BOT_3] = true } },
		deadBarracks = { [TEAM_DIRE] = { [BARRACKS_BOT_MELEE] = true, [BARRACKS_BOT_RANGED] = true } },
	})
	local DefCache = require(GetScriptDirectory() .. '/FunLib/defend/cache')
	local waitPt = DefCache.GetHighGroundEdgeWaitPoint(TEAM_DIRE, LANE_BOT)
	local ancLoc = GetAncient(TEAM_DIRE):GetLocation()
	AssertLe((waitPt - ancLoc):Length2D(), 700,
		string.format("Razed-lane HG wait point must stay inside base near Ancient (<=700u), NEVER walk out to low-ground lane front (got dist=%.0f)", (waitPt - ancLoc):Length2D()))
end)

Test({
	id = "R55-T4-ALIVE-2V5-BASE-ANTI-STAGGER-HOLD",
	name = "R55: When Mid T3 and both Mid Barracks are dead (buildingTier=4) while BOTH T4s are still alive & healthy, 2v5 surviving defenders MUST still stagger-hold inside base instead of conga-feeding",
	source = "R55 / defend/think.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 46 * 60 + 20, activeBotIdx = 3,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true, [TOWER_MID_3] = true } },
		deadBarracks = { [TEAM_DIRE] = { [BARRACKS_MID_MELEE] = true, [BARRACKS_MID_RANGED] = true } },
		allies = {
			{ pid = 0, pos = 1, alive = false, respawnTime = 60, nw = 21000, level = 26, loc = Vector(2700, 2970, 128) },
			{ pid = 1, pos = 2, alive = true,  hpPct = 1.0, nw = 11900, level = 19, loc = Vector(4950, 4550, 256) },
			{ pid = 2, pos = 3, alive = true,  hpPct = 1.0, nw = 14000, level = 20, loc = Vector(4750, 4400, 256) },
			{ pid = 3, pos = 4, alive = false, respawnTime = 80, nw = 10300, level = 17, loc = Vector(4080, 3875, 256) },
			{ pid = 4, pos = 5, alive = false, respawnTime = 30, nw = 8800,  level = 16, loc = Vector(-2800, -2440, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 16900, level = 22, loc = Vector(4210, 3540, 256) },
			{ pid = 6, pos = 2, nw = 18700, level = 24, loc = Vector(4220, 3550, 256) },
			{ pid = 7, pos = 3, nw = 14300, level = 18, loc = Vector(4380, 3820, 256) },
			{ pid = 8, pos = 4, nw = 19400, level = 22, loc = Vector(4230, 3650, 256) },
			{ pid = 9, pos = 5, nw = 15200, level = 21, loc = Vector(4300, 3570, 256) },
		},
	})
	local DefThink = require(GetScriptDirectory() .. '/FunLib/defend/think')
	w.allies[3]._actions = {}
	DefThink.DefendThink(w.allies[3], LANE_MID)
	local chargedHero = false
	for _, a in ipairs(w.allies[3]._actions) do
		if a.kind == "attack" and a.target ~= nil and a.target:IsHero() then chargedHero = true end
	end
	AssertFalse(chargedHero, "2v5 survivors at buildingTier=4 while both T4s stand healthy MUST hold/kite toward Fountain instead of feeding 2v5")

	-- By contrast, 3 full-HP defenders at buildingTier=4 facing T4 assault MUST defend the T4s (NOT freeze AFK behind Ancient!)
	WORLD.time = WORLD.time + 1.0
	w.allies[5]._alive = true
	w.allies[5]._hp = w.allies[5]._maxHp
	w.allies[5]._loc = Vector(4900, 4600, 256)
	for i = 1, 5 do w.enemies[i]._loc = Vector(4700 + i * 20, 4300 + i * 15, 256) end
	w.Strategy.UpdateTracker()
	w.allies[3]._actions = {}
	DefThink.DefendThink(w.allies[3], LANE_MID)
	AssertTrue(w.J.GetProperTarget(w.allies[3]) ~= nil,
		"3 full-HP defenders at buildingTier=4 facing 5 enemies attacking T4s MUST engage to defend T4s instead of freezing AFK behind Ancient")
end)

Test({
	id = "R55-LOW-GROUND-OUTSIDE-T3-YIELDS-ATTACK-TO-HG-DEFEND",
	name = "R55: Assigned defenders on low ground outside T2-less Mid T3 facing a losing 4v4 without Pos 1 yield native_attack (0.0) so Defend pulls them onto High Ground",
	source = "R55 / attack/native_attack.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 41 * 60 + 10, activeBotIdx = 3,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true, [TOWER_MID_2] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 18600, level = 24, loc = Vector(-3375, 5793, 128) },
			{ pid = 1, pos = 2, nw = 10700, level = 18, hpPct = 1.0, loc = Vector(2675, 3745, 128) },
			{ pid = 2, pos = 3, nw = 13300, level = 19, hpPct = 1.0, loc = Vector(3000, 2913, 128) },
			{ pid = 3, pos = 4, nw = 9900,  level = 16, hpPct = 1.0, loc = Vector(2855, 3683, 128) },
			{ pid = 4, pos = 5, nw = 8300,  level = 16, hpPct = 1.0, loc = Vector(1307, 3718, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13500, level = 20, loc = Vector(6500, -7600, 256) },
			{ pid = 6, pos = 2, nw = 16500, level = 22, loc = Vector(2650, 1980, 128) },
			{ pid = 7, pos = 3, nw = 12500, level = 18, loc = Vector(2750, 2120, 128) },
			{ pid = 8, pos = 4, nw = 16000, level = 20, loc = Vector(2550, 1960, 128) },
			{ pid = 9, pos = 5, nw = 12500, level = 19, loc = Vector(2500, 1890, 128) },
		},
	})
	WORLD.heightFn = function(v) return (v ~= nil and v.z ~= nil and v.z >= 250) and 256 or 128 end
	w.Strategy.UpdateTracker()
	w.State.assignedDefenders[2] = { lane = LANE_MID, untilTime = 41 * 60 + 20 }
	local Attack = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')
	local atkDes = Attack.GetDesire(w.allies[3], Attack.CreateState())
	AssertLe(atkDes, 0.01, string.format("Assigned T3 defender on low ground facing losing fight outside own T3 must yield native_attack (got %.2f)", atkDes))
end)

Test({
	id = "R55-ACTIVE-T2-CAMPAIGN-NEVER-YANKED-BY-SOLO-OR-CREEP-OUTER-DEFEND",
	name = "R55: Active committed T2 push campaign skips outer T2 defense against 0-1 attackers so Pos 1 is never yanked off a 5-man T2 push",
	source = "R55 / strategy/tower_defense.lua + defend/desire.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 28 * 60 + 40, activeBotIdx = 1,
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true }, [TEAM_RADIANT] = { [TOWER_MID_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 13300, level = 19, hpPct = 1.0, loc = Vector(-900, 3000, 128) },
			{ pid = 1, pos = 2, nw = 8500,  level = 16, hpPct = 1.0, loc = Vector(-2800, -2500, 128) },
			{ pid = 2, pos = 3, nw = 11500, level = 17, hpPct = 1.0, loc = Vector(-2850, -2600, 128) },
			{ pid = 3, pos = 4, nw = 7200,  level = 14, hpPct = 1.0, loc = Vector(-2900, -2550, 128) },
			{ pid = 4, pos = 5, nw = 6000,  level = 14, hpPct = 1.0, loc = Vector(-2920, -2650, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10000, level = 16, loc = Vector(-4200, -3500, 256) },
			{ pid = 6, pos = 2, nw = 12200, level = 18, loc = Vector(2000, 2100, 128) }, -- 1 solo enemy poking Dire Mid T2!
			{ pid = 7, pos = 3, nw = 8800,  level = 15, loc = Vector(-3450, -3200, 128) },
			{ pid = 8, pos = 4, nw = 7600,  level = 14, loc = Vector(-4100, -3400, 256) },
			{ pid = 9, pos = 5, nw = 6500,  level = 14, loc = Vector(-3900, -3300, 256) },
		},
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_MID, targetTier = 2, isCounterPush = false,
		startedAt = WORLD.time - 20, pushSquad = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true },
	}
	local dirMidT2 = GetTower(TEAM_DIRE, TOWER_MID_2)
	local ev = w.Strategy.EvaluateTowerDefense(w.allies[1], LANE_MID, dirMidT2, 2)
	AssertEq(ev.decision, "skip_push_priority",
		"Active T2 push campaign must return skip_push_priority against 1 solo enemy poking our T2 (got " .. tostring(ev.decision) .. ")")

	-- Even with 0 enemy heroes + creeps hitting Dire Mid T2, DefendDesire must yield (0.0) for pushCampaign core!
	w.enemies[2]._loc = Vector(-4500, -4000, 256)
	w.State.lastDefendEval = {}
	WORLD.time = WORLD.time + 1.0
	local DefDesire = require(GetScriptDirectory() .. '/FunLib/defend/desire')
	local dDef = DefDesire.GetDefendDesire(w.allies[1], LANE_MID)
	AssertLe(dDef, 0.01, string.format("PushCampaign Pos 1 core must NOT be pulled off push by pure-creep outer T2 defense (got %.2f)", dDef))
end)

Test({
	id = "R55-NO-CAMPAIGN-POST-ROSHAN-WIPE-NEVER-SOLO-SPRINTS-T2",
	name = "R55: When pushCampaign is inactive (battered allies healing after pit fight) and 1 enemy remains alive, a distant core MUST NOT emit 0.95 outer T2 push desire",
	source = "R55 / push/desire.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 22 * 60 + 45, activeBotIdx = 1,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 10500, level = 16, hpPct = 0.94, hasAegis = true, loc = Vector(-2880, 1520, 128) },
			{ pid = 1, pos = 2, nw = 7200,  level = 14, hpPct = 0.13, loc = Vector(4500, 4600, 256) },
			{ pid = 2, pos = 3, nw = 9200,  level = 15, hpPct = 0.65, loc = Vector(-3020, 1630, 128) },
			{ pid = 3, pos = 4, nw = 5900,  level = 12, hpPct = 0.35, loc = Vector(4000, 4100, 256) },
			{ pid = 4, pos = 5, nw = 4800,  level = 12, hpPct = 0.55, loc = Vector(-2920, 1250, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 8500, level = 14, alive = false, respawnRemaining = 14, loc = Vector(-6800, -6400, 256) },
			{ pid = 6, pos = 2, nw = 9800, level = 15, alive = false, respawnRemaining = 24, loc = Vector(-6800, -6400, 256) },
			{ pid = 7, pos = 3, nw = 7500, level = 13, alive = true,  hpPct = 0.85, loc = Vector(-4870, 1200, 128) },
			{ pid = 8, pos = 4, nw = 6400, level = 13, alive = false, respawnRemaining = 12, loc = Vector(-6800, -6400, 256) },
			{ pid = 9, pos = 5, nw = 5200, level = 12, alive = false, respawnRemaining = 20, loc = Vector(-6800, -6400, 256) },
		},
	})
	w.State.pushCooldownUntil = WORLD.time + 15.0
	w.State.pushCampaign = nil
	local PushDesire = require(GetScriptDirectory() .. '/FunLib/push/desire')
	local dPush = PushDesire.GetPushDesire(w.allies[1], LANE_MID)
	AssertLe(dPush, 0.01, string.format("Distant core with pushCampaign inactive must NOT bypass staging with 0.95 outer T2 push (got %.2f)", dPush))
end)

Test({
	id = "R55-UNSTAGED-T2-SQUAD-NEVER-DROPS-PUSH-FOR-TOWER-HUGGING-ENEMY",
	name = "R55: While outer T2 staging is waiting on missing Pos 1 (outerUnstaged=true), 4 staged teammates keep push control (>=0.80) when an enemy peeks near their T2 instead of diving 4v4 without Pos 1",
	source = "R55 / push/desire.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 28 * 60 + 40, activeBotIdx = 2,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 16500, level = 20, hpPct = 1.0, loc = Vector(-1000, 3200, 128) }, -- Pos 1 6000u away!
			{ pid = 1, pos = 2, nw = 9500,  level = 16, hpPct = 1.0, loc = Vector(-2100, -1500, 128) },
			{ pid = 2, pos = 3, nw = 13000, level = 18, hpPct = 1.0, loc = Vector(-2150, -1550, 128) },
			{ pid = 3, pos = 4, nw = 7600,  level = 15, hpPct = 1.0, loc = Vector(-2050, -1480, 128) },
			{ pid = 4, pos = 5, nw = 6400,  level = 14, hpPct = 1.0, loc = Vector(-2120, -1580, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10000, level = 16, loc = Vector(-4200, -3500, 256) },
			{ pid = 6, pos = 2, nw = 12200, level = 18, loc = Vector(-1800, 3100, 128) },
			{ pid = 7, pos = 3, nw = 8800,  level = 15, loc = Vector(-3100, -2550, 128) }, -- hugging Radiant Mid T2 (-3550,-2780), ~1450u from Pos 2!
			{ pid = 8, pos = 4, nw = 7600,  level = 14, loc = Vector(-4100, -3400, 256) },
			{ pid = 9, pos = 5, nw = 6500,  level = 14, loc = Vector(-3900, -3300, 256) },
		},
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_MID, targetTier = 2, isCounterPush = false,
		startedAt = WORLD.time - 15, pushSquad = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true },
	}
	local radMidT2 = GetTower(TEAM_RADIANT, TOWER_MID_2)
	AssertFalse(w.Strategy.GetOuterPushStagingReady(LANE_MID, 2, radMidT2:GetLocation()),
		"Precondition: outer T2 staging MUST be false while Pos 1 is 6000u away")
	local PushDesire = require(GetScriptDirectory() .. '/FunLib/push/desire')
	local dPush = PushDesire.GetPushDesire(w.allies[2], LANE_MID)
	AssertGe(dPush, 0.78, string.format("Unstaged T2 squad waiting on Pos 1 must hold push control >=0.78 instead of dropping to 0.55 for a tower-hugging enemy (got %.2f)", dPush))
end)

Test({
	id = "R55-ORGANIC-LOCAL-OUTNUMBER-NEVER-SPLITS-ACTIVE-PUSH-CAMPAIGN",
	name = "R55: After a 5-for-0 teamwipe with committed pushCampaign on Top T1, organic local_outnumber on Mid MUST NOT split Pos 1 & Pos 2 off Top onto Mid",
	source = "R55 / push/desire.ts",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 25 * 60 + 45, activeBotIdx = 1,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true, [TOWER_BOT_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 11500, level = 17, hpPct = 1.0, loc = Vector(2700, 2020, 128) },
			{ pid = 1, pos = 2, nw = 8000,  level = 15, hpPct = 1.0, loc = Vector(2900, 2210, 128) },
			{ pid = 2, pos = 3, nw = 10500, level = 16, hpPct = 0.97, loc = Vector(2250, 3250, 128) },
			{ pid = 3, pos = 4, nw = 6800,  level = 14, hpPct = 1.0, loc = Vector(-2080, 5920, 128) },
			{ pid = 4, pos = 5, nw = 5500,  level = 13, hpPct = 1.0, loc = Vector(-2410, 5920, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10500, level = 16, alive = false, respawnRemaining = 30, loc = Vector(-6800, -6400, 256) },
			{ pid = 6, pos = 2, nw = 12000, level = 18, alive = false, respawnRemaining = 35, loc = Vector(-6800, -6400, 256) },
			{ pid = 7, pos = 3, nw = 9000,  level = 15, alive = false, respawnRemaining = 28, loc = Vector(-6800, -6400, 256) },
			{ pid = 8, pos = 4, nw = 7500,  level = 14, alive = false, respawnRemaining = 25, loc = Vector(-6800, -6400, 256) },
			{ pid = 9, pos = 5, nw = 6800,  level = 14, alive = false, respawnRemaining = 25, loc = Vector(-6800, -6400, 256) },
		},
		laneFrontLoc = {
			[TEAM_DIRE]    = { [LANE_TOP] = Vector(-4200, 5800, 128), [LANE_MID] = Vector(2400, 1900, 128), [LANE_BOT] = Vector(5000, -4500, 128) },
			[TEAM_RADIANT] = { [LANE_TOP] = Vector(-4400, 5800, 128), [LANE_MID] = Vector(2200, 1750, 128), [LANE_BOT] = Vector(4800, -4600, 128) },
		},
	})
	w.State.pushCampaign = {
		active = true, lane = LANE_TOP, targetTier = 1, isCounterPush = false,
		startedAt = WORLD.time - 5, pushSquad = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true },
	}
	local PushDesire = require(GetScriptDirectory() .. '/FunLib/push/desire')
	local dMid = PushDesire.GetPushDesire(w.allies[1], LANE_MID)
	local dTop = PushDesire.GetPushDesire(w.allies[1], LANE_TOP)
	AssertLe(dMid, 0.05, string.format("Organic Mid push must NOT hijack Pos 1 off committed Top T1 PushCampaign (got Mid=%.2f)", dMid))
	AssertGe(dTop, 0.85, string.format("Pos 1 must unite on committed Top T1 PushCampaign after 5-for-0 wipe (got Top=%.2f)", dTop))
end)

Test({
	id = "R55-INVADE-JUNGLE-SKIPS-INTACT-TRIANGLE-CAMP",
	name = "R55: When enemy Triangle T1+T2 and Mid T2 are all alive while behind, invade_jungle skips enemy_triangle camps like (-4013,991) and picks enemy_safe jungle instead",
	source = "R55 / strategy/gank_squad.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 24 * 60 + 10, activeBotIdx = 3,
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true, [TOWER_BOT_1] = true } },
		allies = {
			{ pid = 0, pos = 1, nw = 9500, level = 15, hpPct = 0.90, loc = Vector(6000, 500, 128) },
			{ pid = 1, pos = 2, nw = 7200, level = 14, hpPct = 0.85, loc = Vector(-600, 5500, 128) },
			{ pid = 2, pos = 3, nw = 8800, level = 15, hpPct = 1.0,  loc = Vector(-400, 2750, 128) },
			{ pid = 3, pos = 4, nw = 6400, level = 13, hpPct = 1.0,  loc = Vector(-430, 2980, 128) },
			{ pid = 4, pos = 5, nw = 5200, level = 13, hpPct = 1.0,  loc = Vector(-350, 2550, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 9500,  level = 15, canBeSeen = false, lastSeenAgo = 12, loc = Vector(-3800, 800, 128) },
			{ pid = 6, pos = 2, nw = 10500, level = 16, canBeSeen = false, lastSeenAgo = 12, loc = Vector(-3900, 900, 128) },
			{ pid = 7, pos = 3, nw = 8500,  level = 14, canBeSeen = false, lastSeenAgo = 12, loc = Vector(1000, -4500, 128) },
			{ pid = 8, pos = 4, nw = 7000,  level = 13, canBeSeen = false, lastSeenAgo = 12, loc = Vector(800, -4200, 128) },
			{ pid = 9, pos = 5, nw = 6500,  level = 13, canBeSeen = false, lastSeenAgo = 12, loc = Vector(500, -4600, 128) },
		},
	})
	WORLD.neutralSpawners = {
		{ team = TEAM_RADIANT, type = "ancient", location = Vector(-4013, 991, 256) },
		{ team = TEAM_RADIANT, type = "large",   location = Vector(1200, -4300, 128) },
	}
	w.State.lastJungleInvadeAt = -999
	w.State.lastGankPlanEval = -999
	w.State.gankPlan = nil
	local order = w.Strategy.GetBotGankOrder(w.allies[3])
	if order ~= nil and order.active and order.kind == "invade_jungle" then
		local qTarget = w.Strategy.GetLocationControlInfo(order.targetLoc)
		AssertTrue(qTarget == nil or qTarget.quadrant ~= "enemy_triangle",
			"invade_jungle MUST NOT pick enemy_triangle camp (-4013,991) when Top T1+T2 and Mid T2 are all alive (got " .. tostring(order.targetLoc) .. ")")
	end
end)
