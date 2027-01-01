-- Suite 55: Iter-41 regressions (Safelane Pos 5 no inner-jungle stack detour after clearing Small Camp, deep enemy-half 1v2 60% HP CS safety)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R39-SAFELANE-POS5-NO-INNER-JUNGLE-STACK-AFTER-EMPTY-SMALL-CAMP",
	name = "Iter41: During laning, after Safelane Pos 5 finishes clearing the pulled Small Camp (empty until :00), Profile B MUST NOT yank Pos 5 1800u deep into inner jungle to stack a medium camp while Pos 1 is left 1v2",
	source = "Iter41 / aba_stack_pull.lua (safeSmallPriorityOnly unconditional for laning safelane Pos 5)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local innerMedLoc = Vector(-2595.5, 3850.1, 310.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 42.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.65, loc = Vector(-6100, 4200, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2100, level = 6, hpPct = 0.90, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1900, level = 5, hpPct = 0.85, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1150, level = 4, hpPct = 0.85, loc = Vector(smallLoc.x + 150, smallLoc.y - 100, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6100, 4200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 4100, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.42 } },
		neutralCreeps = {
			-- Small camp is empty this minute; inner medium camp 1600u away is full!
			{ loc = innerMedLoc, hp = 600, maxHp = 600 },
			{ loc = Vector(innerMedLoc.x + 30, innerMedLoc.y, 310.7), hp = 500, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d, reason = SP.GetDesire(w.allies[5])
	AssertEq(d, 0,
		string.format("Safelane Pos 5 with empty Small Camp MUST return to lane instead of walking to inner jungle camp (got d=%.2f reason=%s)", d or 0, tostring(reason)))
end)

Test({
	id = "R39-DEEP-ENEMY-HALF-1V2-MIDHP-CORE-REFUSES-CONTESTED-CS",
	name = "Iter41: A 60%-HP melee Pos 1 core temporarily 1v2 deep in the enemy half (<=2000u from enemy T1) MUST refuse to step within 600u of two healthy enemies to contest a dying creep",
	source = "Iter41 / laning/native_laning.lua (deepOutnumbered 650u danger radius)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 50, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2400, level = 5, hpPct = 0.59, maxHp = 920, atkDmg = 68, atkRange = 150, loc = Vector(-6180, 2980, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2600, level = 6, hpPct = 0.90, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2300, level = 5, hpPct = 0.85, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1350, level = 4, hpPct = 0.85, loc = Vector(-3910, 4829, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2200, level = 5, loc = Vector(5600, -5800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2600, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2600, level = 5, hpPct = 0.95, maxHp = 1050, atkRange = 150, loc = Vector(-6150, 2500, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1600, level = 5, hpPct = 0.95, maxHp = 850, atkRange = 575, loc = Vector(-6380, 2400, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1400, level = 4, loc = Vector(5500, -6000, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6150, 2700, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 2620, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.56 } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(-6150, 2820, 128), hp = 40, maxHp = 550 },
			{ team = TEAM_DIRE, loc = Vector(-6150, 2900, 128), hp = 420, maxHp = 550 },
		},
	})
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local attacked = false
	w.allies[1].Action_AttackUnit = function() attacked = true end
	NL.Think(w.allies[1], st)
	AssertFalse(attacked, "60%-HP melee Pos 1 1v2 deep in enemy half MUST NOT step within 600u of 2 full-HP enemies to contest a creep")
end)

Test({
	id = "R39-PULL-FARM-SHORT-RANGE-SHEDS-BIG-STACK-AGGRO-PAST-600U",
	name = "Iter41: During pull_farm on a 6-creep double-stacked small camp, a short-range Pos 5 (250u) taking creep aggro with full-HP allied creeps MUST step back past 600u (outside ranged-neutral reach) instead of facetanking 600 damage",
	source = "Iter41 / aba_stack_pull.lua (pull_farm big-stack aggro shed & holdPt standoff)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 28.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.80, loc = Vector(-6100, 4600, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2100, level = 6, hpPct = 0.90, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1900, level = 5, hpPct = 0.85, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.85, atkRange = 250, atkDmg = 55, loc = Vector(smallLoc.x - 180, smallLoc.y + 180, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6100, 4600, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 4550, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.40 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 100, smallLoc.y + 100, 128), hp = 520, maxHp = 550 },
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 120, smallLoc.y + 120, 128), hp = 530, maxHp = 550 },
		},
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 450, maxHp = 450 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 450, maxHp = 450 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 128), hp = 380, maxHp = 380 },
			{ loc = Vector(smallLoc.x + 30, smallLoc.y + 25, 128), hp = 380, maxHp = 380 },
			{ loc = Vector(smallLoc.x - 30, smallLoc.y - 25, 128), hp = 380, maxHp = 380 },
		},
	})
	-- Put Pos 5 into pull_farm by transitioning from pull_out when allied creep engages neutral:
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	WORLD.time = 6 * 60 + 21.0
	SP.GetDesire(w.allies[5]) -- sees 6 neutrals -> safelane_small_pull
	SP.Think(w.allies[5])     -- approach -> aggro
	WORLD.time = 6 * 60 + 22.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5])     -- aggro -> pull_out
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 6 * 60 + 25.0
	SP.Think(w.allies[5])     -- pull_out -> pull_farm
	-- Now in pull_farm, Pos 5 is taking aggro from 6 healthy neutrals with full-HP allied creeps -> MUST step past 600u!
	local movedTo, attacked = nil, false
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	w.allies[5].Action_AttackUnit = function() attacked = true end
	WORLD.time = 6 * 60 + 26.0
	SP.Think(w.allies[5])
	AssertFalse(attacked, "Short-range Pos 5 taking aggro from 6 healthy neutrals must NOT attack-whittle into 600 damage")
	AssertTrue(movedTo ~= nil, "Short-range Pos 5 taking aggro from 6 neutrals must step back to shed aggro")
	local dFromCamp = math.sqrt((movedTo.x - smallLoc.x) ^ 2 + (movedTo.y - smallLoc.y) ^ 2)
	AssertGe(dFromCamp, 600, string.format("Aggro-shed pullback MUST clear >=600u (outside 500u ranged neutrals; got %.0fu)", dFromCamp))
