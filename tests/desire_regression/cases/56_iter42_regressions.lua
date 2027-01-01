-- Suite 56: Iter-42 regressions (Under-tower CS prep-hit prevents allied tower from stealing pulled lane waves)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R40-UNDER-TOWER-PREP-HIT-PREVENTS-ALLIED-TOWER-CS-STEAL",
	name = "Iter42: When allied T1 shoots an enemy creep whose pre-fatal remainder exceeds core actual damage (e.g. 550 HP vs 92 actual tower dmg -> 90 HP > 56 core dmg), native_laning MUST issue 1 prep-hit, and stop once remainder <= core dmg",
	source = "Iter42 / laning/native_laning.lua (under-tower best.twPrep)",
}, function()
	local t1 = Vector(4900, -6100, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1400, level = 4, hpPct = 0.85, maxHp = 800, atkDmg = 80, atkRange = 150, loc = Vector(t1.x + 280, t1.y + 80, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, hpPct = 0.90, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.90, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 950,  level = 3, hpPct = 0.90, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 950,  level = 3, hpPct = 0.85, loc = Vector(3980, -5020, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(t1.x + 350, t1.y + 80, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(t1.x + 380, t1.y + 80, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.25 } },
		laneCreeps = {
			-- Mock GetActualIncomingDamage(PHYSICAL) is 0.70x -> core 80 raw = 56 act; T1 tower 132 raw = 92.4 act.
			-- 550 HP -> 5 tower shots leave 88 HP > 56 act -> tower 6th shot would steal it unless core prep-hits!
			{ team = TEAM_DIRE, loc = Vector(t1.x + 360, t1.y + 80, 128), hp = 550, maxHp = 550 },
		},
	})
	local botT1 = WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]
	botT1._atkDmg = 132
	botT1._attackTarget = WORLD.laneCreeps[1]
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local prepHit = nil
	w.allies[1].Action_AttackUnit = function(_, u) prepHit = u end
	NL.Think(w.allies[1], st)
	AssertEq(prepHit, WORLD.laneCreeps[1],
		"Core under allied T1 MUST deal 1 prep-hit on a 550 HP creep when tower shots would leave 88 HP (> 56 core actual dmg)")

	-- After 1 prep-hit, creep HP is 494 -> 5 tower shots leave 32 HP (<= 56 core actual dmg) -> MUST NOT hit again!
	WORLD.laneCreeps[1]._hp = 494
	local secondHit = nil
	w.allies[1].Action_AttackUnit = function(_, u) secondHit = u end
	NL.Think(w.allies[1], st)
	AssertTrue(secondHit == nil,
		"Once 1 prep-hit lowers pre-fatal remainder to 32 HP (<= 56 core actual dmg), core MUST wait instead of over-hitting")
end)

Test({
	id = "R40-TREE-REGEN-NOT-BLOCKED-BY-STALE-TARGET-DURING-RETREAT",
	name = "Iter42: Low-HP retreating or targeted laner with a nearby safe tree MUST still consume tree-regen instead of being blocked by a stale target; unsafe tree next to enemy MUST be rejected",
	source = "Iter42 / consumables_lotus.lua (nearby safe tree regen unblocked from IsWithoutTarget)",
}, function()
	local myLoc = Vector(5400, -5200, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 40, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1300, level = 3, hpPct = 0.70, loc = Vector(5700, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1300, level = 3, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, hpPct = 0.25, maxHp = 800, loc = myLoc, activeMode = BOT_MODE_RETREAT, activeModeDesire = 0.85 },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 1350, level = 3, hpPct = 0.85, loc = Vector(5850, -4750, 128) },
		},
	})
	local bot = w.allies[5]
	-- Stale target & attackTarget left over from prior harass/combat
	bot._target = w.enemies[1]
	bot._attackTarget = w.enemies[1]

	-- Safe nearby tree behind our hero (240u away, >700u from enemy) -> MUST eat!
	WORLD.trees = { Vector(5220, -5360, 128) }
	local dSafe, trSafe = w.evalTreeConsumable(bot)
	AssertGt(dSafe, 0, "Hurt retreating hero with stale target MUST eat nearby safe tree")
	AssertEq(trSafe, 1, "MUST select the safe tree")

	-- Also when in laning mode with a stale target (adjacent safe tree <=360u) -> MUST eat!
	bot._activeMode = BOT_MODE_LANING
	local dLane, trLane = w.evalTreeConsumable(bot)
	AssertGt(dLane, 0, "Hurt laner with stale target MUST still eat adjacent safe tree")
	AssertEq(trLane, 1, "MUST select adjacent safe tree in laning mode")

	-- Unsafe tree sitting right next to enemy hero (200u from enemy, 280u from bot) -> MUST NOT eat!
	WORLD.trees = { Vector(5680, -4900, 128) }
	local dUnsafe = w.evalTreeConsumable(bot)
	AssertEq(dUnsafe, 0, "MUST reject unsafe tree sitting next to enemy hero")
