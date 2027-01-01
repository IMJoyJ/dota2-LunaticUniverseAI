-- Suite 57: Iter-43 regressions (Pos 5 no cross-map river water-rune detour during laning; melee Pos 5 pull_farm closes in for dying neutral last-hit)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R41-POS5-NO-CROSS-MAP-WATER-RUNE-DETOUR-FROM-BOUNTY",
	name = "Iter43: During laning (4:15), a Safelane Pos 5 without bottle finishing own-jungle bounty 2900u from Mid river water rune MUST NOT detour across map to steal Mid's river rune, while Mid Pos 2 within 2100u still contests it",
	source = "Iter43 / rune/rune_desire.lua (sidelaneRiverBlocked during laning)",
}, function()
	local waterLoc = GetRuneSpawnLocation(RUNE_POWERUP_1) -- (-1640, 1112)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 15, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1400, level = 4, hpPct = 0.70, loc = Vector(-6000, 4000, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1500, level = 5, hpPct = 0.65, mpPct = 0.50, loc = Vector(300, 350, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.85, loc = Vector(5600, -4700, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.70, mpPct = 0.50, loc = Vector(-1100, 4100, 128) },
		},
		enemies = {},
		runeStatus = {
			[RUNE_POWERUP_1] = RUNE_STATUS_AVAILABLE,
			[RUNE_POWERUP_2] = RUNE_STATUS_MISSING,
			[RUNE_BOUNTY_1]  = RUNE_STATUS_MISSING,
			[RUNE_BOUNTY_2]  = RUNE_STATUS_MISSING,
		},
	})
	local origType = _G.GetRuneType
	_G.GetRuneType = function(r) if r == RUNE_POWERUP_1 then return RUNE_WATER end return origType(r) end
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local dPos5 = runeMode.GetDesire()
	AssertEq(dPos5, 0, "Safelane Pos 5 at 2900u from Mid water rune MUST NOT detour across map (got " .. tostring(dPos5) .. ")")

	-- Mid Pos 2 at ~2080u from the same water rune MUST still contest it (>= 0.85)!
	w.setActiveBot(w.allies[2])
	local runeModeMid = w.loadMode("mode_rune_generic.lua")
	local dMid = runeModeMid.GetDesire()
	_G.GetRuneType = origType
	AssertGe(dMid or 0, 0.85, "Mid Pos 2 at 2080u from available 4:00 water rune MUST still contest >=0.85 (got " .. tostring(dMid) .. ")")
end)

Test({
	id = "R41-PULL-FARM-MELEE-POS5-CLOSES-FOR-DYING-NEUTRAL-LH",
	name = "Iter43: In pull_farm against 5 neutrals (not taking aggro, allied wave tanking), a 150u melee Pos 5 stays >=450u while all neutrals are full HP, but closes within <=280u of a 160-HP dying neutral so she secures its last-hit",
	source = "Iter43 / aba_stack_pull.lua (pull_farm lowN prepPt close-in & swingSecN LH window)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local neuts = {}
	for i = 1, 5 do neuts[i] = { loc = Vector(smallLoc.x + (i - 3) * 18, smallLoc.y, 128), hp = 440, maxHp = 440, atkRange = 150 } end
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 21.8, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 800,  level = 2, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 800,  level = 2, hpPct = 0.78, atkRange = 150, atkDmg = 60, ms = 315, loc = Vector(smallLoc.x - 100, smallLoc.y + 100, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5900, 4800, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6000, 4700, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 40, smallLoc.y + 40, 128), hp = 550, maxHp = 550 },
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 60, smallLoc.y + 60, 128), hp = 550, maxHp = 550 },
		},
		neutralCreeps = neuts,
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- Arm pull -> aggro -> pull_out -> pull_farm
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	SP.Think(w.allies[5])
	WORLD.time = 2 * 60 + 23.0
	SP.Think(w.allies[5])
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	SP.Think(w.allies[5]) -- enters pull_farm
	AssertGe(SP.GetDesire(w.allies[5]) or 0, 0.90, "Must have entered pull_farm (0.90)")

	-- 1) All 5 neutrals full HP (440) -> 150u melee Pos 5 stays back at >=450u safe standoff!
	w.allies[5]._loc = Vector(smallLoc.x - 520, smallLoc.y + 520, 128)
	w.allies[5]._actions = {}
	SP.Think(w.allies[5])
	local actFull = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(actFull == nil or (actFull.kind == "move" and w.J.GetDistance(actFull.loc, smallLoc) >= 440),
		"With 5 full-HP neutrals, melee Pos 5 MUST hold >=440u standoff")

	-- 2) Neutral #1 drops to 160 HP (36% HP, allied creeps tanking, not taking aggro) -> melee Pos 5 MUST close within <=280u to secure LH!
	WORLD.neutralCreeps[1]._hp = 160
	w.allies[5]._actions = {}
	SP.Think(w.allies[5])
	local actLow = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(actLow ~= nil and (actLow.kind == "attack" or (actLow.kind == "move" and w.J.GetDistance(actLow.loc, WORLD.neutralCreeps[1]:GetLocation()) <= 280)),
		"When a neutral drops to 160 HP with allied creeps tanking, melee Pos 5 MUST close within <=280u to secure its last-hit")
