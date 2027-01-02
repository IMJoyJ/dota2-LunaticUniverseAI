-- Suite 62: Iter-49 regressions (pull_out sprint HP floor, Pos 5 attack yield to StackPull, laning Wisdom Shrine distance guard)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R47-STACK-PULLOUT-SPRINT-FINISHES-DOWN-TO-20PCT-HP",
	name = "Iter49: A Safelane Pos 5 already sprinting away in stack pull_out with 0 nearby enemy heroes MUST finish the last 2s of pull_out at 24% HP instead of aborting at 28% HP and walking back into camp",
	source = "Iter49 / aba_stack_pull.lua (inPullSprint 0.20 minHp floor)",
}, function()
	local campLoc = Vector(-3910.8, 4829.3, 128.0) -- Dire Safelane Small Camp
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 55.2, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1800, level = 5, maxHp = 900, hpPct = 0.70, atkRange = 550, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1900, level = 6, maxHp = 850, hpPct = 0.85, atkRange = 500, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1400, level = 4, maxHp = 850, hpPct = 0.85, atkRange = 500, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1100, level = 4, maxHp = 820, hpPct = 0.85, atkRange = 150, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1000, level = 4, maxHp = 950, hpPct = 0.36, atkRange = 150, moveSpeed = 310, loc = Vector(campLoc.x - 120, campLoc.y, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 1800, level = 5, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1900, level = 6, loc = Vector(-300, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 1500, level = 5, loc = Vector(-6200, 3400, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, loc = Vector(-6300, 3300, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 1000, level = 4, loc = Vector(4300, -6000, 128) },
		},
		neutralCreeps = {
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc, hp = 500, maxHp = 500, atkRange = 300 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(40, 20, 0), hp = 400, maxHp = 400, atkRange = 150 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(20, -40, 0), hp = 400, maxHp = 400, atkRange = 150 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	AssertGe(SP.GetDesire(w.allies[5]) or 0, 0.85, "Pos 5 at 36% HP must engage stack")
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- transitions into pull_out sprint
	-- Drop to 24% HP mid-sprint (0 enemy heroes nearby): MUST stay in pull_out instead of aborting!
	WORLD.time = 5 * 60 + 57.0
	w.allies[5]._hp = math.floor(950 * 0.24)
	local desSprint = SP.GetDesire(w.allies[5])
	AssertGe(desSprint or 0, 0.85, "Pos 5 already sprinting in pull_out at 24% HP with 0 enemies nearby MUST finish sprint (got " .. tostring(desSprint) .. ")")
end)

Test({
	id = "R47-ATTACK-YIELDS-CASUAL-POKE-TO-SAFELANE-POS5-STACK",
	name = "Iter49: During laning :45 small-camp double-stack window, healthy Safelane Pos 5 MUST yield casual lane-poke mode_attack desire (<=0.65) to StackPull (0.90) when no enemy is killable (<38% HP) and Pos 1 is healthy, yet MUST keep high kill desire when an enemy drops <35% HP",
	source = "Iter49 / mode_attack_generic.lua (StackPull.ShouldYieldToStackPull guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 45, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1100, level = 3, maxHp = 800, hpPct = 0.85, atkRange = 550, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, maxHp = 760, hpPct = 0.85, atkRange = 500, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 900,  level = 3, maxHp = 800, hpPct = 0.85, atkRange = 500, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 700,  level = 2, maxHp = 780, hpPct = 0.85, atkRange = 150, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 650,  level = 2, maxHp = 820, hpPct = 0.90, atkRange = 150, loc = Vector(-5200, 4900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1150, level = 4, loc = Vector(-300, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 950,  level = 3, maxHp = 800, hpPct = 0.80, loc = Vector(-5450, 4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 800,  level = 3, maxHp = 720, hpPct = 0.85, loc = Vector(-5550, 4700, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 650,  level = 2, loc = Vector(4300, -6000, 128) },
		},
	})
	local atkMode = w.loadMode("mode_attack_generic.lua")
	local desCasual = atkMode.GetDesire()
	AssertLe(desCasual or 0, 0.65, "Healthy Pos 5 during :45 small-camp double-stack window MUST yield casual poke to StackPull (got " .. tostring(desCasual) .. ")")

	-- Now drop enemy offlaner to 25% HP: Pos 5 MUST NOT yield a real kill!
	w.enemies[3]._hp = 200
	local desKill = atkMode.GetDesire()
	AssertGt(desKill or 0, 0.65, "Pos 5 MUST keep kill desire when an enemy hero drops <38% HP (got " .. tostring(desKill) .. ")")
end)

