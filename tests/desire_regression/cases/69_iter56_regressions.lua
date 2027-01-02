-- Suite 69: Iter-56 regressions
--   1) Nighttime locked healer-neutral small camp unlocks clear-pull when wave pushes so safelane never deadlocks 5 minutes
--   2) Melee Pos 5 daytime body-pull on 500-range healer small camp caps shift so neutrals don't leash back before :00
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R54-NIGHT-HEALER-LOCKED-SMALL-CAMP-ALLOWS-CLEAR-PULL",
	name = "Iter56: After a nighttime stack attempt on a healer-neutral small camp locks out re-stacking, Pos 5 MUST still be allowed to pull the unstacked camp when the wave pushes (eqAmt>=0.42) so allied creeps clear & reset the camp next minute",
	source = "Iter56 / aba_stack_pull.lua (nightHealerClear pull unlock for unstackable nighttime healer small camp)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 5 * 60 + 53.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1600, level = 4, hpPct = 0.85, loc = Vector(6100, -4100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1800, level = 5, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 4, hpPct = 0.85, loc = Vector(-5900, 4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.90, atkRange = 150, ms = 310, loc = Vector(smallLoc.x + 280, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6100, -4100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6200, -4000, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.48 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 450, maxHp = 450, atkRange = 500, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 400 },
			{ loc = Vector(smallLoc.x - 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 400 },
		},
	})
	WORLD.timeOfDay = 0.05 -- Nighttime
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- 1) First nighttime stack attempt at 5:55 -> pull_out -> finishes at 6:01.5
	WORLD.time = 5 * 60 + 55.2
	local d1, r1 = SP.GetDesire(w.allies[5])
	AssertGe(d1 or 0, 0.85, "Initial nighttime stack must arm before failure lock")
	SP.Think(w.allies[5])
	WORLD.time = 5 * 60 + 55.6
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5])
	WORLD.time = 6 * 60 + 1.5
	SP.GetDesire(w.allies[5]) -- completes stack -> sets lastStackMin = 6

	-- 2) At 6:14 (still nighttime, camp still only 3 creeps -> lock SharedCampNightHealer!), wave pushed (0.48 >= 0.42):
	--    Pos 5 MUST unlock safelane_small_pull on :19 window (sec<34) to drag allied wave in and clear the unstackable healer camp!
	WORLD.time = 6 * 60 + 14.0
	local dPull, rPull = SP.GetDesire(w.allies[5])
	AssertGe(dPull or 0, 0.78, string.format("Nighttime locked healer small camp MUST unlock clear-pull when wave pushes (got d=%.2f r=%s)", dPull or 0, tostring(rPull)))
	AssertEq(rPull, "safelane_small_pull", "Expected safelane_small_pull to clear locked nighttime healer camp")
end)

Test({
	id = "R54-MELEE-DAYTIME-HEALER-STACK-PULLOUT-TIMING",
	name = "Iter56: A melee Pos 5 (150 range, 300 MS) body-pulling a 500-range healer small camp during daytime MUST NOT pull out prematurely at :53.45 (which leashes creeps back into spawn box before :00), and MUST pull out cleanly by :53.85",
	source = "Iter56 / aba_stack_pull.lua (bodyPullStack shiftReach=220 & cap 1.22s)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1 * 60 + 52.4, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(6000, -4900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1000, level = 2, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 800,  level = 2, hpPct = 0.85, loc = Vector(-5900, 4700, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 800,  level = 2, hpPct = 0.85, atkRange = 150, ms = 300, loc = Vector(smallLoc.x + 340, smallLoc.y, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6000, -4900, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6100, -4800, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.35 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 450, maxHp = 450, atkRange = 500, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 400 },
			{ loc = Vector(smallLoc.x - 40, smallLoc.y, 136), hp = 500, maxHp = 500, atkRange = 400 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local d, r = SP.GetDesire(w.allies[5])
	AssertGe(d or 0, 0.88, "Melee Pos 5 must arm support_jungle_stack")
	AssertEq(r, "support_jungle_stack", "Expected support_jungle_stack")

	-- Approach -> aggro at 1:53.45: even if ranged neutral already targets hero, DO NOT sprint out too early!
	WORLD.time = 1 * 60 + 53.45
	WORLD.neutralCreeps[1]._attackTarget = w.allies[5]
	w.allies[5]._actions = {}
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro tick at 53.45: must NOT jump to pull_out (+800 east) yet!
	local actEarly = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(actEarly ~= nil and actEarly.kind == "move" and actEarly.loc.x < smallLoc.x + 500,
		string.format("Melee Pos 5 MUST NOT sprint out prematurely at :53.45 (got x=%.0f vs camp x=%.0f)", actEarly and actEarly.loc and actEarly.loc.x or 0, smallLoc.x))

	-- By 1:53.85, sprint cleanly east along stack ray!
	WORLD.time = 1 * 60 + 53.85
	w.allies[5]._actions = {}
	SP.Think(w.allies[5])
	local actOut = w.allies[5]._actions[#w.allies[5]._actions]
	AssertTrue(actOut ~= nil and actOut.kind == "move" and actOut.loc.x >= smallLoc.x + 800,
		string.format("Melee Pos 5 MUST sprint east along stack ray by :53.85 (got x=%.0f vs camp x=%.0f)", actOut and actOut.loc and actOut.loc.x or 0, smallLoc.x))
end)