end)

Test({
	id = "R41-PULL-FARM-NO-FALSE-EXIT-FOR-TOWER-SAFE-CORE-OR-DISTANT-LANE-ENEMY",
	name = "Iter43: Pos 5 in pull_farm MUST NOT abandon dying Small Camp neutrals just because an undamaged 40%-HP core is soaking XP under own T1 or a lane enemy stands 800u away, yet MUST exit if the enemy closes within 580u or damages the core",
	source = "Iter43 / aba_stack_pull.lua (pull_farm enRadF=640 & coreDying damaged/exposed check)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local neuts = {}
	for i = 1, 5 do neuts[i] = { loc = Vector(smallLoc.x + (i - 3) * 18, smallLoc.y, 128), hp = 320, maxHp = 400, atkRange = 150 } end
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 21.8, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.40, inAlliedTowerAura = true, loc = Vector(-4900, 5600, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.65, atkRange = 150, atkDmg = 60, ms = 315, loc = Vector(smallLoc.x - 100, smallLoc.y + 100, 128) },
		},
		enemies = {
			-- Enemy standing 820u away in lane (700u from Pos 1 under T1), NOT damaging Pos 1 or Pos 5
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.85, loc = Vector(-5580, 5460, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5500, 5400, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5600, 5350, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 40, smallLoc.y + 40, 128), hp = 550, maxHp = 550 },
		},
		neutralCreeps = neuts,
	})
	-- Put Pos 5 into pull_farm cleanly (enemy starts out of lane interference at 6:21.8, then moves to 820u from Pos 5)
	w.enemies[1]._loc = Vector(-6200, 4200, 128)
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5])
	SP.Think(w.allies[5])
	WORLD.time = 6 * 60 + 23.0
	SP.Think(w.allies[5])
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	SP.Think(w.allies[5]) -- enters pull_farm

	-- 1) Enemy stands 820u from Pos 5 (and 700u from undamaged tower-safe 40% HP core) -> MUST stay in pull_farm (0.90)!
	w.allies[5]._loc = Vector(-4400, 5100, 128)
	w.enemies[1]._loc = Vector(-5150, 5420, 128) -- dist to Pos 5 = 815u; dist to Pos 1 = 308u (tower-safe & undamaged)
	WORLD.time = 6 * 60 + 26.0
	local dStay = SP.GetDesire(w.allies[5])
	AssertGe(dStay or 0, 0.90, "Pos 5 MUST stay in pull_farm when enemy is 815u away and tower-safe core is undamaged (got " .. tostring(dStay) .. ")")

	-- 2) Once the enemy actually damages the 40% HP core -> Pos 5 MUST exit pull_farm immediately (0)!
	w.allies[1]._recentHeroDmg = 0.5
	WORLD.time = 6 * 60 + 27.0
	local dExit = SP.GetDesire(w.allies[5])
	AssertEq(dExit, 0, "Pos 5 MUST exit pull_farm immediately when 40% HP core takes hero damage (got " .. tostring(dExit) .. ")")