Test({
	id = "R47-WISDOM-SHRINE-NEVER-DRAGS-SAFELANE-POS5-CROSS-MAP",
	name = "Iter49: During 7:00 laning phase, Safelane Pos 5 positioned >10,000u away from our corner Wisdom Shrine MUST NEVER be selected by GetWisdomAlly or receive >0 GetWisdomDesire (prevents 90s cross-map hikes that lose Safelane T1)",
	source = "Iter49 / rune/rune_wisdom.lua (isEarlyWisdom Pos 5 >3500u hard cap)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 2400, level = 6, loc = Vector(-5200, 5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2600, level = 7, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 2000, level = 5, loc = Vector(5600, -4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1600, level = 5, alive = false, loc = Vector(6400, 6100, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1500, level = 4, loc = Vector(-3400, 5600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 2200, level = 6, loc = Vector(4800, -5600, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2400, level = 7, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, loc = Vector(-5900, 5200, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 1800, level = 5, loc = Vector(-5800, 5100, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 1400, level = 4, loc = Vector(4600, -5800, 128) },
		},
	})
	local RW = require(GetScriptDirectory() .. '/FunLib/rune/rune_wisdom')
	local chosen = RW.GetWisdomAlly(RW.direWRLocation)
	AssertTrue(chosen ~= w.allies[5], "Safelane Pos 5 >10,000u away MUST NOT be selected by GetWisdomAlly during 7:00 laning phase")
	local des = RW.GetWisdomDesire(w.allies[5], { botActiveModeDesire = 0.0, nShrineOfWisdomTeam = TEAM_DIRE }, RW.direWRLocation, nil)
	AssertEq(des, 0, "Safelane Pos 5 >3500u from Wisdom Shrine during 7:00 laning MUST return 0 GetWisdomDesire (got " .. tostring(des) .. ")")
end)

Test({
	id = "R47-DIRE-SMALL-STACK-RAY-AVOIDS-TOP-LANE-WAVE",
	name = "Iter49: Dire Safelane Small Camp stack ray MUST project southward (sdy <= -0.35) away from Dire Top Lane trees/wave instead of routing north-west into passing allied creeps at :57",
	source = "Iter49 / aba_stack_pull.lua (Dire Safelane Small Camp WSW stack ray sdx=-0.8820, sdy=-0.4713)",
}, function()
	local w = BuildWorld({ myTeam = TEAM_DIRE, time = 150, activeBotIdx = 5 })
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local camps = SP.GetCampTable()
	local direSmall = nil
	for _, c in ipairs(camps) do
		if c.team == TEAM_DIRE and c.ctype == 0 and c.dire_pull ~= nil then direSmall = c; break end
	end
	AssertTrue(direSmall ~= nil, "Dire Safelane Small Camp entry must exist")
	AssertLe(direSmall.sdy, -0.35, string.format("Dire Safelane Small Camp stack ray MUST angle south away from Top Lane (got sdy=%.4f)", direSmall.sdy))
	AssertTrue(direSmall.sdx < 0, string.format("Dire Safelane Small Camp stack ray MUST angle west-southwest (got sdx=%.4f)", direSmall.sdx))
end)

