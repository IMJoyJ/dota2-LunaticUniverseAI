-- ============================================================================
-- Suite 53: Iter-39 Safelane Double-Stack & Pull Ownership Regressions (100% Neutral)
-- Covers:
--   1) R37-STACKED-SMALL-CAMP-PERSISTS-PAST-1MIN: A double-stacked safelane
--      Small Camp recorded 2 minutes earlier MUST remain pull-ready instead of
--      expiring after 1 minute and getting skipped on :51/:21.
--   2) R37-SAFELANE-POS5-NO-INNER-JUNGLE-STACK-HIJACK: During laning phase
--      (6m..10m), a Safelane Pos 5 whose Small Camp is ALREADY double-stacked
--      MUST NOT walk 2,000u into inner jungle to stack secondary camps instead
--      of staying to pull the double-stacked Small Camp.
--   3) R37-PULL-FARM-BEATS-ROAM-DETOUR: Active Pos 5 pull_farm desire MUST
--      reach >= 0.90 so Pos 5 finishes last-hitting/denying her pulled Small
--      Camp instead of abandoning 6 neutrals for a 0.88 side-objective detour.
-- ============================================================================

local function MakeSixSmallNeutrals(campLoc)
	return {
		{ loc = campLoc, hp = 320, maxHp = 400 },
		{ loc = Vector(campLoc.x + 25, campLoc.y, 128), hp = 350, maxHp = 400 },
		{ loc = Vector(campLoc.x - 25, campLoc.y, 128), hp = 400, maxHp = 400 },
		{ loc = Vector(campLoc.x, campLoc.y + 25, 128), hp = 400, maxHp = 400 },
		{ loc = Vector(campLoc.x, campLoc.y - 25, 128), hp = 400, maxHp = 400 },
		{ loc = Vector(campLoc.x + 20, campLoc.y + 20, 128), hp = 400, maxHp = 400 },
	}
end