end)

Test({
	id = "R41-POS5-NEVER-HIJACKED-BY-LANING-MID-HELP-OR-7M-WISDOM-SHRINE",
	name = "Iter43: During laning (7:00), (1) 7m Wisdom Shrine MUST dispatch Offlane Pos 4 instead of hijacking a respawning Safelane Pos 5; (2) GetLaningMidHelpOrder MUST NEVER dispatch Safelane Pos 5 across map to gank Mid",
	source = "Iter43 / rune/rune_wisdom.lua (early pos==5 +4500 penalty) & strategy/laning_swap.lua (Pos 4 only mid help)",
}, function()
	local direWisdom = Vector(8167.4, -1142.1, 37.8)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 55, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.80, loc = Vector(-5800, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.75, loc = Vector(300, 300, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2200, level = 5, hpPct = 0.85, loc = Vector(6000, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(5800, -5200, 128) },
			-- Pos 5 just respawned walking out of Dire base (~6500u from Dire Wisdom, vs Pos 4 ~4700u, or even slightly closer)
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.95, mpPct = 0.90, loc = Vector(5200, 3200, 128) },
		},
		enemies = {
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2400, level = 6, hpPct = 0.85, loc = Vector(200, 200, 128) },
		},
	})
	w.allies[5].GetStunDuration = function() return 2.0 end
	w.allies[4].GetStunDuration = function() return 2.0 end

	-- 1) Even when Pos 5 is walking out of base closer to Dire Wisdom than Pos 4, 7:00 Wisdom MUST pick Pos 4!
	local RW = require(GetScriptDirectory() .. "/FunLib/rune/rune_wisdom")
	local chosen = RW.GetWisdomAlly(direWisdom)
	AssertEq(chosen, w.allies[4], "7:00 laning Wisdom Shrine MUST dispatch Offlane Pos 4 instead of Safelane Pos 5")

	-- 2) Even when Pos 5 is within 4600u of an overextended enemy Mid with a 2s stun, GetLaningMidHelpOrder MUST reject Pos 5!
	w.allies[5]._loc = Vector(1800, 2200, 128)
	local midHelpPos5 = w.Strategy.GetLaningMidHelpOrder(w.allies[5])
	AssertTrue(midHelpPos5 == nil, "GetLaningMidHelpOrder MUST NOT pull Safelane Pos 5 away from Safelane to gank Mid")
end)

Test({
	id = "R41-MELEE-LANER-NO-RANGED-POKE-BAIT-CHASE",
	name = "Iter43: During Lv1-5 laning, a 150u melee core poked from 550u by a healthy 625u ranged enemy MUST cap attack desire <=0.72 (below laning 0.76) instead of chasing through enemy creeps, yet still commit >=0.78 on a <=35% HP killable enemy",
	source = "Iter43 / attack/native_attack.lua (outrangedPoke & 0.72 passive laning cap)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1 * 60 + 15, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 800, level = 2, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 800, level = 2, hpPct = 0.80, atkRange = 150, atkDmg = 58, recentHeroDmg = 0.4, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 800, level = 2, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 700, level = 1, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 700, level = 1, hpPct = 0.85, loc = Vector(-5900, 4900, 128) },
		},
		enemies = {
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 850, level = 2, hpPct = 0.90, maxHp = 680, atkRange = 625, atkDmg = 52, loc = Vector(-180, -180, 128) },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(0, 0, 128), hp = 500, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(30, -30, 128), hp = 500, maxHp = 550 },
		},
	})
	local NativeAttack = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local st = NativeAttack.CreateState()
	local dPoke = NativeAttack.GetDesire(w.allies[2], st)
	AssertLe(dPoke or 0, 0.72, string.format("Melee Lv2 core poked from 537u by 90%% HP 625u ranged enemy MUST NOT exceed 0.72 attack desire (got %.2f)", dPoke or 0))

	-- If enemy drops to 28% HP and stands closer -> melee core MUST still commit >= 0.78!
	w.enemies[1]._hp = math.floor(w.enemies[1]._maxHp * 0.28)
	w.enemies[1]._loc = Vector(20, 20, 128)
	local dKill = NativeAttack.GetDesire(w.allies[2], st)
	AssertGe(dKill or 0, 0.78, string.format("Melee Lv2 core MUST still commit >=0.78 on 28%% HP killable enemy (got %.2f)", dKill or 0))