end)

Test({
	id = "R39-ROSHAN-WARD-UNPLANTABLE-TIMEOUT-ENTERS-PIT",
	name = "Iter41: If a pit-exterior observer ward spot cannot be planted after 6s (e.g. blocked cliff tile), mode_roshan_generic MUST abort warding and move into the pit instead of freezing outside for 60s",
	source = "Iter41 / mode_roshan_generic.lua (_roshWardTryAt / _roshWardFailUntil anti-freeze)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 26 * 60 + 10, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 8500, level = 13, hpPct = 0.85, maxHp = 1320, atkRange = 150, loc = Vector(2750, -2660, 64) },
			{ pid = 6, pos = 2, nw = 7200, level = 12, hpPct = 0.70, maxHp = 1820, atkRange = 150, loc = Vector(2700, -2620, 64) },
			{ pid = 7, pos = 3, nw = 6800, level = 11, hpPct = 0.80, maxHp = 1460, atkRange = 150, loc = Vector(2680, -2600, 64) },
			{ pid = 8, pos = 4, nw = 3800, level = 11, hpPct = 0.75, maxHp = 1300, atkRange = 150, loc = Vector(2720, -2640, 64) },
			{ pid = 9, pos = 5, nw = 4400, level = 10, hpPct = 1.00, maxHp = 1100, atkRange = 250, hasObserverWard = true, loc = Vector(1440, -3104, 128) },
		},
		enemies = {},
	})
	local pit = w.J.GetCurrentRoshanLocation()
	w.spawnRoshan(0.75)
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 20, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	roshMode.GetDesire()
	-- Tick 1 at 26:10: tries to plant ward at default spot
	local planted = 0
	w.allies[5].Action_UseAbilityOnLocation = function() planted = planted + 1 end
	roshMode.Think()
	AssertGe(planted, 1, "First attempt within 520u of ward spot should try planting the ward")
	-- 6.5s later (ward still unplanted because tile is blocked!) -> MUST stop trying to ward and march toward pit!
	WORLD.time = 26 * 60 + 16.5
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	roshMode.Think()
	AssertTrue(movedTo ~= nil, "After 6s unplantable ward timeout, support MUST move toward Roshan pit instead of freezing")
	local dGoalPit = math.sqrt((movedTo.x - pit.x) ^ 2 + (movedTo.y - pit.y) ^ 2)
	AssertLe(dGoalPit, 1050, string.format("Support exiting failed ward must head to pit/pitWatchLoc (got dist=%.0fu from pit)", dGoalPit))
end)

Test({
	id = "R39-ROSHAN-LOW-HP-FINISH-NO-EARLY-PEEL-AT-380HP",
	name = "Iter41: When the pit boss is down to 8% HP (<=14%) with 0 enemies nearby, a melee core at 380 HP (25%) MUST stay and finish the boss instead of peeling out and gifting an 8%-HP boss to the enemy",
	source = "Iter41 / mode_roshan_generic.lua (finishWindow 18%/260HP peel floor)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 27 * 60 + 2, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 8800, level = 14, hpPct = 0.25, maxHp = 1520, atkRange = 150, loc = Vector(2760, -2670, 64) },
			{ pid = 6, pos = 2, nw = 7200, level = 12, hpPct = 0.25, maxHp = 1820, atkRange = 150, loc = Vector(2100, -2060, 64) },
			{ pid = 7, pos = 3, nw = 6800, level = 11, hpPct = 0.42, maxHp = 1460, atkRange = 150, loc = Vector(2740, -2650, 64) },
			{ pid = 8, pos = 4, nw = 3800, level = 11, hpPct = 0.22, maxHp = 1340, atkRange = 150, loc = Vector(2120, -2040, 64) },
			{ pid = 9, pos = 5, nw = 4400, level = 10, hpPct = 0.90, maxHp = 1100, atkRange = 250, loc = Vector(2680, -2600, 64) },
		},
		enemies = {},
	})
	w.spawnRoshan(0.08)
	w.State.roshanCampaign = { active = true, startedAt = WORLD.time - 35, stage = "attack", reason = "rosh_lead", healFlags = {} }
	local roshMode = w.loadMode("mode_roshan_generic.lua")
	roshMode.GetDesire()
	local attacked = false
	w.allies[1].Action_AttackUnit = function() attacked = true end
	roshMode.Think()
	AssertTrue(attacked, "Melee core at 380 HP (25%) with pit boss at 8% HP and 0 enemies nearby MUST finish the boss instead of peeling out")
end)