end)

Test({
	id = "R40-EMERGENCY-INSTANT-POOL-HEAL-AT-35PCT-HP",
	name = "Iter42: Retreating or contested hero at 35% HP MUST immediately consume instant pool-heal fruit instead of dying waiting for <25% HP",
	source = "Iter42 / consumables_lotus.lua (ConsiderHealingLotus emergency < 0.40)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 7 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.70, loc = Vector(5700, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2000, level = 5, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.35, maxHp = 850, loc = Vector(5400, -5200, 128), activeMode = BOT_MODE_RETREAT, activeModeDesire = 0.80 },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 2100, level = 5, hpPct = 0.90, loc = Vector(5750, -4900, 128) },
		},
	})
	local d = w.evalLotusConsumable(w.allies[5])
	AssertGt(d, 0, "Contested retreating hero at 35% HP MUST immediately consume instant pool-heal fruit")
end)

Test({
	id = "R40-SHORT-RANGED-SUPPORT-STACKS-LONG-RANGED-NEUTRALS-EARLY",
	name = "Iter42: A 330u short-ranged Pos 5 stacking a camp of 500u ranged neutrals MUST initiate stack aggro early (around :54.0) instead of waiting until :55.2 and letting ranged neutrals stand inside the box",
	source = "Iter42 / aba_stack_pull.lua (rangedNeutShift when maxNeutRange > atkRangeT)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 53.8, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1300, level = 3, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1300, level = 3, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, hpPct = 0.85, atkRange = 330, ms = 325, loc = Vector(smallLoc.x + 480, smallLoc.y - 40, 136) },
		},
		enemies = {},
		neutralCreeps = {
			{ loc = Vector(smallLoc.x + 15, smallLoc.y, 136), hp = 400, maxHp = 400, atkRange = 500 },
			{ loc = Vector(smallLoc.x - 15, smallLoc.y, 136), hp = 400, maxHp = 400, atkRange = 500 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 15, 136), hp = 450, maxHp = 450, atkRange = 600 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des or 0, 0.85, "Pos 5 MUST arm Small Camp stack at 3:53.8 (got " .. tostring(des) .. ")")
	AssertEq(reason, "support_jungle_stack", "Expected support_jungle_stack")
	-- Advance to 3:54.0: with 600u ranged neutrals vs 330u hero, effStackStart ~54.37 -> triggerSec ~53.4 -> MUST walk in / attack now!
	WORLD.time = 3 * 60 + 54.0
	SP.Think(w.allies[5])
	local act = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(act ~= nil and (act.kind == "attack" or (act.kind == "move" and w.J.GetDistance(act.loc, smallLoc) < 350)),
		"330u Pos 5 vs 600u ranged neutrals MUST begin aggro approach/attack by 3:54.0 instead of holding at 520u staging")
end)

Test({
	id = "R40-SHORT-RANGED-PULL-FARM-NO-BIG-STACK-WHITTLE-AND-SEAMLESS-PULL",
	name = "Iter42: (1) Right after double-stacking at :02 near the Small Camp, Pos 5 MUST immediately arm safelane_small_pull instead of walking 2000u back to lane; (2) In pull_farm against 6 healthy neutrals, a 330u short-ranged Pos 5 MUST NOT whittle full-HP neutrals",
	source = "Iter42 / aba_stack_pull.lua (post-stack 21.5s seamless pull lead & isLongRanged>=480 pull_farm guard)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local neuts = {}
	for i = 1, 6 do neuts[i] = { loc = Vector(smallLoc.x + (i - 3) * 18, smallLoc.y, 136), hp = 420, maxHp = 420, atkRange = 300 } end
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 2.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(5800, -4800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.80, atkRange = 330, ms = 325, loc = Vector(smallLoc.x + 520, smallLoc.y - 40, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -4800, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5900, -4700, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.30 } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 60, smallLoc.y, 136), hp = 550, maxHp = 550 },
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 80, smallLoc.y + 20, 136), hp = 550, maxHp = 550 },
		},
		neutralCreeps = neuts,
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- 1) At 4:02 right beside the 6-creep Small Camp, Pos 5 MUST immediately arm safelane_small_pull!
	local dPull, rPull = SP.GetDesire(w.allies[5])
	AssertGe(dPull or 0, 0.84, "Pos 5 beside double-stacked Small Camp at 4:02 MUST seamlessly arm pull (got " .. tostring(dPull) .. ")")
	AssertEq(rPull, "safelane_small_pull", "Expected safelane_small_pull at 4:02")

	-- 2) Transition to pull_farm at 4:20 with 6 full-HP neutrals + 2 full-HP allied creeps -> 330u Pos 5 MUST NOT whittle full-HP neutrals!
	WORLD.time = 4 * 60 + 20.0
	w.allies[5]._loc = Vector(smallLoc.x + 280, smallLoc.y, 136)
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro -> attack
	WORLD.time = 4 * 60 + 21.2
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	w.allies[5]._actions = {}
	SP.Think(w.allies[5]) -- pull_farm tick: MUST hold safe standoff (>=460u), NEVER attack full-HP neutral!
	local lastAct = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(lastAct == nil or lastAct.kind ~= "attack",
		"330u short-ranged Pos 5 in pull_farm vs 6 full-HP neutrals MUST NOT whittle neutrals and tank 6-creep aggro")