end)

Test({
	id = "R41-MELEE-LANER-OUTSIDE-RANGED-POKE-ANCHOR-AND-NO-HARASS-WALK",
	name = "Iter43: In native_laning against a 625u ranged enemy near the wave, a 150u melee core MUST anchor outside the ranged enemy's 625u poke reach (not 295u behind wave) and MUST NOT walk forward to harass a healthy ranged enemy 360u away",
	source = "Iter43 / laning/native_laning.lua (EvalLocationDanger ranged standoff & melee TrySafeLaneHarass guard)",
}, function()
	local frontLoc = Vector(-100, -100, 128)
	local enemyLoc = Vector(-220, -220, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 0 * 60 + 45, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 740, level = 1, hpPct = 0.90, loc = Vector(-6000, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 740, level = 1, hpPct = 0.90, atkRange = 150, atkDmg = 56, loc = Vector(80, 80, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 740, level = 1, hpPct = 0.90, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 700, level = 1, hpPct = 0.90, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 700, level = 1, hpPct = 0.90, loc = Vector(-5900, 4900, 128) },
		},
		enemies = {
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 760, level = 1, hpPct = 0.92, maxHp = 640, atkRange = 625, atkDmg = 52, loc = enemyLoc },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_MID] = frontLoc }, [TEAM_RADIANT] = { [LANE_MID] = frontLoc } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_MID] = 0.50 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(-60, -60, 128), hp = 540, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(-120, -120, 128), hp = 540, maxHp = 550 },
		},
	})
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[2], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local dAnchorToEnemy = w.J.GetDistance(st.lastAnchorLoc, enemyLoc)
	AssertGe(dAnchorToEnemy, 625, string.format("Melee idle anchor vs 625u ranged enemy MUST clear >=625u poke reach (got %.0fu)", dAnchorToEnemy))
	-- Ensure Think moved toward safe backoff rather than issuing an attack/walk onto the healthy ranged enemy!
	local lastAct = w.allies[2]._actions[#w.allies[2]._actions]
	AssertTrue(lastAct == nil or lastAct.kind ~= "attack", "Melee hero MUST NOT harass-attack a 92% HP 625u ranged enemy 424u away")
	if lastAct ~= nil and lastAct.kind == "move" then
		AssertGe(w.J.GetDistance(lastAct.loc, enemyLoc), 500, "Melee move target MUST step back toward safe anchor, not chase into 625u ranged enemy")
	end
end)

Test({
	id = "R41-NO-POS3-CORE-OR-HURT-SUPPORT-TREE-DONATION",
	name = "Iter43: A Pos 3 core (or a hurt <72% HP / 1-charge support) MUST NOT donate starting tree consumables to a hurt lane partner, while a healthy >=85% HP 3-charge support still shares",
	source = "Iter43 / consumables_lotus.lua (pos>=4 & hp>=0.72 & charges>=2 share guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1 * 60 + 20, activeBotIdx = 3,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 800, level = 2, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 800, level = 2, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 850, level = 2, hpPct = 0.90, maxHp = 700, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 700, level = 1, hpPct = 0.55, maxHp = 720, loc = Vector(5950, -4700, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 700, level = 1, hpPct = 0.85, loc = Vector(-5900, 4900, 128) },
		},
		enemies = {},
	})
	-- 1) Pos 3 core at 90% HP MUST NOT share starting tree consumable to hurt Pos 4!
	local dCore, tgtCore = w.evalTreeShare(w.allies[3], 3)
	AssertEq(dCore or 0, 0, "Pos 3 core MUST NOT donate its own tree consumable (got desire=" .. tostring(dCore) .. ")")

	-- 2) Hurt Pos 4 (55% HP) MUST NOT share; once healed to 85% HP with 3 charges beside a hurt Pos 3 (55% HP), Pos 4 DOES share!
	w.allies[3]._hp = math.floor(w.allies[3]._maxHp * 0.55)
	w.setActiveBot(w.allies[4])
	local dHurtSup = w.evalTreeShare(w.allies[4], 3)
	AssertEq(dHurtSup or 0, 0, "Hurt 55% HP support MUST NOT donate tree consumable")

	w.allies[4]._hp = math.floor(w.allies[4]._maxHp * 0.88)
	local dHealthySup, tgtSup = w.evalTreeShare(w.allies[4], 3)
	AssertGe(dHealthySup or 0, 0.50, "Healthy 88% HP 3-charge support MUST share tree consumable with hurt partner")
	AssertEq(tgtSup, w.allies[3], "Healthy support MUST target hurt lane partner for tree share")