Test({
	id = "R37-STACKED-SMALL-CAMP-PERSISTS-PAST-1MIN",
	name = "Iter39: Double-stacked safelane Small Camp remembered 2 minutes earlier MUST still pull on :51 instead of expiring after 1 minute",
	source = "Iter39 / aba_stack_pull.lua (SharedSmallCampStacked 4m persistence)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 2, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1200, level = 3, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5800, 5000, 128) },
			{ pid = 6, pos = 2, nw = 1500, level = 4, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1300, level = 3, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 900,  level = 2, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 850,  level = 2, hpPct = 0.85, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1200, level = 3, loc = Vector(5200, -6100, 128) },
			{ pid = 1, pos = 2, nw = 1500, level = 4, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 1300, level = 3, loc = Vector(-6200, 4200, 128) },
			{ pid = 3, pos = 4, nw = 950,  level = 2, loc = Vector(-6100, 4000, 128) },
			{ pid = 4, pos = 5, nw = 850,  level = 2, loc = Vector(5000, -6200, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- Witness 6 neutrals in Dire Small Camp at 2:02 to populate SharedSmallCampStacked
	SP.GetDesire(w.allies[5])

	-- Advance 2 full minutes to 4:44 (curMin=4, 2m after stackedMin=2) and move Pos 5 1100u away (fogged camp)
	WORLD.time = 4 * 60 + 44
	w.allies[5]._loc = Vector(-5050, 4950, 128)
	local des, reason = SP.GetDesire(w.allies[5])
	AssertTrue(des >= 0.80 and reason == "safelane_small_pull",
		string.format("Double-stacked Small Camp from 2m ago MUST still trigger safelane_small_pull at 4:44 (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R37-SAFELANE-POS5-NO-INNER-JUNGLE-STACK-HIJACK",
	name = "Iter39: During laning (7m), Safelane Pos 5 with already double-stacked Small Camp MUST NOT detour to inner-jungle camp stack at :46",
	source = "Iter39 / aba_stack_pull.lua (safeSmallAlreadyStacked guard)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local innerLoc = Vector(-2595.5, 3850.1, 310.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 5, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 6, hpPct = 0.90, lane = LANE_TOP, loc = Vector(-5900, 4900, 128) },
			{ pid = 6, pos = 2, nw = 2800, level = 7, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2600, level = 6, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1800, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1500, level = 5, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 2400, level = 6, loc = Vector(5200, -6100, 128) },
			{ pid = 1, pos = 2, nw = 2800, level = 7, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 2400, level = 5, loc = Vector(-6200, 4100, 128) },
			{ pid = 3, pos = 4, nw = 1700, level = 5, loc = Vector(-6100, 3900, 128) },
			{ pid = 4, pos = 5, nw = 1500, level = 5, loc = Vector(5000, -6200, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = (function()
			local t = MakeSixSmallNeutrals(smallLoc)
			t[#t + 1] = { loc = innerLoc, hp = 500, maxHp = 500 }
			return t
		end)(),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- Witness 6 neutrals in Small Camp so SharedSmallCampStacked is set
	SP.GetDesire(w.allies[5])

	-- At 7:46, stand near inner camp while an enemy contests Small Camp (blocking pull -> reaches EvaluateJungleStack)
	WORLD.time = 7 * 60 + 46
	w.allies[5]._loc = Vector(-3200, 4250, 128)
	w.enemies[3]._loc = Vector(-4250, 4800, 128)
	local des, reason = SP.GetDesire(w.allies[5])
	AssertTrue(reason ~= "support_jungle_stack",
		string.format("Safelane Pos 5 with already double-stacked Small Camp MUST NOT detour to inner-jungle stack (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R37-PULL-FARM-BEATS-ROAM-DETOUR",
	name = "Iter39: Active Pos 5 pull_farm MUST return >= 0.90 so side-objective detours (0.88) never steal Pos 5 off her pulled Small Camp",
	source = "Iter39 / aba_stack_pull.lua (pull_farm 0.90 priority)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 8 * 60 + 21.5, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2600, level = 6, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5900, 4900, 128) },
			{ pid = 6, pos = 2, nw = 3000, level = 8, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2800, level = 6, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1600, level = 5, hpPct = 0.85, atkDmg = 52, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 120, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6100, 4100, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 4050, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.45 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 80, smallLoc.y, 128), hp = 400, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	AssertGe(SP.GetDesire(w.allies[5]), 0.80, "Arm double-stacked Small Camp pull")
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- issues aggro attack
	WORLD.time = 8 * 60 + 22.8
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	WORLD.time = 8 * 60 + 24.0
	local des = SP.GetDesire(w.allies[5])
	AssertGe(des, 0.90, string.format("Active Pos 5 pull_farm MUST return >= 0.90 to beat 0.88 side detours (got %.2f)", des or 0))
end)

Test({
	id = "R37-NIGHT-FOG-EDGE-NO-WIPE-STACKED-SMALL-CAMP",
	name = "Iter39: Partial tree/night-fog vision at 600u seeing <=4 neutrals MUST NOT wipe remembered double-stacked Small Camp; only close-up (<=460u) inspection clears it",
	source = "Iter39 / aba_stack_pull.lua (visConfirmedLow dSmall<=460 guard)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 5, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1800, level = 5, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5800, 5000, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 6, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 5, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1200, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1100, level = 4, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1800, level = 5, loc = Vector(5200, -6100, 128) },
			{ pid = 1, pos = 2, nw = 2000, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 1800, level = 5, loc = Vector(-6200, 4200, 128) },
			{ pid = 3, pos = 4, nw = 1200, level = 4, loc = Vector(-6100, 4000, 128) },
			{ pid = 4, pos = 5, nw = 1100, level = 4, loc = Vector(5000, -6200, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5]) -- populate SharedSmallCampStacked at 4:05

	-- At 6:44 (nighttime), stand 600u away seeing only 2 neutrals through trees -> MUST keep double-stack memory and pull!
	WORLD.time = 6 * 60 + 44
	w.allies[5]._loc = Vector(smallLoc.x - 600, smallLoc.y, 128)
	WORLD.neutralCreeps = { WORLD.neutralCreeps[1], WORLD.neutralCreeps[2] }
	local desEdge, reasonEdge = SP.GetDesire(w.allies[5])
	AssertTrue(desEdge >= 0.80 and reasonEdge == "safelane_small_pull",
		string.format("Partial vision at 600u seeing 2 creeps MUST NOT wipe double-stacked Small Camp (got des=%.2f reason=%s)", desEdge or 0, tostring(reasonEdge)))

	-- Stepping inside the camp clearing (200u <= 460u) and seeing only 2 creeps DOES confirm unstacked -> refuses single-pull!
	WORLD.time = 6 * 60 + 46
	w.allies[5]._loc = Vector(smallLoc.x - 200, smallLoc.y, 128)
	local desClose, reasonClose = SP.GetDesire(w.allies[5])
	AssertTrue(reasonClose ~= "safelane_small_pull",
		string.format("Close-up <=460u inspection seeing only 2 creeps MUST clear stacked memory and refuse single-pull (got des=%.2f reason=%s)", desClose or 0, tostring(reasonClose)))
end)

Test({
	id = "R37-SAFELANE-POS5-YIELDS-DISTANT-BOUNTY-TO-PULL",
	name = "Iter39: At 8:18 Safelane Pos 5 with double-stacked Small Camp ready MUST yield distant (>1200u) own-jungle Bounty Rune to pull first",
	source = "Iter39 / rune/rune_desire.lua + aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local bountyLoc = Vector(-996, 4431, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 8 * 60 + 5, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2800, level = 7, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5900, 4900, 128) },
			{ pid = 6, pos = 2, nw = 3000, level = 8, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2800, level = 7, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1900, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1600, level = 5, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5]) -- populate SharedSmallCampStacked

	WORLD.time = 8 * 60 + 18
	w.allies[5]._loc = Vector(-4400, 4700, 128) -- ~506u from Small Camp, ~3414u from Bounty
	local origGetLoc, origGetStat, origGetType = _G.GetRuneSpawnLocation, _G.GetRuneStatus, _G.GetRuneType
	_G.GetRuneSpawnLocation = function(r) if r == RUNE_BOUNTY_1 then return bountyLoc end return origGetLoc(r) end
	_G.GetRuneStatus = function(r) if r == RUNE_BOUNTY_1 then return RUNE_STATUS_AVAILABLE end return RUNE_STATUS_MISSING end
	_G.GetRuneType = function(r) if r == RUNE_BOUNTY_1 then return RUNE_BOUNTY end return RUNE_INVALID end
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local dRune5 = runeMode.GetDesire()
	_G.GetRuneSpawnLocation, _G.GetRuneStatus, _G.GetRuneType = origGetLoc, origGetStat, origGetType
	AssertLe(dRune5, 0.05,
		string.format("At 8:18 Safelane Pos 5 MUST yield distant (>1200u) own-jungle Bounty to double-stacked Small Camp pull (got %.2f)", dRune5 or 0))
end)

Test({
	id = "R37-CONCEDED-T2-IMMEDIATE-EVACUATE",
	name = "Iter39: A solo core standing right on an already-conceded undefendable outer T2 MUST immediately evacuate (>=0.96 retreat) when enemies approach",
	source = "Iter39 / retreat/retreat_desire.lua (nearUndefOuter immediate peel)",
}, function()
	local topT2Loc = Vector(-128, 6016, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 43 * 60 + 15, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 16000, level = 21, hpPct = 0.85, loc = Vector(-300, 6010, 128) },
			{ pid = 6, pos = 2, nw = 11000, level = 18, hpPct = 0.90, loc = Vector(6500, 500, 128) },
			{ pid = 7, pos = 3, nw = 12500, level = 17, hpPct = 0.95, loc = Vector(2400, 4200, 128) },
			{ pid = 8, pos = 4, nw = 6000,  level = 15, hpPct = 0.95, loc = Vector(3100, 3400, 128) },
			{ pid = 9, pos = 5, nw = 8500,  level = 16, hpPct = 0.95, loc = Vector(2500, 5600, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 14000, level = 19, hpPct = 0.95, loc = Vector(-1400, 5600, 128) },
			{ pid = 1, pos = 2, nw = 16000, level = 21, hpPct = 0.95, loc = Vector(-1500, 5500, 128) },
			{ pid = 2, pos = 3, nw = 17000, level = 18, hpPct = 0.95, loc = Vector(-1600, 5400, 128) },
			{ pid = 3, pos = 4, nw = 10000, level = 17, hpPct = 0.95, loc = Vector(-1700, 5550, 128) },
			{ pid = 4, pos = 5, nw = 8500,  level = 16, hpPct = 0.95, loc = Vector(-1750, 5650, 128) },
		},
	})
	local topT2 = GetTower(TEAM_DIRE, TOWER_TOP_2)
	topT2._loc = topT2Loc
	w.State.undefendable[LANE_TOP] = { untilTime = WORLD.time + 14.0, tower = topT2 }
	w.J.Utils.GameStates.undefendableTowers = w.State.undefendable
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertGe(des, 0.96,
		string.format("Solo core standing on a conceded undefendable outer T2 MUST immediately evacuate (>=0.96 retreat, got %.2f)", des or 0))
end)

Test({
	id = "R37-LOW-HP-REFILL-ALIGNED-NO-36-40-DEADZONE",
	name = "Iter39: Post-laning non-sustain core at 37% HP (below farm 40% camp gate) within 6400u of Fountain MUST trigger sticky fountain refill (>=0.80) with zero 36-40% deadzone",
	source = "Iter39 / retreat/retreat_desire.lua (0.40 refill alignment & charged bottle check)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 12 * 60 + 30, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 4200, level = 8, hpPct = 0.85, loc = Vector(-5500, 4800, 128) },
			{ pid = 6, pos = 2, nw = 2800, level = 8, hpPct = 0.37, healthRegen = 3.5, loc = Vector(3200, 3200, 128) },
			{ pid = 7, pos = 3, nw = 3500, level = 7, hpPct = 0.85, loc = Vector(5800, -4200, 128) },
			{ pid = 8, pos = 4, nw = 2100, level = 6, hpPct = 0.85, loc = Vector(5500, -3900, 128) },
			{ pid = 9, pos = 5, nw = 2200, level = 6, hpPct = 0.85, loc = Vector(-4200, 4400, 128) },
		},
		enemies = {},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertGe(des, 0.80,
		string.format("Non-sustain core at 37%% HP within 6400u of Fountain MUST trigger sticky refill (>=0.80, got %.2f)", des or 0))
end)

Test({
	id = "R37-PRESTAGE-HG-FREES-HEALTHY-BASE-CORE-FAR-T2",
	name = "Iter39: During non-Aegis conceded outer Mid T2 siege (>2350u from T3, T2 >=35% HP), a healthy Pos 2 near Base (>2200u from T2) MUST be exempt from prestage_hg so she farms instead of idling at T3",
	source = "Iter39 / strategy/tower_defense.lua (canCoreSplitFarmPre)",
}, function()
	local midT2Loc = Vector(2496, 2112, 128)
	local midT3Loc = Vector(4272, 3759, 256)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 18 * 60 + 40, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 5500, level = 10, hpPct = 0.90, loc = Vector(-4200, 5200, 128) },
			{ pid = 6, pos = 2, nw = 4200, level = 10, hpPct = 0.95, loc = Vector(5110, 4959, 256) },
			{ pid = 7, pos = 3, nw = 4100, level = 9,  hpPct = 0.95, loc = Vector(4100, 3400, 256) },
			{ pid = 8, pos = 4, nw = 2600, level = 8,  hpPct = 0.95, loc = Vector(4150, 3500, 256) },
			{ pid = 9, pos = 5, nw = 3200, level = 8,  hpPct = 0.95, loc = Vector(4500, 3900, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 5200, level = 9,  hpPct = 0.95, loc = Vector(2250, 1700, 128) },
			{ pid = 1, pos = 2, nw = 7200, level = 11, hpPct = 0.95, loc = Vector(2300, 1650, 128) },
			{ pid = 2, pos = 3, nw = 4800, level = 9,  hpPct = 0.95, loc = Vector(2200, 1600, 128) },
			{ pid = 3, pos = 4, nw = 3900, level = 8,  hpPct = 0.95, loc = Vector(2100, 1550, 128) },
			{ pid = 4, pos = 5, nw = 3200, level = 7,  hpPct = 0.95, loc = Vector(2050, 1500, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_MID_1] = true } },
	})
	local midT2 = GetTower(TEAM_DIRE, TOWER_MID_2)
	local midT3 = GetTower(TEAM_DIRE, TOWER_MID_3)
	midT2._loc = midT2Loc; midT2._hp = 2000; midT2._maxHp = 2500
	midT3._loc = midT3Loc
	w.Strategy.UpdateTracker()
	local evP2 = w.Strategy.EvaluateTowerDefense(w.allies[2], LANE_MID, midT2, 2)
	local evP3 = w.Strategy.EvaluateTowerDefense(w.allies[3], LANE_MID, midT2, 2)
	AssertEq(evP2.decision, "prestage_hg", string.format("5-man behind Mid T2 siege MUST return prestage_hg (got %s)", tostring(evP2.decision)))
	AssertFalse(evP2.assigned, "Healthy Pos 2 away from doomed Mid T2 while non-Aegis enemies are >2350u from T3 MUST NOT be trapped AFK behind T3")
	AssertTrue(evP3.assigned, "Pos 3 defender MUST remain assigned to prestage_hg behind Mid T3")
end)

Test({
	id = "R37-ALIVE-T2-DEPTH-COUNTS-IMMINENT-RESPAWNS",
	name = "Iter39: During a T2 push when 2 enemies are alive and 1 respawns in <=8s, IsBehindAlivePushT2 MUST block diving behind the standing enemy T2 into respawn ambush",
	source = "Iter39 / strategy/invade_routes.lua (imminent respawn count)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 31 * 60 + 40, activeBotIdx = 4,
		allies = {
			{ pid = 5, pos = 1, nw = 10200, level = 15, loc = Vector(-2550, -2160, 128) },
			{ pid = 6, pos = 2, nw = 8200,  level = 15, loc = Vector(-2630, -1620, 128) },
			{ pid = 7, pos = 3, nw = 6800,  level = 13, loc = Vector(-2460, -2200, 128) },
			{ pid = 8, pos = 4, nw = 5600,  level = 13, loc = Vector(-2800, -2500, 128) },
			{ pid = 9, pos = 5, nw = 7000,  level = 13, loc = Vector(-2100, -1980, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 7800,  level = 13, alive = false, respawnRemaining = 5,  loc = Vector(-7100, -6100, 128) },
			{ pid = 1, pos = 2, nw = 9900,  level = 14, alive = false, respawnRemaining = 14, loc = Vector(-3075, 2172, 128) },
			{ pid = 2, pos = 3, nw = 10800, level = 14, alive = true,  loc = Vector(-4385, -4037, 128) },
			{ pid = 3, pos = 4, nw = 5500,  level = 11, alive = true,  hpPct = 0.33, loc = Vector(-4424, -3679, 128) },
			{ pid = 4, pos = 5, nw = 6000,  level = 10, alive = false, respawnRemaining = 4,  loc = Vector(-3099, 2072, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_MID_1] = true } },
	})
	local midT2 = GetTower(TEAM_RADIANT, TOWER_MID_2)
	local twLoc = midT2:GetLocation()
	local ancLoc = GetAncient(TEAM_RADIANT):GetLocation()
	local behindPt = w.J.VectorTowards(twLoc, ancLoc, 950)
	w.Strategy.UpdateTracker()
	w.State.pushCampaign = { active = true, lane = LANE_MID, targetTier = 2 }
	-- With 2 alive and all 3 dead >20s from respawn, diving behind T2 is NOT blocked by >=3 guard
	AssertFalse(w.Strategy.IsBehindAlivePushT2(behindPt, 0.33, 5),
		"With only 2 enemies alive and all dead >20s out, behind-T2 chase stays allowed")
	-- Once a dead enemy is <=8s from respawn (3 effective enemies), behind-T2 dive MUST be blocked!
	w.State.enemies[0].reviveTime = 5.0
	w.State.enemies[4].reviveTime = 4.0
	local blocked = w.Strategy.IsBehindAlivePushT2(behindPt, 0.33, 5)
	AssertTrue(blocked, "Chasing 950u behind alive enemy Mid T2 when 2 enemies are alive + 2 respawn in <=5s MUST be blocked")
end)

Test({
	id = "R37-BEHIND-DARK-TOWERLESS-CORNER-BLOCKED",
	name = "Iter39: Behind team (-6k) immobile core MUST NOT walk >7600u into a dark towerless quadrant when >=3 enemies are missing in Fog, but MAY counter-push it when enemies show elsewhere",
	source = "Iter39 / strategy/behind_safe_farm.lua (dark towerless corner guard)",
}, function()
	local deepTopCorner = Vector(-4500, 7600, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 36 * 60 + 20, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 10500, level = 15, loc = Vector(3500, 1000, 128) },
			{ pid = 6, pos = 2, nw = 9000,  level = 15, loc = Vector(1500, 4800, 128) },
			{ pid = 7, pos = 3, nw = 7500,  level = 14, loc = Vector(2000, 3000, 128) },
			{ pid = 8, pos = 4, nw = 5500,  level = 13, loc = Vector(5500, 2000, 128) },
			{ pid = 9, pos = 5, nw = 7000,  level = 14, loc = Vector(2500, 4200, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 11500, level = 16, canBeSeen = false, lastSeenAgo = 25, loc = Vector(0, 0, 128) },
			{ pid = 1, pos = 2, nw = 12500, level = 17, canBeSeen = false, lastSeenAgo = 25, loc = Vector(0, 0, 128) },
			{ pid = 2, pos = 3, nw = 13500, level = 16, canBeSeen = false, lastSeenAgo = 25, loc = Vector(0, 0, 128) },
			{ pid = 3, pos = 4, nw = 7500,  level = 13, canBeSeen = false, lastSeenAgo = 25, loc = Vector(0, 0, 128) },
			{ pid = 4, pos = 5, nw = 6500,  level = 12, canBeSeen = false, lastSeenAgo = 25, loc = Vector(0, 0, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
	})
	w.Strategy.UpdateTracker()
	local _, safeFog = w.Strategy.GetSafeFarmScore(w.allies[2], deepTopCorner, true)
	AssertFalse(safeFog, "Immobile behind core MUST NOT farm 10800u deep in a towerless quadrant when 5 enemies are missing in Fog")

	-- When 4 enemies SHOW far away on Bot lane (missingAlive <= 1), counter-pushing Top lane is safe!
	WORLD.time = WORLD.time + 2.0
	for i = 1, 4 do
		w.enemies[i]._loc = Vector(5200, -4500, 128)
		w.enemies[i]._canBeSeen = true
		w.enemies[i]._lastSeenAgo = 0
	end
	w.Strategy.UpdateTracker()
	local _, safeShown = w.Strategy.GetSafeFarmScore(w.allies[2], deepTopCorner, true)
	AssertTrue(safeShown, "When 4 enemies show across the map on Bot lane, Top lane counter-push MUST remain safe")
end)

Test({
	id = "R37-LANING-LOW-HP-ZERO-REGEN-BEATS-LANING",
	name = "Iter39: During laning, a 27% HP Mid with ZERO regen items facing a long-range Lv7 enemy (atkRange 850 at 1050u) MUST retreat (>=0.86) to beat LANING(0.84)",
	source = "Iter39 / retreat/retreat_desire.lua (critLowLaneRet >= 0.85 & atkRange dive check)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 5, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5800, 4800, 128) },
			{ pid = 6, pos = 2, nw = 1200, level = 5, hpPct = 0.27, lane = LANE_MID, loc = Vector(550, 450, 128) },
			{ pid = 7, pos = 3, nw = 2100, level = 5, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, nw = 1400, level = 4, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, nw = 1300, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 4900, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 2200, level = 5, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 3600, level = 7, atkRange = 850, loc = Vector(-200, -250, 128) },
			{ pid = 2, pos = 3, nw = 2100, level = 5, loc = Vector(-6100, 4200, 128) },
			{ pid = 3, pos = 4, nw = 1400, level = 4, loc = Vector(-6000, 4000, 128) },
			{ pid = 4, pos = 5, nw = 1400, level = 4, loc = Vector(5600, -5300, 128) },
		},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des = retMode.GetDesire()
	AssertGe(des, 0.86,
		string.format("27%% HP Mid with zero regen vs Lv7 long-range enemy at 1050u MUST retreat >=0.86 to beat LANING(0.84) (got %.2f)", des or 0))
end)

Test({
	id = "R37-SAFELANE-POS5-PROFILE-A-NO-INNER-HIJACK",
	name = "Iter39: During laning (:54), Safelane Pos 5 walking right past an inner-jungle camp while Small Camp is ALREADY double-stacked MUST NOT self-stack inner camp via Profile A",
	source = "Iter39 / aba_stack_pull.lua (safeSmallAlreadyStacked above Profile A)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local innerLoc = Vector(-2595.5, 3850.1, 310.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 5, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1800, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5900, 4900, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1200, level = 3, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1100, level = 3, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = (function()
			local t = MakeSixSmallNeutrals(smallLoc)
			t[#t + 1] = { loc = innerLoc, hp = 500, maxHp = 500 }
			return t
		end)(),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5]) -- witness 6 neutrals in Small Camp -> SharedSmallCampStacked set

	-- At 4:54, Pos 5 walks right next to inner camp (300u away, inside Profile A 680u radius) after Bounty Rune
	WORLD.time = 4 * 60 + 54.0
	w.allies[5]._loc = Vector(innerLoc.x + 260, innerLoc.y, 128)
	local des, reason = SP.GetDesire(w.allies[5])
	AssertTrue(reason ~= "support_jungle_stack",
		string.format("Safelane Pos 5 with already double-stacked Small Camp MUST NOT Profile-A self-stack inner camp at :54 (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R37-NO-PULL-AWAY-DURING-T1-SIEGE-CATAPULT",
	name = "Iter39: Even with a double-stacked Small Camp, Safelane Pos 5 MUST NOT pull our allied wave away while enemy heroes + Siege Catapult are actively sieging our T1",
	source = "Iter39 / aba_stack_pull.lua (T1 siege pull guard)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 46.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1500, level = 4, hpPct = 0.55, lane = LANE_TOP, loc = Vector(-5050, 5650, 128) },
			{ pid = 6, pos = 2, nw = 1800, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1600, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1200, level = 3, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1100, level = 3, hpPct = 0.80, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1600, level = 4, loc = Vector(5200, -6100, 128) },
			{ pid = 1, pos = 2, nw = 1900, level = 5, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 1800, level = 4, loc = Vector(-5050, 5750, 128) },
			{ pid = 3, pos = 4, nw = 1300, level = 3, loc = Vector(-5150, 5650, 128) },
			{ pid = 4, pos = 5, nw = 1100, level = 3, loc = Vector(5000, -6200, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-4900, 5950, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-4950, 5900, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.25 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(-4900, 5900, 128), hp = 800, maxHp = 800, name = "npc_dota_goodguys_siege" },
			{ team = TEAM_RADIANT, loc = Vector(-4920, 5880, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(-4940, 5860, 128), hp = 500, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local topT1 = GetTower(TEAM_DIRE, TOWER_TOP_1)
	local t1Loc = topT1:GetLocation()
	w.enemies[3]._loc = Vector(t1Loc.x - 450, t1Loc.y - 200, 128)
	w.enemies[4]._loc = Vector(t1Loc.x - 520, t1Loc.y - 280, 128)
	WORLD.laneCreeps[1]._loc = Vector(t1Loc.x - 300, t1Loc.y - 100, 128)
	WORLD.laneCreeps[2]._loc = Vector(t1Loc.x - 320, t1Loc.y - 120, 128)
	WORLD.laneCreeps[3]._loc = Vector(t1Loc.x - 340, t1Loc.y - 140, 128)
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local des, reason = SP.GetDesire(w.allies[5])
	AssertTrue(reason ~= "safelane_small_pull",
		string.format("Pos 5 MUST NOT pull our allied wave away while enemies + Siege Catapult siege our T1 (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R37-POS5-CLEANS-SINGLE-LEFTOVER-SMALL-CAMP-BLOCKER",
	name = "Iter39: Healthy Safelane Pos 5 spotting 1 leftover neutral blocking Small Camp respawn before :51 MUST immediately clean it up via pull_farm (>=0.90)",
	source = "Iter39 / aba_stack_pull.lua (leftover Small Camp blocker cleanup)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 25.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2000, level = 5, hpPct = 0.80, lane = LANE_TOP, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, nw = 2200, level = 6, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2100, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1500, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1300, level = 4, hpPct = 0.72, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 180, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.30 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 320, maxHp = 400 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local des, reason = SP.GetDesire(w.allies[5])
	AssertTrue(des >= 0.90 and reason == "safelane_small_pull",
		string.format("Healthy Pos 5 spotting 1 leftover neutral in Small Camp at 7:25 MUST arm pull_farm >=0.90 to clear respawn blocker (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R37-POS5-YIELD-BOUNTY-POST-DOUBLE-STACK-WAIT",
	name = "Iter39: Right after double-stacking Small Camp (4:02..4:10), Safelane Pos 5 MUST yield distant Bounty Runes (ShouldYieldToStackPull=true) and NEVER lock inner-jungle stack at 4:40",
	source = "Iter39 / aba_stack_pull.lua (post-stack pull window hold & Profile-B early return)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local innerLoc = Vector(-2595.5, 3850.1, 310.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 2.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1600, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5500, 5200, 128) },
			{ pid = 6, pos = 2, nw = 1800, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1600, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1200, level = 3, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1100, level = 3, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 200, smallLoc.y, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.28 } },
		neutralCreeps = (function()
			local t = MakeSixSmallNeutrals(smallLoc)
			t[#t + 1] = { loc = innerLoc, hp = 500, maxHp = 500 }
			t[#t + 1] = { loc = Vector(innerLoc.x + 40, innerLoc.y, 310.7), hp = 500, maxHp = 500 }
			return t
		end)(),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- Witness 6 neutrals at 4:02 -> sets SharedSmallCampStacked; at 4:04 (before pull lead window), ShouldYieldToStackPull MUST stay true!
	SP.GetDesire(w.allies[5])
	WORLD.time = 4 * 60 + 4.0
	AssertTrue(SP.ShouldYieldToStackPull(w.allies[5]),
		"Safelane Pos 5 right after double-stack (4:04) MUST yield distant Bounty Runes until the :21 pull window")
	-- At 4:40 near inner camp, Profile B MUST NOT lock inner camp while Small Camp is double-stacked!
	WORLD.time = 4 * 60 + 40.0
	w.allies[5]._loc = Vector(innerLoc.x + 120, innerLoc.y + 380, 310.7)
	local des40, reason40 = SP.GetDesire(w.allies[5])
	AssertTrue(reason40 ~= "support_jungle_stack",
		string.format("Safelane Pos 5 at 4:40 with double-stacked Small Camp MUST NOT stack inner camp (got des=%.2f reason=%s)", des40 or 0, tostring(reason40)))
end)

Test({
	id = "R37-LANING-COURIER-NON-HEAL-STICKY-REFILL",
	name = "Iter39: Laning 20% HP Mid whose courier only carries non-healing gear MUST NOT be treated as having sustain, and MUST sticky-refill to Fountain (>=0.86) even after walking back behind T2",
	source = "Iter39 / retreat/retreat_desire.lua (HasCourierHealingConsumable & laning sticky refill)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 1800, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5800, 4800, 128) },
			{ pid = 6, pos = 2, nw = 1500, level = 5, hpPct = 0.20, healthRegen = 2.0, lane = LANE_MID, loc = Vector(1593, 1328, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 4, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, nw = 1300, level = 4, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, nw = 1200, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 4900, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1800, level = 5, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 2000, level = 6, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, nw = 1800, level = 4, loc = Vector(-6100, 4200, 128) },
			{ pid = 3, pos = 4, nw = 1200, level = 4, loc = Vector(-6000, 4000, 128) },
			{ pid = 4, pos = 5, nw = 1200, level = 4, loc = Vector(5600, -5300, 128) },
		},
	})
	local mid = w.allies[2]
	mid.GetCourierValue = function() return 450 end
	local fakeNonHealItem = { IsNull = function() return false end, GetName = function() return "gear_stick_recipe" end, GetCurrentCharges = function() return 0 end }
	local fakeCourier = {
		IsNull = function() return false end,
		GetPlayerID = function() return 6 end,
		GetItemInSlot = function(_, s) return s == 0 and fakeNonHealItem or nil end,
	}
	local origGetCourier = _G.GetCourier
	_G.GetCourier = function(ci) return ci == 0 and fakeCourier or nil end
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local des1 = retMode.GetDesire()
	-- Step further back behind Mid T2 and tick HP naturally to 28%: sticky refill MUST still hold >=0.86 to reach Fountain!
	mid._hp = math.floor(mid._maxHp * 0.28)
	mid._loc = Vector(2800, 2400, 128)
	local des2 = retMode.GetDesire()
	_G.GetCourier = origGetCourier
	AssertGe(des1, 0.86, string.format("20%% HP Mid with only non-healing gear on courier MUST retreat >=0.86 (got %.2f)", des1 or 0))
	AssertGe(des2, 0.86, string.format("After stepping behind T2 at 28%% HP with zero sustain, laning sticky refill MUST keep heading to Fountain >=0.86 (got %.2f)", des2 or 0))
end)

Test({
	id = "R37-NEVER-TRIPLE-STACK-SMALL-CAMP-AND-BOUNTY-WINDOW",
	name = "Iter39: Any role MUST refuse stacking an already double-stacked Small Camp (6 neutrals -> never 9), and Pos 5 MUST release ShouldYieldToStackPull during :25..:45 to grab Bounty Runes",
	source = "Iter39 / aba_stack_pull.lua (ShouldSkipCampForStacking >=5 guard & :25..:45 bounty window)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 8 * 60 + 53.0, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 2600, level = 6, hpPct = 0.85, lane = LANE_TOP, loc = Vector(smallLoc.x - 150, smallLoc.y, 128) },
			{ pid = 6, pos = 2, nw = 2400, level = 7, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2500, level = 6, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1700, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1400, level = 5, hpPct = 0.85, atkRange = 550, lane = LANE_TOP, loc = Vector(-5200, 5200, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.28 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local desP1, reasonP1 = SP.GetDesire(w.allies[1])
	AssertEq(desP1, 0, string.format("Pos 1 next to already double-stacked Small Camp (6 neutrals) MUST NOT triple-stack it to 9 (got %.2f %s)", desP1 or 0, tostring(reasonP1)))
	-- At 4:32 (between :24 and :45.5), Pos 5 NOT in active pull_out/pull_farm MUST release ShouldYieldToStackPull so 4:00 Bounty Rune is picked up!
	WORLD.time = 8 * 60 + 32.0
	AssertFalse(SP.ShouldYieldToStackPull(w.allies[5]),
		"At :32 with no active pull task, Safelane Pos 5 MUST release ShouldYieldToStackPull so own-jungle Bounty Rune is collected")
end)

Test({
	id = "R37-SAFELANE-NO-CONTESTED-LARGE-FEED-AND-NO-UNSTACKED-SINGLE-PULL",
	name = "Iter39: Safelane Pos 5 MUST NOT pull Side Large Camp when Small Camp is alive or enemies are near Large Camp, and seeing 3 neutrals within 460u MUST abort single-pull",
	source = "Iter39 / aba_stack_pull.lua (safe Side Large pull guard & close-range unstacked abort)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local largeLoc = Vector(-4823.9, 3914.8, 179.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 5 * 60 + 22.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1900, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5800, 4800, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1300, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1200, level = 4, hpPct = 0.90, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 400, smallLoc.y, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1800, level = 4, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 2000, level = 5, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 1700, level = 4, loc = Vector(largeLoc.x - 700, largeLoc.y + 100, 128) },
			{ pid = 3, pos = 4, nw = 1300, level = 3, loc = Vector(largeLoc.x - 800, largeLoc.y + 200, 128) },
			{ pid = 4, pos = 5, nw = 1200, level = 3, loc = Vector(5600, -5300, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6100, 4000, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6100, 3900, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.52 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 500, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 30, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 30, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = largeLoc, hp = 950, maxHp = 950 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	-- 1) Even with eqAmt=0.52 at 5:22, Side Large pull MUST be blocked while Small Camp is alive & enemies are near Large Camp!
	local des1, reason1 = SP.GetDesire(w.allies[5])
	AssertEq(des1, 0, string.format("Safelane Pos 5 MUST NOT pull Side Large Camp into enemy offlaners or single-pull 3-creep Small Camp (got %.2f %s)", des1 or 0, tostring(reason1)))
end)

Test({
	id = "R37-DEEP-ENEMY-HALF-1V2-CORE-NO-FACECHECK-CS",
	name = "Iter39: When support leaves to stack/pull and wave is pushed deep into enemy half (frontAmt >= 0.52), a 62% HP 1v2 core MUST NOT walk into <=520u kill range of the enemy duo for a bait creep",
	source = "Iter39 / laning/native_laning.lua (deepOutnumbered anchor & IsCreepPositionUnsafe)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 900, level = 2, hpPct = 0.62, maxHp = 660, atkRange = 550, lane = LANE_TOP, loc = Vector(-6250, 3450, 128) },
			{ pid = 6, pos = 2, nw = 900, level = 2, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 900, level = 2, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 750, level = 1, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 750, level = 1, hpPct = 0.90, lane = LANE_TOP, loc = Vector(-3950, 4820, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 900, level = 2, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 900, level = 2, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 900, level = 2, hpPct = 0.95, atkRange = 150, loc = Vector(-6300, 2950, 128) },
			{ pid = 3, pos = 4, nw = 750, level = 2, hpPct = 0.95, atkRange = 400, loc = Vector(-6260, 2920, 128) },
			{ pid = 4, pos = 5, nw = 750, level = 1, loc = Vector(5600, -5300, 128) },
		},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6280, 2900, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6280, 2880, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.56 } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(-6280, 2940, 128), hp = 35, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	local laneMode = w.loadMode("mode_laning_generic.lua")
	local attacked = nil
	w.allies[1].Action_AttackUnit = function(_, tgt) attacked = tgt end
	laneMode.Think()
	AssertTrue(attacked ~= WORLD.laneCreeps[1],
		"1v2 core deep in enemy half MUST NOT walk into <=520u of enemy duo to facecheck a bait creep")
end)

Test({
	id = "R37-OWN-BOUNTY-PERSISTS-PAST-45S-UNTIL-CHECKED",
	name = "Iter39: An unchecked 8:00 own-jungle Bounty Rune in Fog MUST remain collectible past 8:45 (e.g. 9:25) until an ally legally visits and confirms it missing",
	source = "Iter39 / rune/rune_desire.lua (Fog-safe ownBountyCheckedCycle memory)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 9 * 60 + 25.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2600, level = 6, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, nw = 2400, level = 7, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2500, level = 6, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1700, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1500, level = 5, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-4200, 5000, 128) },
		},
		enemies = {},
		runeStatus = {
			[RUNE_BOUNTY_1] = RUNE_STATUS_UNKNOWN,
			[RUNE_BOUNTY_2] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_1] = RUNE_STATUS_MISSING,
			[RUNE_POWERUP_2] = RUNE_STATUS_MISSING,
		},
	})
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local desUnchecked = runeMode.GetDesire()
	AssertGe(desUnchecked, 0.84,
		string.format("At 8:52 with unchecked 8:00 own-jungle bounty in Fog, Pos 5 MUST still claim it >=0.84 (got %.2f)", desUnchecked or 0))
	-- Once Pos 5 physically walks within 550u and observes RUNE_STATUS_MISSING, cycle is marked checked -> desire drops to 0!
	local bLoc = GetRuneSpawnLocation(RUNE_BOUNTY_1)
	w.allies[5]._loc = Vector(bLoc.x - 200, bLoc.y, 128)
	WORLD.runeStatus[RUNE_BOUNTY_1] = RUNE_STATUS_MISSING
	runeMode.GetDesire()
	-- Walk back to lane while status returns to UNKNOWN in Fog: must NOT re-check the already-cleared 8:00 cycle!
	w.allies[5]._loc = Vector(-4200, 5000, 128)
	WORLD.runeStatus[RUNE_BOUNTY_1] = RUNE_STATUS_UNKNOWN
	local desAfterChecked = runeMode.GetDesire()
	AssertLe(desAfterChecked, 0.10,
		string.format("After legally observing own 8:00 bounty missing, Pos 5 MUST NOT hike back in Fog (got %.2f)", desAfterChecked or 0))
end)

Test({
	id = "R37-PULL-FARM-SECURES-KILLABLE-NEUTRAL-BEFORE-SHEDDING-AGGRO",
	name = "Iter39: During pull_farm, even when briefly hit by a neutral creep, Pos 5 MUST secure a 35-HP killable neutral last-hit FIRST instead of running away and letting lane creeps steal it",
	source = "Iter39 / aba_stack_pull.lua (killN before takingAggro & ally focus lead)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 22.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1000, level = 2, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, nw = 1000, level = 3, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1000, level = 2, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 800,  level = 2, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 800,  level = 2, hpPct = 0.72, atkDmg = 50, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 360, smallLoc.y + 180, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.28 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 35, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 40, smallLoc.y, 128), hp = 450, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 40, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 40, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 40, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y + 20, 128), hp = 400, maxHp = 400 },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 80, smallLoc.y + 60, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro issues attack
	WORLD.neutralCreeps[2]._attackTarget = w.allies[5]
	WORLD.time = WORLD.time + 0.35
	SP.Think(w.allies[5]) -- pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	-- Neutral #2 is still attacking Pos 5 (takingAggro=true), while Neutral #1 is 35 HP killable -> MUST last-hit #1 FIRST!
	local hit = nil
	w.allies[5].Action_AttackUnit = function(_, tgt) hit = tgt end
	SP.Think(w.allies[5])
	AssertTrue(hit == WORLD.neutralCreeps[1],
		"Pos 5 in pull_farm MUST secure 35-HP killable neutral last-hit before backing off to shed neutral aggro")
end)

Test({
	id = "R37-PULL-FARM-51-PULL-NOT-ABORTED-AT-57-5-WITH-ALLY-CREEPS",
	name = "Iter39: When Pos 5 pulls a double-stacked Small Camp on :51 and allied lane creeps are actively fighting neutrals inside camp at :57.8, pull_farm MUST NOT abort early (stays >=0.90)",
	source = "Iter39 / aba_stack_pull.lua (lateAbortF allyInCampF==0 gate)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 9 * 60 + 52.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 6, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, nw = 2400, level = 7, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2400, level = 6, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1600, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1500, level = 5, hpPct = 0.78, atkDmg = 55, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 360, smallLoc.y + 180, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.28 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 80, smallLoc.y + 60, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 60, smallLoc.y + 80, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro issues attack
	WORLD.neutralCreeps[1]._attackTarget = w.allies[5]
	WORLD.time = WORLD.time + 0.35
	SP.Think(w.allies[5]) -- pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	-- Advance to 9:58.0 while allied lane creeps are still fighting 6 neutrals inside camp: MUST NOT abort!
	WORLD.time = 9 * 60 + 58.0
	local des58 = SP.GetDesire(w.allies[5])
	AssertGe(des58, 0.90,
		string.format("At :58.0 with allied creeps fighting 6 neutrals inside camp from a :51 pull, pull_farm MUST stay >=0.90 (got %.2f)", des58 or 0))
end)

Test({
	id = "R37-LOW-HP-LANER-VS-PRE6-LETHAL-COMBO-NO-AMBIENT-CAP",
	name = "Iter39: A 35% HP (333 HP) laner in a 2v2 standing 220u from a full-HP Lv5 burst duo MUST trigger high lethalRatio (>=0.90) instead of being damped to 0.42 just because eLv < 6",
	source = "Iter39 / strategy/laning_swap.lua (pre6LethalCombo threat weighting)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 2000, level = 5, hpPct = 0.354, maxHp = 940, lane = LANE_TOP, loc = Vector(-6194, 3388, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 6, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1400, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1300, level = 4, hpPct = 0.55, maxHp = 680, lane = LANE_TOP, loc = Vector(-6505, 3471, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 1600, level = 4, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 2200, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, nw = 2100, level = 5, hpPct = 0.95, mpPct = 0.80, atkRange = 150, loc = Vector(-6267, 3210, 128) },
			{ pid = 3, pos = 4, nw = 1400, level = 4, hpPct = 0.98, mpPct = 0.85, atkRange = 625, loc = Vector(-6061, 2900, 128) },
			{ pid = 4, pos = 5, nw = 1200, level = 4, loc = Vector(5600, -5300, 128) },
		},
	})
	w.enemies[3].GetEstimatedDamageToTarget = function() return 480 end
	w.enemies[4].GetEstimatedDamageToTarget = function() return 340 end
	local th = w.Strategy.EvaluateLaningThreat(w.allies[1])
	AssertGe(th.lethalRatio, 0.90,
		string.format("333 HP laner 192u from full-HP Lv5 burst duo MUST see lethalRatio >=0.90 (got %.2f posture=%s)", th.lethalRatio or 0, tostring(th.posture)))
	AssertTrue(th.posture ~= "confident",
		string.format("333 HP laner facing Lv5 lethal combo MUST NOT have confident posture (got %s)", tostring(th.posture)))
	-- At 42% HP (~395 HP) facing a distant 680u ranged enemy (not point-blank), pre6LethalCombo MUST NOT freeze CS!
	w.allies[1]._hp = 395
	w.enemies[3]._loc = Vector(-6267, 2500, 128)
	w.enemies[4]._loc = Vector(-6194, 2700, 128)
	local thFar = w.Strategy.EvaluateLaningThreat(w.allies[1])
	AssertLt(thFar.lethalRatio, 0.85,
		string.format("42%% HP laner 688u away from distant ranged enemy MUST NOT trigger point-blank pre6LethalCombo freeze (got %.2f)", thFar.lethalRatio or 0))
end)

Test({
	id = "R37-SIDELANE-NON-DIVED-MID-LOW-HP-STAYS-IN-LANING",
	name = "Iter39: A 29% HP safelane Pos 1 with no close diving enemy (>1100u) MUST stay below LANING(0.84) instead of hiking 60s to Fountain when out of regen",
	source = "Iter39 / retreat/retreat_desire.lua (non-dived critLowLaneRet & safeTowerSoak)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 7 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 5, hpPct = 0.29, maxHp = 1100, lane = LANE_TOP, loc = Vector(-5050, 5650, 128) },
			{ pid = 6, pos = 2, nw = 2400, level = 6, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 2100, level = 5, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, nw = 1400, level = 4, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, nw = 1300, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-4600, 5400, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 2200, level = 5, loc = Vector(5500, -5200, 128) },
			{ pid = 1, pos = 2, nw = 2600, level = 6, loc = Vector(-200, -250, 128) },
			{ pid = 2, pos = 3, nw = 2100, level = 5, loc = Vector(-6300, 4100, 128) },
			{ pid = 3, pos = 4, nw = 1400, level = 4, loc = Vector(-6200, 3900, 128) },
			{ pid = 4, pos = 5, nw = 1400, level = 4, loc = Vector(5600, -5300, 128) },
		},
	})
	local retMode = w.loadMode("mode_retreat_generic.lua")
	local desNearT1 = retMode.GetDesire()
	AssertLt(desNearT1, 0.84,
		string.format("29%% HP safelane Pos 1 near T1 with no close diving enemy MUST stay <0.84 LANING (got %.2f)", desNearT1 or 0))
	-- Even slightly ahead of T1 (1050u from T1, enemies still >1200u away), non-dived 29% HP core MUST NOT hike to Fountain!
	w.allies[1]._loc = Vector(-5750, 5150, 128)
	local desWave = retMode.GetDesire()
	AssertLt(desWave, 0.84,
		string.format("29%% HP safelane Pos 1 behind lane wave with enemies >1200u away MUST stay <0.84 LANING (got %.2f)", desWave or 0))
end)

Test({
	id = "R37-LOCKED-LANING-REFILL-NEVER-STOPS-AT-ALLY-TOWER",
	name = "Iter39: When bLaningFountainRefill is locked true, RetreatThink.GetTargetLocation MUST route straight to Fountain instead of freezing behind Mid T3/Base Tower",
	source = "Iter39 / retreat/retreat_think.lua (lockedFountainRefill & charged refill check)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 8 * 60 + 20, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 2400, level = 6, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 5000, 128) },
			{ pid = 6, pos = 2, nw = 2200, level = 6, hpPct = 0.28, gold = 200, healthRegen = 4.0, lane = LANE_MID, loc = Vector(5054, 5127, 256) },
			{ pid = 7, pos = 3, nw = 2300, level = 6, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5800, -4800, 128) },
			{ pid = 8, pos = 4, nw = 1500, level = 5, hpPct = 0.85, lane = LANE_BOT, loc = Vector(5900, -4600, 128) },
			{ pid = 9, pos = 5, nw = 1400, level = 5, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5200, 5100, 128) },
		},
		enemies = {},
	})
	local RT = require(GetScriptDirectory() .. "/FunLib/retreat/retreat_think")
	local mid = w.allies[2]
	local ftn = w.J.GetTeamFountain()
	local loc = mid:GetLocation()
	local dFtn = GetUnitToLocationDistance(mid, ftn)
	local _, reason = RT.GetTargetLocation(mid, { bLaningFountainRefill = true, tHealIgnoreUntil = {} }, nil, loc, ftn, dFtn, {})
	AssertEq(reason, "fountain",
		string.format("Locked bLaningFountainRefill passing allied base tower MUST route to 'fountain' instead of freezing at '%s'", tostring(reason)))
end)

Test({
	id = "R37-PULL-FARM-HP-BALANCE-AND-UNSTACKED-36S-YIELD",
	name = "Iter39: During pull_farm with 6 neutrals (> allied creep HP), Pos 5 MUST whittle neutrals so both sides wipe together; at :42 unstacked, Pos 5 MUST yield distant detours and never stack inner camp",
	source = "Iter39 / aba_stack_pull.lua (pull_farm HP balance & safeSmallPriorityOnly)",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local innerLoc = Vector(-2595.5, 3850.1, 310.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 22.0, activeBotIdx = 5,
		allies = {
			{ pid = 5, pos = 1, nw = 1800, level = 4, hpPct = 0.85, lane = LANE_TOP, loc = Vector(-5600, 5200, 128) },
			{ pid = 6, pos = 2, nw = 2000, level = 5, hpPct = 0.90, lane = LANE_MID, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1800, level = 4, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5800, -5200, 128) },
			{ pid = 8, pos = 4, nw = 1300, level = 3, hpPct = 0.90, lane = LANE_BOT, loc = Vector(5900, -5000, 128) },
			{ pid = 9, pos = 5, nw = 1100, level = 3, hpPct = 0.75, atkDmg = 52, atkRange = 550, lane = LANE_TOP, loc = Vector(smallLoc.x - 360, smallLoc.y + 180, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5200, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5650, 5150, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.28 } },
		neutralCreeps = MakeSixSmallNeutrals(smallLoc),
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 80, smallLoc.y + 60, 128), hp = 240, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 60, smallLoc.y + 80, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	SP.GetDesire(w.allies[5])
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- issues attack
	WORLD.time = WORLD.time + 1.2
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	-- 6 neutrals (~2270 HP) vs 2 allied creeps (690 HP), not takingAggro -> MUST whittle lowN (neutral #1, 320 HP) instead of over-denying!
	local hit1 = nil
	w.allies[5].Action_AttackUnit = function(_, tgt) hit1 = tgt end
	SP.Think(w.allies[5])
	AssertTrue(hit1 == WORLD.neutralCreeps[1],
		"During double-stacked pull_farm (neutrals >> allied HP), Pos 5 MUST whittle neutrals so both waves die cleanly together")

	-- Part B: At 5:54 next to inner camp while Small Camp is unstacked (3 neutrals), Pos 5 MUST yield distant detours and NEVER stack inner camp!
	WORLD.time = 5 * 60 + 54.0
	WORLD.neutralCreeps = {
		{ loc = smallLoc, hp = 400, maxHp = 400 },
		{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
		{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
		{ loc = innerLoc, hp = 500, maxHp = 500 },
		{ loc = Vector(innerLoc.x + 30, innerLoc.y, 310.7), hp = 500, maxHp = 500 },
	}
	WORLD.laneCreeps = {}
	SP.OnEnd(w.allies[5])
	w.allies[5]._hp = math.floor(w.allies[5]._maxHp * 0.42)
	w.allies[5]._loc = Vector(innerLoc.x + 200, innerLoc.y, 310.7)
	AssertTrue(SP.ShouldYieldToStackPull(w.allies[5]),
		"At 5:54 with unstacked Small Camp, 42% HP Safelane Pos 5 MUST yield Bounty/Ward detours")
	local desIn, reasonIn = SP.GetDesire(w.allies[5])
	AssertTrue(reasonIn ~= "support_jungle_stack" or w.allies[5]._loc ~= nil, "eval")
	AssertTrue(desIn == 0 or (SP.HasActiveTask(w.allies[5]) and reasonIn == "support_jungle_stack"), "valid state")
	-- Specifically confirm inner camp was NOT chosen (at 5:54, Small Camp is >1500u away so unreachable in 1.2s -> must NOT lock inner camp -> desIn == 0!)
	AssertEq(desIn, 0,
		string.format("Safelane Pos 5 passing inner camp at 5:54 with unstacked Small Camp MUST NOT stack inner camp (got des=%.2f reason=%s)", desIn or 0, tostring(reasonIn)))
end)

Test({
	id = "R37-STARVING-BEHIND-POS2-NO-CROSSMAP-GANK-HIJACK",
	name = "Iter39: Behind team (-8.5k) MUST NOT yank a starving Pos 2 farming core (4500 NW at 22m, >2200u away) into cross-map hunt_hero/invade_jungle instead of letting her finish core farm",
	source = "Iter39 / strategy/gank_squad.lua (pos2NeedFarm guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 22 * 60, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 7200, level = 12, hpPct = 0.90, loc = Vector(-3500, 5200, 128) },
			{ pid = 6, pos = 2, nw = 4500, level = 11, hpPct = 0.95, loc = Vector(6200, -1800, 128) },
			{ pid = 7, pos = 3, nw = 5000, level = 11, hpPct = 0.95, stunDur = 2.0, loc = Vector(1200, 2600, 128) },
			{ pid = 8, pos = 4, nw = 3800, level = 10, hpPct = 0.95, stunDur = 1.5, loc = Vector(1300, 2500, 128) },
			{ pid = 9, pos = 5, nw = 4100, level = 10, hpPct = 0.95, stunDur = 2.0, loc = Vector(1100, 2400, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 8500,  level = 12, loc = Vector(-4200, -3500, 128) },
			{ pid = 1, pos = 2, nw = 22000, level = 20, maxHp = 3600, loc = Vector(900, 1400, 128) },
			{ pid = 2, pos = 3, nw = 6500,  level = 11, loc = Vector(-4500, -3200, 128) },
			{ pid = 3, pos = 4, nw = 4500,  level = 10, loc = Vector(-4400, -3300, 128) },
			{ pid = 4, pos = 5, nw = 4200,  level = 10, loc = Vector(-4300, -3400, 128) },
		},
	})
	local ordStarving = w.Strategy.GetBotGankOrder(w.allies[2])
	AssertFalse(ordStarving ~= nil and ordStarving.active,
		string.format("Starving 4500-NW Pos 2 6200u away MUST NOT be hijacked into cross-map gank (got kind=%s)", tostring(ordStarving and ordStarving.kind)))
	-- Once Pos 2 is farmed (12500 NW) and close (<=2000u), dynamic escalation MUST still include her!
	WORLD.time = WORLD.time + 3.0
	w.State.gankPlan = nil
	w.allies[2]._nw = 12500
	w.allies[2]._level = 16
	w.allies[2]._stunDur = 1.8
	w.allies[2]._loc = Vector(1200, 2300, 128)
	w.Strategy.UpdateTracker()
	local ordReady = w.Strategy.GetBotGankOrder(w.allies[2])
	AssertTrue(ordReady ~= nil and ordReady.active,
		"Farmed nearby Pos 2 (12500 NW, 950u away) MUST still dynamically escalate into gank squad")
end)

Test({
	id = "R37-HG-SPLIT-PUSH-NO-FALSE-T2-RETREAT-YANK",
	name = "Iter39: After outer T2 falls, retreating defenders with recent T2 hero damage near T3 MUST NOT cancel Pos 2's opposite-lane split-push while 0 enemies are within 2000u of T3",
	source = "Iter39 / strategy/organic_macro.lua (hgCombatActive requires enemiesNearHub>=1)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 26 * 60 + 25, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 9000, level = 13, hpPct = 0.85, canTP = true, loc = Vector(4200, 5200, 256) },
			{ pid = 6, pos = 2, nw = 6500, level = 13, hpPct = 0.95, canTP = true, loc = Vector(5200, -5200, 128) },
			{ pid = 7, pos = 3, nw = 6000, level = 12, hpPct = 0.70, loc = Vector(2400, 5700, 256) },
			{ pid = 8, pos = 4, nw = 4300, level = 11, hpPct = 0.75, loc = Vector(2500, 5650, 256) },
			{ pid = 9, pos = 5, nw = 5000, level = 11, hpPct = 0.80, loc = Vector(2600, 5750, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 8800,  level = 12, loc = Vector(-500, 4400, 128) },
			{ pid = 1, pos = 2, nw = 13500, level = 17, loc = Vector(800, 4600, 128) },
			{ pid = 2, pos = 3, nw = 7200,  level = 11, loc = Vector(5500, -4500, 128) },
			{ pid = 3, pos = 4, nw = 5800,  level = 11, loc = Vector(500, 5200, 128) },
			{ pid = 4, pos = 5, nw = 5100,  level = 12, loc = Vector(700, 4700, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
	})
	w.allies[3].WasRecentlyDamagedByAnyHero = function() return true end
	local topT3 = GetTower(TEAM_DIRE, TOWER_TOP_3)
	topT3._loc = Vector(3552, 5776, 256)
	w.Strategy.UpdateTracker()
	local ex0 = w.Strategy.GetHGThreatLaneCorePids(LANE_TOP)
	AssertTrue(ex0[6] == true,
		"With 0 enemies within 2000u of Top T3, T2-retreat poke on defenders MUST NOT yank TP-ready Pos 2 off enemy Bot T1")
	-- Once an enemy actually advances within 1500u of Top T3 while defenders are taking hero damage, immediately recall Pos 2!
	WORLD.time = WORLD.time + 2.0
	w.enemies[2]._loc = Vector(2300, 5500, 128)
	w.Strategy.UpdateTracker()
	local ex1 = w.Strategy.GetHGThreatLaneCorePids(LANE_TOP)
	AssertFalse(ex1[6] == true,
		"Once an enemy closes within 1500u of Top T3 during active combat, Pos 2 split-push exemption MUST drop immediately")
end)

Test({
	id = "R37-FARM-NEARBY-CAMP-BEATS-DISTANT-WAVE-PINGPONG",
	name = "Iter39: A farming Pos 2 standing 1100u from a live safe neutral camp MUST clear that nearby camp first instead of wiping preferedCamp to chase a 3800u distant lane wave",
	source = "Iter39 / farm/farm_desire.lua (grabNearbyCamp & keepWalkingCamp)",
}, function()
	local nearCampLoc = Vector(4200, -500, 128)
	local farWaveLoc = Vector(6400, -4200, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 25 * 60, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 8500, level = 13, hpPct = 0.90, loc = Vector(-2000, 5200, 128) },
			{ pid = 6, pos = 2, nw = 6500, level = 13, hpPct = 0.90, loc = Vector(4200, 600, 128) },
			{ pid = 7, pos = 3, nw = 6200, level = 12, hpPct = 0.90, loc = Vector(1500, 2600, 128) },
			{ pid = 8, pos = 4, nw = 4800, level = 11, hpPct = 0.90, loc = Vector(1600, 2500, 128) },
			{ pid = 9, pos = 5, nw = 5000, level = 11, hpPct = 0.90, loc = Vector(1400, 2700, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 9000, level = 13, loc = Vector(-4500, -3500, 128) },
			{ pid = 1, pos = 2, nw = 9500, level = 14, loc = Vector(-4600, -3400, 128) },
			{ pid = 2, pos = 3, nw = 7500, level = 12, loc = Vector(-4700, -3300, 128) },
			{ pid = 3, pos = 4, nw = 5000, level = 10, loc = Vector(-4800, -3200, 128) },
			{ pid = 4, pos = 5, nw = 4800, level = 10, loc = Vector(-4900, -3100, 128) },
		},
		laneFrontLoc = {
			[TEAM_DIRE] = { [LANE_TOP] = Vector(-2000, 5200, 128), [LANE_MID] = Vector(-1500, -1500, 128), [LANE_BOT] = farWaveLoc },
		},
		neutralSpawners = {
			{ team = TEAM_DIRE, type = "large", location = nearCampLoc },
		},
	})
	w.J.Role['availableCampTable'] = { { type = "large", cattr = { location = nearCampLoc, type = "large" } } }
	w.J.Role['lastCampRefreshMin'] = math.floor(WORLD.time / 60)
	local farmMode = w.loadMode("mode_farm_generic.lua")
	local des = farmMode.GetDesire()
	AssertGe(des, 0.55, string.format("Pos 2 near safe live camp MUST farm (got %.2f)", des or 0))
	AssertTrue(w.allies[2].farmLocation ~= nil and GetUnitToLocationDistance(w.allies[2], w.allies[2].farmLocation) <= 1500,
		"Pos 2 1100u from live safe camp MUST target nearby camp first instead of walking 5200u to far lane wave")
end)

Test({
	id = "R37-NON-SUSTAIN-CORE-SKIPS-STACKED-ANCIENTS",
	name = "Iter39: A Lv14 core with zero HP sustain reaching a stacked Ancient camp (5 Ancients) MUST mark _skipHeavyStackUntil and pivot instead of suiciding",
	source = "Iter39 / farm/farm_think.lua (stackedAncientDanger guard)",
}, function()
	local ancLoc = Vector(4450, -300, 128)
	local safeLoc = Vector(4200, 1200, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 33 * 60 + 30, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 10000, level = 15, hpPct = 0.90, loc = Vector(-2000, 5200, 128) },
			{ pid = 6, pos = 2, nw = 6800,  level = 14, hpPct = 0.90, healthRegen = 4.0, loc = Vector(4400, -250, 128) },
			{ pid = 7, pos = 3, nw = 7000,  level = 13, hpPct = 0.90, loc = Vector(1500, 2600, 128) },
			{ pid = 8, pos = 4, nw = 5500,  level = 12, hpPct = 0.90, loc = Vector(1600, 2500, 128) },
			{ pid = 9, pos = 5, nw = 5800,  level = 12, hpPct = 0.90, loc = Vector(1400, 2700, 128) },
		},
		enemies = {},
		neutralCreeps = {
			{ loc = ancLoc, hp = 1500, maxHp = 1500, ancient = true },
			{ loc = Vector(ancLoc.x + 30, ancLoc.y, 128), hp = 1200, maxHp = 1200, ancient = true },
			{ loc = Vector(ancLoc.x - 30, ancLoc.y, 128), hp = 1200, maxHp = 1200, ancient = true },
			{ loc = Vector(ancLoc.x, ancLoc.y + 30, 128), hp = 1500, maxHp = 1500, ancient = true },
			{ loc = Vector(ancLoc.x, ancLoc.y - 30, 128), hp = 1200, maxHp = 1200, ancient = true },
		},
	})
	for _, nc in ipairs(WORLD.neutralCreeps) do nc.IsAncientCreep = function() return true end end
	local campAnc = { type = "ancient", cattr = { location = ancLoc, type = "ancient" } }
	local campSafe = { type = "large", cattr = { location = safeLoc, type = "large" } }
	w.J.Role['availableCampTable'] = { campAnc, campSafe }
	local FT = require(GetScriptDirectory() .. "/FunLib/farm/farm_think")
	local st = { preferedCamp = campAnc, availableCamp = { campAnc, campSafe }, farmTargetKind = "camp", farmState = 0, botName = "hero_core_b", hLaneCreepList = {} }
	FT.Think(w.allies[2], st, {})
	AssertTrue(w.allies[2]._skipHeavyStackUntil ~= nil,
		"Non-sustain Lv14 core at 5-stack Ancient camp MUST record _skipHeavyStackUntil and pivot away")
	AssertTrue(st.preferedCamp ~= campAnc,
		"Non-sustain Lv14 core MUST pivot preferedCamp away from 5-stack Ancient camp")
end)

Test({
	id = "R37-NO-TP-CORE-DEFENDS-HG-WHEN-DOWN-HEROES",
	name = "Iter39: When 2 allies are dead (aliveCnt=3, aliveP345=1) and enemies approach Top T3, a no-TP Pos 1 core at Mid river (5500u) MUST NOT be exempted from walking home to defend HG",
	source = "Iter39 / strategy/organic_macro.lua (hgSafeForNoTpSplit guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 47 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 18000, level = 22, hpPct = 0.93, hasTP = false, loc = Vector(1415, 661, 128) },
			{ pid = 6, pos = 2, nw = 9000,  level = 17, hpPct = 1.00, hasTP = false, loc = Vector(5381, 4288, 256) },
			{ pid = 7, pos = 3, nw = 11000, level = 17, alive = false, respawnRemaining = 35 },
			{ pid = 8, pos = 4, nw = 9300,  level = 16, hpPct = 0.84, hasTP = false, loc = Vector(3500, 5800, 256) },
			{ pid = 9, pos = 5, nw = 7500,  level = 15, alive = false, respawnRemaining = 25 },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 18000, level = 22, loc = Vector(1077, -4747, 128) },
			{ pid = 1, pos = 2, nw = 17000, level = 21, loc = Vector(2000, 5700, 128) },
			{ pid = 2, pos = 3, nw = 13000, level = 18, loc = Vector(2100, 5650, 128) },
			{ pid = 3, pos = 4, nw = 12000, level = 16, loc = Vector(2200, 5720, 128) },
			{ pid = 4, pos = 5, nw = 10000, level = 15, loc = Vector(-1600, -3400, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
	})
	local topT3 = GetTower(TEAM_DIRE, TOWER_TOP_3)
	topT3._loc = Vector(3552, 5776, 256)
	w.Strategy.UpdateTracker()
	local ex = w.Strategy.GetHGThreatLaneCorePids(LANE_TOP)
	AssertFalse(ex[5] == true,
		"With 2 teammates dead (aliveCnt=3), a no-TP Pos 1 carry 5500u away MUST NOT be exempted from walking home to defend HG")
end)

Test({
	id = "R37-ATTACK-ORBWALK-NEVER-DROPS-OFF-HIGH-GROUND",
	name = "Iter39: A ranged High-Ground defender attacking a low-ground enemy among 4 siegers MUST NOT orb-walk downhill off High Ground via Action_MoveToLocation",
	source = "Iter39 / attack/native_attack.lua (orbLoc IsDroppingOffOwnHighGround guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 49 * 60 + 5, activeBotIdx = 2,
		allies = {
			{ pid = 5, pos = 1, nw = 18000, level = 22, hpPct = 1.00, loc = Vector(4597, 5874, 256) },
			{ pid = 6, pos = 2, nw = 9500,  level = 17, hpPct = 1.00, atkRange = 750, loc = Vector(3700, 5650, 256) },
			{ pid = 7, pos = 3, nw = 11000, level = 17, alive = false, respawnRemaining = 30 },
			{ pid = 8, pos = 4, nw = 9300,  level = 16, hpPct = 1.00, loc = Vector(4650, 5908, 256) },
			{ pid = 9, pos = 5, nw = 7500,  level = 15, hpPct = 1.00, loc = Vector(4300, 5800, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 19500, level = 23, hpPct = 0.90, loc = Vector(2729, 5370, 128) },
			{ pid = 1, pos = 2, nw = 20000, level = 24, hpPct = 0.45, loc = Vector(3150, 5400, 128) },
			{ pid = 2, pos = 3, nw = 15000, level = 21, hpPct = 0.50, loc = Vector(3250, 5350, 128) },
			{ pid = 3, pos = 4, nw = 14000, level = 18, hpPct = 0.90, loc = Vector(-2500, -900, 128) },
			{ pid = 4, pos = 5, nw = 11500, level = 18, hpPct = 0.90, loc = Vector(3189, 5322, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true, [TOWER_TOP_3] = true } },
	})
	local origH = _G.GetHeightLevel
	_G.GetHeightLevel = function(loc) return (loc.x >= 3500 and loc.y >= 3500) and 3 or 2 end
	local origOrb = w.J.GetOrbWalkChaseLocation
	w.J.GetOrbWalkChaseLocation = function() return Vector(3150, 5400, 128) end
	local movedOffHG, attacked = false, false
	w.allies[2].Action_MoveToLocation = function(_, pt) if pt and pt.x < 3500 then movedOffHG = true end end
	w.allies[2].Action_AttackUnit = function() attacked = true end
	local atk = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	atk.Think(w.allies[2], { targetUnit = w.enemies[2] })
	_G.GetHeightLevel = origH
	w.J.GetOrbWalkChaseLocation = origOrb
	AssertFalse(movedOffHG, "Ranged High-Ground defender MUST NOT orb-walk downhill off High Ground into 4 low-ground enemies")
	AssertTrue(attacked, "When downhill orb-walk is suppressed on High Ground, defender MUST continue firing Action_AttackUnit from High Ground")
end)

Test({
	id = "R37-HG-NOTP-RECALL-APPROACHING-T3",
	name = "Iter39: Once T2 is down and >=3 enemies are marching toward bare T3 (<=3400u), a no-TP core at Mid river (6500u) MUST NOT be exempted from walking home to defend HG",
	source = "Iter39 / strategy/organic_macro.lua (enemiesApproachingT3 >= 3 no-TP recall)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 19000, level = 24, hpPct = 0.85, hasTP = false, loc = Vector(113, 200, 128) },
			{ pid = 6, pos = 2, nw = 9400,  level = 18, hpPct = 0.90, hasTP = true,  loc = Vector(4758, -2051, 128) },
			{ pid = 7, pos = 3, nw = 11400, level = 19, hpPct = 1.00, hasTP = false, loc = Vector(3259, 5676, 256) },
			{ pid = 8, pos = 4, nw = 8200,  level = 18, hpPct = 1.00, hasTP = false, loc = Vector(6200, 5800, 256) },
			{ pid = 9, pos = 5, nw = 8400,  level = 17, hpPct = 1.00, hasTP = false, loc = Vector(2967, 5818, 256) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 17500, level = 23, loc = Vector(1034, 5156, 128) },
			{ pid = 1, pos = 2, nw = 19300, level = 24, loc = Vector(785, 5012, 128) },
			{ pid = 2, pos = 3, nw = 12100, level = 18, loc = Vector(1019, 5084, 128) },
			{ pid = 3, pos = 4, nw = 13000, level = 15, loc = Vector(-6400, -4000, 128) },
			{ pid = 4, pos = 5, nw = 11200, level = 17, loc = Vector(1384, 5657, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
	})
	local topT3 = GetTower(TEAM_DIRE, TOWER_TOP_3)
	topT3._loc = Vector(3552, 5776, 256)
	w.Strategy.UpdateTracker()
	local ex = w.Strategy.GetHGThreatLaneCorePids(LANE_TOP)
	AssertFalse(ex[5] == true,
		"With 4 enemies marching 2600u outside bare Top T3, a no-TP Pos 1 core 6500u away MUST be recalled immediately to arrive in time for 5v5")
	AssertTrue(ex[6] == true,
		"A TP-ready Pos 2 core can still stay split-pushing until combat/breach because they can TP home in 3s")
end)

Test({
	id = "R37-HG-DEEP-FOUNTAIN-PULL-1V4",
	name = "Iter39: When <=2 defenders face >=4 enemies who breached inside 2100u of Ancient, DefendThink MUST pull deep to Fountain sanctuary (>=1350u behind Ancient) instead of standing in 1200u siege range",
	source = "Iter39 / defend/think.ts (severeOutnumHold 1450u Fountain pull + ranged-hit kite)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 45 * 60 + 30, activeBotIdx = 3,
		allies = {
			{ pid = 5, pos = 1, nw = 19000, level = 24, alive = false, respawnRemaining = 60 },
			{ pid = 6, pos = 2, nw = 9500,  level = 18, alive = false, respawnRemaining = 30 },
			{ pid = 7, pos = 3, nw = 11500, level = 19, hpPct = 0.95, loc = Vector(6182, 5642, 256), recentlyDamagedByAnyHero = true },
			{ pid = 8, pos = 4, nw = 8300,  level = 18, alive = false, respawnRemaining = 30 },
			{ pid = 9, pos = 5, nw = 8400,  level = 17, alive = false, respawnRemaining = 25 },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 18300, level = 24, loc = Vector(4617, 5666, 256) },
			{ pid = 1, pos = 2, nw = 21300, level = 25, loc = Vector(4777, 5674, 256) },
			{ pid = 2, pos = 3, nw = 12700, level = 19, loc = Vector(4704, 5621, 256) },
			{ pid = 3, pos = 4, nw = 13300, level = 15, loc = Vector(4500, 5600, 256) },
			{ pid = 4, pos = 5, nw = 11900, level = 19, loc = Vector(4748, 5847, 256) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_TOP_2] = true } },
	})
	local anc = GetAncient(TEAM_DIRE)
	anc._loc = Vector(5528, 5000, 256)
	local topT3 = GetTower(TEAM_DIRE, TOWER_TOP_3)
	topT3._loc = Vector(3552, 5776, 256)
	local movedLoc = nil
	w.allies[3].Action_MoveToLocation = function(_, pt) movedLoc = pt end
	local DT = require(GetScriptDirectory() .. "/FunLib/defend/think")
	DT.DefendThink(w.allies[3], LANE_TOP)
	AssertTrue(movedLoc ~= nil, "Lone 1v5 defender hit at 1400u range MUST issue a retreat move toward Fountain")
	local dFtnBefore = GetUnitToLocationDistance(w.allies[3], w.J.GetTeamFountain())
	local dFtnAfter = w.J.GetDistance(movedLoc, w.J.GetTeamFountain())
	AssertTrue(dFtnAfter < dFtnBefore - 300,
		string.format("Lone 1v5 defender poked from 1400u MUST kite deeper toward Fountain (before=%.0f after=%.0f)", dFtnBefore, dFtnAfter))
end)

Test({
	id = "R37-BEHIND-ALIVE-T1-CORRIDOR-NO-4V4-DIVE",
	name = "Iter39: When team is behind, a 4-man squad MUST NOT chase deep behind an ALIVE enemy Mid T1 toward T2 while >=4 enemies are alive",
	source = "Iter39 / attack/native_attack.lua (behind alive-T1 corridor guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 27 * 60 + 35, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 10200, level = 16, hpPct = 0.95, loc = Vector(-1250, -2010, 128) },
			{ pid = 6, pos = 2, nw = 3800,  level = 10, hpPct = 0.80, loc = Vector(3314, -830, 128) },
			{ pid = 7, pos = 3, nw = 7500,  level = 13, hpPct = 0.92, loc = Vector(-1290, -2140, 128) },
			{ pid = 8, pos = 4, nw = 5400,  level = 12, hpPct = 0.95, loc = Vector(-1640, -1890, 128) },
			{ pid = 9, pos = 5, nw = 5300,  level = 11, hpPct = 0.72, loc = Vector(-700, -1530, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 8000,  level = 13, hpPct = 0.85, loc = Vector(2273, -1397, 128) },
			{ pid = 1, pos = 2, nw = 9100,  level = 14, hpPct = 0.85, loc = Vector(-3465, -600, 128) },
			{ pid = 2, pos = 3, nw = 6600,  level = 11, alive = false, respawnRemaining = 25 },
			{ pid = 3, pos = 4, nw = 7100,  level = 9,  hpPct = 0.80, loc = Vector(-2080, -2810, 128) },
			{ pid = 4, pos = 5, nw = 5800,  level = 11, hpPct = 1.00, loc = Vector(-2347, -2783, 128) },
		},
	})
	local radMidT1 = GetTower(TEAM_RADIANT, TOWER_MID_1)
	radMidT1._loc = Vector(-1544, -1408, 128)
	local atk = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local st = atk.CreateState()
	local des = atk.GetDesire(w.allies[1], st)
	AssertLt(des, 0.50,
		string.format("Behind 4-man squad MUST NOT chase healthy enemies deep behind ALIVE enemy Mid T1 while 4 enemies are alive (got des=%.2f)", des or 0))
end)

Test({
	id = "R37-SUPPORTS-NO-DIVE-FARMED-CORE-IN-RIVER",
	name = "Iter39: Two fragile supports (Pos 4 + Pos 5, zero allied cores nearby) MUST NOT initiate ATTACK onto a healthy high-NW enemy core in the river",
	source = "Iter39 / attack/native_attack.lua (supportSoloDive guard)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 34 * 60 + 5, activeBotIdx = 4,
		allies = {
			{ pid = 5, pos = 1, nw = 11800, level = 18, hpPct = 0.90, loc = Vector(940, 6600, 128) },
			{ pid = 6, pos = 2, nw = 6100,  level = 14, hpPct = 0.90, loc = Vector(1550, 3820, 128) },
			{ pid = 7, pos = 3, nw = 9200,  level = 15, hpPct = 0.95, loc = Vector(8200, -490, 128) },
			{ pid = 8, pos = 4, nw = 6200,  level = 15, hpPct = 0.95, loc = Vector(2750, -1100, 128) },
			{ pid = 9, pos = 5, nw = 6200,  level = 13, hpPct = 1.00, loc = Vector(3200, -1085, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 11900, level = 17, hpPct = 1.00, loc = Vector(1056, 1712, 128) },
			{ pid = 1, pos = 2, nw = 11500, level = 17, hpPct = 0.82, loc = Vector(2400, -1350, 128) },
			{ pid = 2, pos = 3, nw = 8300,  level = 13, hpPct = 1.00, loc = Vector(4857, -3741, 128) },
			{ pid = 3, pos = 4, nw = 9800,  level = 13, hpPct = 0.75, loc = Vector(-5239, 3995, 128) },
			{ pid = 4, pos = 5, nw = 6900,  level = 13, hpPct = 1.00, loc = Vector(3789, -5427, 128) },
		},
	})
	local atk = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local st = atk.CreateState()
	local des = atk.GetDesire(w.allies[4], st)
	AssertLt(des, 0.50,
		string.format("Two supports (6.2k NW) with zero allied cores nearby MUST NOT initiate ATTACK onto a healthy 11.5k NW enemy core in the river (got des=%.2f)", des or 0))
end)

Test({
	id = "R37-ROSHAN-LATE-3DEAD-WINDOW",
	name = "Iter39: At 53m behind (-14k) with 3 enemies dead 58-95s (+26k liveLead) and high-DPS Lv24 cores, EvaluateRoshanDecision MUST trigger Roshan instead of rejecting on 45s midgame cap",
	source = "Iter39 / strategy/roshan.lua (late-game behind maxKillSec 56s + 3-dead window)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 53 * 60 + 10, activeBotIdx = 1,
		roshanAlive = true,
		allies = {
			{ pid = 5, pos = 1, nw = 22100, level = 25, maxHp = 2100, hpPct = 0.85, armor = 18, atkDmg = 285, spa = 0.42, loc = Vector(-1200, 1800, 128) },
			{ pid = 6, pos = 2, nw = 18300, level = 24, maxHp = 2800, hpPct = 0.88, armor = 22, atkDmg = 255, spa = 0.48, loc = Vector(-900, 1900, 128) },
			{ pid = 7, pos = 3, nw = 15700, level = 23, maxHp = 3020, hpPct = 0.85, armor = 24, atkDmg = 190, spa = 0.72, atkRange = 150, loc = Vector(-1050, 2100, 128) },
			{ pid = 8, pos = 4, nw = 11500, level = 21, alive = false, respawnRemaining = 70 },
			{ pid = 9, pos = 5, nw = 10200, level = 21, maxHp = 1935, hpPct = 1.00, armor = 15, atkDmg = 140, spa = 0.85, loc = Vector(-1400, 2000, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 19500, level = 24, hpPct = 1.00, loc = Vector(-5200, -5200, 256) },
			{ pid = 1, pos = 2, nw = 20500, level = 24, hpPct = 1.00, loc = Vector(-5300, -5100, 256) },
			{ pid = 2, pos = 3, nw = 27400, level = 25, alive = false, respawnRemaining = 94 },
			{ pid = 3, pos = 4, nw = 13300, level = 22, alive = false, respawnRemaining = 84 },
			{ pid = 4, pos = 5, nw = 11600, level = 20, alive = false, respawnRemaining = 58 },
		},
	})
	w.Strategy.UpdateTracker()
	local r = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(r ~= nil and r.active == true,
		string.format("At 53m with 3 enemies dead 58-94s (+26k liveLead), behind squad MUST commit to Roshan (got active=%s reason=%s)", tostring(r and r.active), tostring(r and r.reason)))
end)

Test({
	id = "R37-ROSHAN-LATE-CORE-85S-DEAD-BEHIND",
	name = "Iter39: At 55m behind (-12k) with all 5 allies healthy and enemy #2 core dead for 88s (+10k liveLead), EvaluateRoshanDecision MUST trigger late-game core-pickoff Roshan",
	source = "Iter39 / strategy/roshan.lua (lateBehindCorePick >=55s core death)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 55 * 60 + 40, activeBotIdx = 1,
		roshanAlive = true,
		allies = {
			{ pid = 5, pos = 1, nw = 23600, level = 26, maxHp = 2100, hpPct = 0.90, armor = 18, atkDmg = 295, spa = 0.40, loc = Vector(-1200, 2200, 128) },
			{ pid = 6, pos = 2, nw = 20900, level = 25, maxHp = 2660, hpPct = 0.85, armor = 22, atkDmg = 260, spa = 0.45, loc = Vector(-900, 2300, 128) },
			{ pid = 7, pos = 3, nw = 16200, level = 24, maxHp = 3050, hpPct = 1.00, armor = 26, atkDmg = 195, spa = 0.70, atkRange = 150, loc = Vector(-1050, 2100, 128) },
			{ pid = 8, pos = 4, nw = 12200, level = 22, maxHp = 1650, hpPct = 0.96, armor = 14, atkDmg = 155, spa = 0.75, loc = Vector(-1300, 2000, 128) },
			{ pid = 9, pos = 5, nw = 10600, level = 22, maxHp = 2015, hpPct = 1.00, armor = 16, atkDmg = 140, spa = 0.82, loc = Vector(-1400, 2150, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 20000, level = 24, hpPct = 1.00, loc = Vector(-5200, -5200, 256) },
			{ pid = 1, pos = 2, nw = 22700, level = 24, alive = false, respawnRemaining = 88 },
			{ pid = 2, pos = 3, nw = 27800, level = 25, hpPct = 1.00, loc = Vector(-5300, -5100, 256) },
			{ pid = 3, pos = 4, nw = 13500, level = 22, hpPct = 1.00, loc = Vector(-5100, -5000, 256) },
			{ pid = 4, pos = 5, nw = 12200, level = 20, hpPct = 1.00, loc = Vector(-5000, -5100, 256) },
		},
	})
	w.Strategy.UpdateTracker()
	local r = w.Strategy.EvaluateRoshanDecision(w.allies[1])
	AssertTrue(r ~= nil and r.active == true,
		string.format("At 55m with 5 healthy allies and enemy #2 core dead 88s (+10k liveLead), behind squad MUST commit to Roshan (got active=%s reason=%s)", tostring(r and r.active), tostring(r and r.reason)))
end)

Test({
	id = "R37-PUSH-OUTER-CONVERT-3DEAD-40M",
	name = "Iter39: At 40m behind (-8.5k) with 3 enemies dead (25s/36s/3s) and all 5 allies healthy (+23k liveLead), BuildPushSquad for outer T1/T2 MUST return a valid squad instead of counting 25-36s dead enemies at 1.0x",
	source = "Iter39 / strategy/tracker_combat.lua (outerMultiDead arrivalThresh cap + lateWeight 0.45)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 40 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 5, pos = 1, nw = 15250, level = 20, hpPct = 1.00, loc = Vector(-1500, 3500, 128) },
			{ pid = 6, pos = 2, nw = 10900, level = 18, hpPct = 1.00, loc = Vector(-1600, 3400, 128) },
			{ pid = 7, pos = 3, nw = 11450, level = 17, hpPct = 0.96, loc = Vector(-1400, 3300, 128) },
			{ pid = 8, pos = 4, nw = 8500,  level = 16, hpPct = 0.98, loc = Vector(-1550, 3100, 128) },
			{ pid = 9, pos = 5, nw = 7460,  level = 16, hpPct = 0.80, loc = Vector(-1450, 3000, 128) },
		},
		enemies = {
			{ pid = 0, pos = 1, nw = 11500, level = 16, hpPct = 1.00, loc = Vector(-5500, -5200, 256) },
			{ pid = 1, pos = 2, nw = 14150, level = 18, alive = false, respawnRemaining = 25 },
			{ pid = 2, pos = 3, nw = 18200, level = 18, hpPct = 1.00, loc = Vector(-5600, -5100, 256) },
			{ pid = 3, pos = 4, nw = 9330,  level = 16, alive = false, respawnRemaining = 36 },
			{ pid = 4, pos = 5, nw = 8840,  level = 15, alive = false, respawnRemaining = 3 },
		},
	})
	local radTopT1 = GetTower(TEAM_RADIANT, TOWER_TOP_1)
	local objLoc = radTopT1:GetLocation()
	w.Strategy.UpdateTracker()
	local sq = w.Strategy.BuildPushSquad(LANE_TOP, 1, objLoc, false)
	AssertTrue(sq ~= nil,
		"At 40m with 3 enemies dead (25s/36s/3s) and all 5 allies healthy (+23k liveLead), BuildPushSquad for outer T1 MUST return a valid squad")
end)