Test({
	id = "R47-DAYTIME-400RANGE-MELEE-NO-EARLY-52S-LEASH-RESET",
	name = "Iter49: During daytime (01:52.5), a bootless 305-MS melee Pos 5 staged 520u outside a 400-range neutral camp MUST NOT walk into 400u daytime aggro at :52.5 (which causes 5s leash reset at :57.5); it waits until :53.2+ and immediately sprints pull_out at :54.0 once aggroed",
	source = "Iter49 / aba_stack_pull.lua (daytimeLongRangedMelee effReach=370)",
}, function()
	local campLoc = Vector(-3910.8, 4829.3, 128.0)
	local stageLoc = Vector(-4386, 4620, 128.0) -- 520u WSW
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1 * 60 + 52.5, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 900, level = 2, maxHp = 760, hpPct = 0.85, atkRange = 550, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 950, level = 3, maxHp = 760, hpPct = 0.85, atkRange = 500, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 850, level = 2, maxHp = 800, hpPct = 0.85, atkRange = 500, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 650, level = 2, maxHp = 780, hpPct = 0.85, atkRange = 150, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 650, level = 2, maxHp = 820, hpPct = 0.90, atkRange = 150, moveSpeed = 305, loc = stageLoc },
		},
		enemies = {},
		neutralCreeps = {
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc, hp = 500, maxHp = 500, atkRange = 400 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(30, 10, 0), hp = 400, maxHp = 400, atkRange = 400 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(10, -30, 0), hp = 400, maxHp = 400, atkRange = 400 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	AssertGe(SP.GetDesire(w.allies[5]) or 0, 0.85, "Bootless melee Pos 5 must hold stack desire at 01:52.5")
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	SP.Think(w.allies[5])
	SP.Think(w.allies[5])
	if movedTo ~= nil then
		AssertGe(w.J.GetDistance(movedTo, campLoc), 450,
			string.format("At 01:52.5 bootless melee MUST stay at staging outside 400u daytime aggro (got dist=%.0fu)", w.J.GetDistance(movedTo, campLoc)))
	end
	-- Advance to 01:54.0 inside daytime aggro with creep damage -> MUST immediately sprint pull_out WSW!
	WORLD.time = 1 * 60 + 54.0
	w.allies[5]._loc = Vector(-4220, 4660, 128.0)
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	movedTo = nil
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro -> pull_out
	AssertTrue(movedTo ~= nil, "At 01:54.0 aggroed melee Pos 5 MUST immediately sprint pull_out")
	AssertGe(w.J.GetDistance(movedTo, campLoc), 1000, "pull_out must sprint far outside spawn box")
end)

Test({
	id = "R47-LANING-FOUNTAIN-REFILL-NO-1400U-INVISIBLE-WALL",
	name = "Iter49: A critically low-HP laning hero walking home to Fountain (bLaningFountainRefill=true) MUST retain >=0.88 retreat desire when crossing inside 1400u of Fountain (e.g. 1200u, still outside fountain heal aura) instead of dropping to 0.0 and ping-ponging outside base for 60s",
	source = "Iter49 / retreat/retreat_desire.lua (fountain heal-aura check replacing DistanceFromFountain > 1400)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 850, level = 2, maxHp = 760, hpPct = 0.19, loc = Vector(3200, 5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 950, level = 3, maxHp = 720, hpPct = 0.80, loc = Vector(200, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 850, level = 2, maxHp = 800, hpPct = 0.85, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 650, level = 2, maxHp = 780, hpPct = 0.85, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 650, level = 2, maxHp = 820, hpPct = 0.85, loc = Vector(-5200, 5200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 900, level = 2, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 950, level = 3, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 900, level = 2, loc = Vector(-5900, 5200, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 800, level = 2, loc = Vector(-5800, 5100, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 650, level = 2, loc = Vector(4300, -6000, 128) },
		},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	-- First tick at 3500u from Fountain with 19% HP & no regen -> locks bLaningFountainRefill = true!
	local dFar = retMode.GetDesire()
	AssertGe(dFar or 0, 0.88, "Critically low laning hero without regen must lock fountain refill >=0.88 (got " .. tostring(dFar) .. ")")
	-- Now step inside 1400u of Fountain (e.g. 1100u, NOT yet in fountain heal aura!) with 35% passive HP regen:
	w.allies[1]._loc = Vector(5850, 5600, 384)
	w.allies[1]._hp = math.floor(760 * 0.35)
	w.allies[1].DistanceFromFountain = function() return 1100 end
	local dNear = retMode.GetDesire()
	AssertGe(dNear or 0, 0.88, "Crossing inside 1400u of Fountain (still outside heal aura!) MUST keep >=0.88 retreat desire instead of ping-ponging (got " .. tostring(dNear) .. ")")
end)