end)

Test({
	id = "R41-MELEE-CORE-AT-SAFE-RANGED-ANCHOR-STILL-STEPS-IN-FOR-CS",
	name = "Iter43: A healthy 150u melee core anchored 560u behind the wave against a 600u ranged enemy MUST still claim HasSafeImmediateLastHit (desire >=0.84) and attack a 60-HP killable enemy creep instead of starving in a 490..700u dead zone",
	source = "Iter43 / laning/native_laning.lua (healthyMeleeOutranged 640u backoff cap & 640-680u melee CS reach)",
}, function()
	local frontLoc = Vector(-5900, 5400, 128)
	local enemyLoc = Vector(-5780, 5340, 128)
	local botLoc = Vector(-5320, 5400, 128) -- 580u behind frontLoc (outside 600u enemy? 464u from enemy, 560u from creep)
	local creepLoc = Vector(-5880, 5400, 128) -- 560u from melee core!
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.78, maxHp = 820, atkRange = 150, atkDmg = 66, ms = 315, loc = botLoc },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1600, level = 5, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.75, loc = Vector(-5200, 5300, 128) },
		},
		enemies = {
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, atkRange = 150, loc = Vector(-6050, 5350, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.85, atkRange = 600, loc = enemyLoc },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = frontLoc }, [TEAM_RADIANT] = { [LANE_TOP] = frontLoc } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(-5840, 5400, 128), hp = 500, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = creepLoc, hp = 50, maxHp = 550 },
		},
	})
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local d = NL.GetDesire(w.allies[1], st)
	AssertGe(d or 0, 0.84, string.format("Melee core 560u from 50-HP enemy creep MUST get immediate CS desire >=0.84 (got %.2f)", d or 0))
	w.allies[1]._actions = {}
	NL.Think(w.allies[1], st)
	local act = w.allies[1]._actions[#w.allies[1]._actions]
	AssertTrue(act ~= nil and act.kind == "attack", "Melee core 560u from 50-HP enemy creep MUST step in and attack it instead of dropping CS in a 490..700u dead zone")
end)