end)

Test({
	id = "R40-REVEAL-CONSUMABLE-NO-FALSE-POP-ON-FOG-EDGE-JUKE",
	name = "Iter42: Reveal consumable MUST NOT fire when an enemy merely steps behind a tree/fog-edge (IsRadiusVisible=false) or out of combat, yet MUST still fire when an enemy vanishes in open visible ground during chase/combat",
	source = "Iter42 / consumables_lotus.lua (vanishedInSight IsRadiusVisible & combat/chase guard)",
}, function()
	local myLoc = Vector(5500, -4500, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 9 * 60 + 20, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2800, level = 6, hpPct = 0.85, loc = Vector(5600, -4400, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 3200, level = 7, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2700, level = 6, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1500, level = 5, hpPct = 0.80, loc = myLoc, activeMode = BOT_MODE_ATTACK, activeModeDesire = 0.85 },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 2400, level = 5, hpPct = 0.70, canBeSeen = false, lastSeenAgo = 0.5, lastSeenLoc = Vector(5950, -4200, 128), loc = Vector(5950, -4200, 128) },
		},
	})
	-- 1) Enemy stepped into tree-line / fog-edge (180u radius NOT fully visible) -> MUST NOT waste reveal consumable!
	WORLD.radiusVisibleFn = function() return false end
	local dFogEdge = w.evalRevealConsumable(w.allies[5])
	AssertEq(dFogEdge, 0, "MUST NOT waste reveal consumable when enemy merely walked into tree/fog edge")

	-- 2) Enemy vanished in open visible terrain during active chase within 780u -> MUST fire reveal consumable!
	WORLD.radiusVisibleFn = function() return true end
	local dOpenInvis = w.evalRevealConsumable(w.allies[5])
	AssertGt(dOpenInvis, 0, "MUST pop reveal consumable when enemy vanishes in open visible ground during chase")
end)

Test({
	id = "R40-FRAGILE-NO-HEAL-LANER-UNDER-T1-PEELS-BEFORE-DUO-DIVE",
	name = "Iter42: A fragile 28% HP (228/810) laner with ZERO healing consumables facing 2 enemy heroes pressing within 1020u of allied T1 MUST peel >=0.85 before eating a dive stun combo",
	source = "Iter42 / retreat/retreat_desire.lua (fragileNoHealDuo 1080u hasCloseDiveEnemy)",
}, function()
	local t1 = Vector(4900, -6100, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 10, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1150, level = 3, hpPct = 0.85, loc = Vector(t1.x + 200, t1.y + 150, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1350, level = 4, hpPct = 0.85, loc = Vector(-200, -150, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1200, level = 3, hpPct = 0.85, loc = Vector(-6000, 5200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 850,  level = 3, hpPct = 0.85, loc = Vector(-5900, 5100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 830,  level = 3, hpPct = 0.28, maxHp = 810, loc = Vector(t1.x + 60, t1.y + 160, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(t1.x + 760, t1.y + 850, 128) },
			{ pid = 6, pos = 4, lane = LANE_BOT, nw = 1080, level = 3, hpPct = 0.90, loc = Vector(t1.x + 920, t1.y + 420, 128) },
		},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertGe(des or 0, 0.85,
		string.format("Fragile 228/810 HP zero-heal laner with 2 enemies pressing within 1020u of T1 MUST peel >=0.85 (got %.2f)", des or 0))
end)