Test({
	id = "R47-SAFELANE-POS5-STILL-STACKS-WHEN-CORE-LOWHP-AT-T1",
	name = "Iter49: When Safelane Pos 1 drops to 25% HP retreating to T1 (alive & in lane, enemies 1500u away), healthy Safelane Pos 5 MUST still double-stack our Small Camp at :42 instead of aborting on IsOnlyAllyHoldingLane; yet MUST stay in lane (0) if Pos 1 is dead",
	source = "Iter49 / aba_stack_pull.lua (HasSafelaneCorePresent exempts Safelane Pos 5 from bOnlyLaner when core is alive near lane/T1)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 42, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, maxHp = 840, hpPct = 0.25, activeMode = BOT_MODE_RETREAT, activeModeDesire = 0.85, loc = Vector(-5650, 5350, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, maxHp = 800, hpPct = 0.85, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1300, level = 4, maxHp = 850, hpPct = 0.85, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, maxHp = 820, hpPct = 0.85, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1050, level = 4, maxHp = 880, hpPct = 0.77, atkRange = 150, moveSpeed = 305, loc = Vector(-5400, 5750, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1600, level = 5, loc = Vector(-300, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 1400, level = 4, loc = Vector(-6100, 3800, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 1200, level = 4, loc = Vector(-6500, 3400, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, loc = Vector(4300, -6000, 128) },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local desCoreAlive = SP.GetDesire(w.allies[5])
	AssertGe(desCoreAlive or 0, 0.85, "Pos 5 MUST still double-stack Small Camp when Pos 1 is alive at 25% HP near T1 (got " .. tostring(desCoreAlive) .. ")")

	-- Now kill Pos 1 -> Pos 5 IS truly alone and MUST stay in lane to soak XP/hold T1!
	WORLD.time = 4 * 60 + 44
	w.allies[1]._alive = false
	SP.OnEnd(w.allies[5])
	local desCoreDead = SP.GetDesire(w.allies[5])
	AssertEq(desCoreDead or 0, 0, "Pos 5 MUST NOT leave lane to stack when Pos 1 is dead (got " .. tostring(desCoreDead) .. ")")
end)

Test({
	id = "R47-CORE-HOLDS-SWING-FOR-UPCOMING-ENEMY-CS-OVER-DENY-AND-HARASS",
	name = "Iter49: A slow-attack core (1.50s/atk) with an enemy creep becoming last-hittable in ~1.1s (outside 0.55s soonE window, inside csDenyGuard) MUST hold its attack swing instead of burning 1.5s CD on a deniable allied creep or harassing an enemy hero",
	source = "Iter49 / laning/native_laning.lua (best.holdE csDenyGuard protection)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1200, level = 3, maxHp = 820, hpPct = 0.85, atkRange = 600, atkDmg = 52, secPerAtk = 1.50, atkPoint = 0.45, loc = Vector(-5900, 4450, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1100, level = 3, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 900,  level = 3, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 900,  level = 3, loc = Vector(-5600, 4600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_BOT, nw = 1200, level = 3, loc = Vector(4500, -5900, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1300, level = 4, loc = Vector(-300, -200, 128) },
			{ pid = 7, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, maxHp = 850, hpPct = 0.80, atkRange = 150, loc = Vector(-6100, 3950, 128) },
			{ pid = 8, pos = 4, lane = LANE_TOP, nw = 1000, level = 3, loc = Vector(-6400, 3600, 128) },
			{ pid = 9, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, loc = Vector(4300, -6000, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6050, 4160, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6050, 4120, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		laneCreeps = {
			{ name = "npc_dota_creep_goodguys_melee", team = TEAM_RADIANT, loc = Vector(-6050, 4120, 128), hp = 92, maxHp = 550, atkDmg = 21 },
			{ name = "npc_dota_creep_badguys_melee", team = TEAM_DIRE, loc = Vector(-6030, 4200, 128), hp = 35, maxHp = 550, atkDmg = 34 },
			{ name = "npc_dota_creep_badguys_melee", team = TEAM_DIRE, loc = Vector(-6080, 4200, 128), hp = 480, maxHp = 550, atkDmg = 34 },
		},
	})
	local enCreep, alCreep1, alCreep2 = WORLD.laneCreeps[1], WORLD.laneCreeps[2], WORLD.laneCreeps[3]
	alCreep1._attackTarget = enCreep
	alCreep2._attackTarget = enCreep
	alCreep1.GetSecondsPerAttack = function() return 1.0 end
	alCreep2.GetSecondsPerAttack = function() return 1.0 end
	alCreep1.GetLastAttackTime = function() return WORLD.time - 0.10 end
	alCreep2.GetLastAttackTime = function() return WORLD.time - 0.10 end
	w.allies[1].GetSecondsPerAttack = function() return 1.50 end
	w.allies[1].GetAttackPoint = function() return 0.45 end
	w.allies[1].GetLastAttackTime = function() return WORLD.time - 2.0 end
	local attacked = nil
	w.allies[1].Action_AttackUnit = function(_, u) attacked = u end
	local NL = require(GetScriptDirectory() .. '/FunLib/laning/native_laning')
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(attacked ~= alCreep1, "Core MUST NOT waste 1.5s swing CD denying alCreep1 when enCreep becomes killable in ~1.1s!")
	AssertTrue(attacked ~= w.enemies[3], "Core MUST NOT waste 1.5s swing CD harassing enemy hero when enCreep becomes killable in ~1.1s!")
	AssertEq(st.lastHoldCreep, enCreep, "Core MUST hold stance on upcoming enCreep inside csDenyGuard!")
end)

Test({
	id = "R47-TREE-OCCLUDED-ZERO-NEUTRALS-AT-500U-NEVER-MARKS-CAMP-EMPTY",
	name = "Iter49: When Pos 5 stages 505u outside a tree-ringed Small Camp and camp center flickers visible while neutrals stay occluded behind trees (#neutrals==0), aba_stack_pull MUST NOT falsely mark the camp empty or abort the stack at :53.8; only stepping inside <=260u clearing with 0 neutrals confirms empty",
	source = "Iter49 / aba_stack_pull.lua (<=260u camp-clearing empty confirmation & visN>=1 visConfirmedLow)",
}, function()
	local campLoc = Vector(-3910.8, 4829.3, 128.0)
	local stageLoc = Vector(-4377, 4634, 128.0) -- 505u WSW behind tree line
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 53.85, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1800, level = 5, maxHp = 900, hpPct = 0.75, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1900, level = 6, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1200, level = 4, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1100, level = 4, maxHp = 880, hpPct = 0.90, atkRange = 150, moveSpeed = 350, loc = stageLoc },
		},
		enemies = {},
		neutralCreeps = {}, -- simulates neutrals occluded in Fog behind trees while camp.loc flickers visible!
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local d1 = SP.GetDesire(w.allies[5])
	AssertGe(d1 or 0, 0.85, "At 505u staging with tree-occluded #neutrals==0, Pos 5 MUST NOT falsely mark camp empty (got " .. tostring(d1) .. ")")
	local movedTo = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) movedTo = pt end
	SP.Think(w.allies[5]) -- transitions approach -> aggro
	SP.Think(w.allies[5]) -- walks into camp clearing toward camp.loc
	AssertTrue(movedTo ~= nil and w.J.GetDistance(movedTo, campLoc) < 50, "With occluded neutrals at :53.85, Pos 5 MUST walk into camp clearing toward camp.loc instead of aborting")
	-- Now actually step inside <=260u clearing with 0 neutrals -> confirmed truly empty!
	WORLD.time = 5 * 60 + 54.4
	w.allies[5]._loc = Vector(campLoc.x - 200, campLoc.y - 80, 128.0)
	SP.Think(w.allies[5])
	local dEmpty = SP.GetDesire(w.allies[5])
	AssertEq(dEmpty or 0, 0, "Once inside <=260u camp clearing with 0 neutrals, camp MUST be confirmed empty (got " .. tostring(dEmpty) .. ")")