Test({
	id = "R41-POS5-STACKS-LEFTOVER-SMALL-AFTER-34S-AND-PULLS-DOUBLE-STACK-FOR-LOW-CORE",
	name = "Iter43: (1) At :45 with 1 leftover neutral in Safelane Small Camp, Pos 5 MUST arm support_jungle_stack (NOT kill it in pull_farm before :55); (2) When Safelane Small Camp IS double-stacked (6 creeps) at :21, Pos 5 MUST pull even if Pos 1 is 38% HP undamaged in lane",
	source = "Iter43 / aba_stack_pull.lua (leftover clear sec<34.0 & safeSmallStackedReady core-HP guard)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	-- 1) At 3:45 with 1 leftover 220-HP neutral: MUST arm support_jungle_stack, NOT pull_farm!
	local w1 = BuildWorld({
		myTeam = TEAM_DIRE, time = 3 * 60 + 45.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1300, level = 3, hpPct = 0.70, loc = Vector(-6000, 4800, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 1400, level = 4, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1300, level = 3, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.75, atkRange = 150, loc = Vector(smallLoc.x - 320, smallLoc.y + 120, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6000, 4800, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6100, 4750, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		neutralCreeps = { { loc = smallLoc, hp = 220, maxHp = 400 } },
	})
	local SP1 = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d1, r1 = SP1.GetDesire(w1.allies[5])
	AssertGe(d1 or 0, 0.85, "Pos 5 at 3:45 with 1 leftover small neutral MUST arm stack (got " .. tostring(d1) .. ")")
	AssertEq(r1, "support_jungle_stack", "At 3:45 Pos 5 MUST stack leftover small neutral instead of clearing it before :55")

	-- 2) At 8:20 with 6 double-stacked small neutrals and Pos 1 at 38% HP undamaged with enemy 520u away -> MUST still pull!
	local neuts6 = {}
	for i = 1, 6 do neuts6[i] = { loc = Vector(smallLoc.x + (i - 3) * 18, smallLoc.y, 128), hp = 430, maxHp = 430 } end
	local w2 = BuildWorld({
		myTeam = TEAM_DIRE, time = 8 * 60 + 20.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.38, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2500, level = 7, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2200, level = 5, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1400, level = 4, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1400, level = 4, hpPct = 0.80, atkRange = 150, loc = Vector(smallLoc.x - 420, smallLoc.y + 300, 128) },
		},
		enemies = {
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2200, level = 5, hpPct = 0.85, loc = Vector(-6080, 5050, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5900, 5150, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5950, 5100, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		neutralCreeps = neuts6,
	})
	local SP2 = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d2, r2 = SP2.GetDesire(w2.allies[5])
	AssertGe(d2 or 0, 0.84, "Pos 5 with double-stacked 6-creep Small Camp at 8:20 MUST pull even if Pos 1 is 38% HP undamaged (got " .. tostring(d2) .. ")")
	AssertEq(r2, "safelane_small_pull", "Expected safelane_small_pull for double-stacked camp")
end)

Test({
	id = "R41-MELEE-RESPECTS-300U-POKER-AND-LOW-HP-SUPPORT-RETREATS-FROM-DUO",
	name = "Iter43: (1) A 150u melee core MUST step outside a 300u long-melee poker's reach (>=330u) at idle anchor; (2) An exposed 39% HP support standing 220u from 2 healthy enemy heroes in laning MUST retreat >=0.78",
	source = "Iter43 / laning/native_laning.lua (eRange>=280 outrange) & retreat/retreat_desire.lua (closeDuoThreat)",
}, function()
	local frontLoc = Vector(-5900, 5200, 128)
	local pokerLoc = Vector(-5950, 5100, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 1600, level = 4, hpPct = 0.72, maxHp = 820, atkRange = 150, loc = Vector(-5780, 5260, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 2000, level = 6, hpPct = 0.85, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1700, level = 4, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.39, maxHp = 910, atkRange = 150, loc = Vector(-6070, 5260, 128) },
		},
		enemies = {
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1800, level = 4, hpPct = 0.85, maxHp = 760, atkRange = 300, loc = pokerLoc },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.80, maxHp = 900, atkRange = 150, loc = Vector(-6220, 5320, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = frontLoc }, [TEAM_RADIANT] = { [LANE_TOP] = frontLoc } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.35 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(-5860, 5220, 128), hp = 520, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(-5920, 5180, 128), hp = 520, maxHp = 550 },
		},
	})
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "Must compute lastAnchorLoc")
	AssertGe(w.J.GetDistance(st.lastAnchorLoc, pokerLoc), 330, string.format("150u melee idle anchor vs 300u poker MUST clear >=330u (got %.0fu)", w.J.GetDistance(st.lastAnchorLoc, pokerLoc)))

	-- 2) Exposed 39% HP Pos 5 standing 220u from 2 Lv4 enemies outside tower aura MUST trigger retreat >=0.78!
	w.setActiveBot(w.allies[5])
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local dRet = retMode.GetDesire()
	AssertGe(dRet or 0, 0.78, string.format("Exposed 39%% HP support within 220u of 2 healthy enemies MUST retreat >=0.78 (got %.2f)", dRet or 0))
end)