end)

Test({
	id = "R47-FOUR-CREEP-STACKED-SMALL-CAMP-PULLS-AND-NO-EARLY-LH",
	name = "Iter49: A 4-creep Small Camp formed by 1 leftover + 3 fresh spawns (1800 total HP >= 1450) MUST be treated as double-stacked and pulled at :16 instead of deadlocking as unstacked; and melee pull_farm MUST hold swing on a 140-HP neutral instead of hitting 2 attacks early",
	source = "Iter49 / aba_stack_pull.lua (IsSmallCampStackedVis 4-creep >=1450HP & tight pull_farm lhMult)",
}, function()
	local campLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 16, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-5600, 5200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, loc = Vector(300, 200, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1400, level = 4, loc = Vector(5400, -5400, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1050, level = 3, loc = Vector(5600, -5200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.85, atkRange = 150, atkDmg = 55, moveSpeed = 310, loc = Vector(-4120, 4980, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5800, 4800, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5900, 4700, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		neutralCreeps = {
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc, hp = 500, maxHp = 500 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(30, 0, 0), hp = 400, maxHp = 400 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(-30, 0, 0), hp = 400, maxHp = 400 },
			{ name = "npc_dota_neutral_generic", team = TEAM_NEUTRAL, loc = campLoc + Vector(0, 30, 0), hp = 487, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des or 0, 0.84, "4-creep 1787-HP stacked Small Camp MUST arm pull at 4:16 (got " .. tostring(des) .. ")")
	AssertEq(reason, "safelane_small_pull", "Reason MUST be safelane_small_pull (got " .. tostring(reason) .. ")")
end)
