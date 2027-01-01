-- Suite 49: Iter-35 regressions
-- Covers:
--  1. Safelane Pos 5 double-stacking our unstacked Small Camp at :38..:58 MUST NEVER be hijacked
--     by the Side Large Camp (:57 pull window), preventing both 0% Small Camp stacks and accidental
--     Large Camp stacking for the enemy offlane.
--  2. Safelane double-stacked Small Camp (5+ creeps) ALWAYS pulls even when lane equilibrium is
--     pushed back near our own T1 tower (erasing a full wave every 2 minutes), while Offlane Pos 4
--     remains strictly wave-equilibrium gated (does not blindly pull when wave is already at our T1).
--  3. Safelane unstacked Small Camp (<=4 creeps) refuses single-pulling at moderate equilibrium (0.45)
--     so it never creates a double-wave that shoves straight into the enemy offlane tower.
--  4. A healthy (92% HP) solo core temporarily 1v2 while Pos 5 steps away to pull/stack MUST still
--     take safe melee CS instead of getting shoved 1200u behind the wave by ambient outnumbered danger.
--  5. A pressured (40% HP) core sheltering under our alive T1 tower MUST securely last-hit enemy creeps
--     dying under own tower when enemies hover outside tower range.
--  6. Pos 5 support salvages a doomed dying enemy creep when the bot core is too far to reach it,
--     yet strictly refuses to touch it whenever the bot core is in range to last-hit.

Test({
	id = "R35-SAFELANE-STACK-NEVER-HIJACKED-BY-LARGE-CAMP-57",
	name = "R35: At :50 with both unstacked Small Camp and Side Large Camp alive, Safelane Pos 5 MUST stack Small Camp (never hijacked by Large Camp :57 pull)",
	source = "R35 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local largeLoc = Vector(-4823.9, 3914.8, 179.7)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 50.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(-6100, 3900, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(6200, -4000, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(6250, -4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.92, loc = Vector(-4650, 4450, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6150, 3850, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 3800, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.55, [LANE_BOT] = 0.50, [LANE_MID] = 0.50 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 30, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 30, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = largeLoc, hp = 950, maxHp = 950 },
			{ loc = Vector(largeLoc.x + 40, largeLoc.y, 128), hp = 700, maxHp = 700 },
			{ loc = Vector(largeLoc.x - 40, largeLoc.y, 128), hp = 700, maxHp = 700 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des, 0.88, string.format("Safelane Pos 5 at :50 must prioritize Small Camp double-stack (>=0.88, got %.2f)", des or 0))
	AssertEq(reason, "support_jungle_stack",
		string.format("Side Large Camp :57 must NOT hijack Small Camp stack at :50 (got reason=%s)", tostring(reason)))
end)

Test({
	id = "R35-SAFELANE-STACKED-SMALL-PULLS-UNDER-TOWER-OFFLANE-GATED",
	name = "R35: Double-stacked Safelane Small Camp (6 creeps) ALWAYS pulls even when lane is pushed back near own T1 (0.25), while Offlane Pos 4 refuses pulling at 0.25",
	source = "R35 / aba_stack_pull.lua",
}, function()
	-- Radiant: Safelane Bot small camp = good_1 (3978.5, -5026.5), Offlane Top large camp = evil_1 (-4823.9, 3914.8)
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local offLargeLoc = Vector(-4823.9, 3914.8, 179.7)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 16.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(4900, -6100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(-500, -500, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(-6200, 1900, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-5400, 3500, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(4350, -5200, 128) },
		},
		enemies = {},
		laneFrontLoc = {
			[TEAM_RADIANT] = { [LANE_BOT] = Vector(4900, -6100, 128), [LANE_TOP] = Vector(-6200, 1900, 128) },
			[TEAM_DIRE]    = { [LANE_BOT] = Vector(5000, -6100, 128), [LANE_TOP] = Vector(-6200, 2000, 128) },
		},
		laneFrontAmount = {
			[TEAM_RADIANT] = { [LANE_BOT] = 0.25, [LANE_TOP] = 0.25, [LANE_MID] = 0.50 },
		},
		neutralCreeps = {
			{ loc = smallLoc, hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 25, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 25, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y + 25, 128), hp = 350, maxHp = 350 },
			{ loc = offLargeLoc, hp = 950, maxHp = 950 },
			{ loc = Vector(offLargeLoc.x + 30, offLargeLoc.y, 128), hp = 700, maxHp = 700 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local dSafe, rSafe = SP.GetDesire(w.allies[5])
	AssertGe(dSafe, 0.78, string.format("Double-stacked Safelane Small Camp must pull even at eqAmt=0.25 (got %.2f)", dSafe or 0))
	AssertEq(rSafe, "safelane_small_pull", string.format("Expected safelane_small_pull (got %s)", tostring(rSafe)))

	local dOff = SP.GetDesire(w.allies[4])
	AssertEq(dOff, 0, string.format("Offlane Pos 4 must NOT blindly pull when wave is already at own T1 eqAmt=0.25 (got %.2f)", dOff or 0))
end)

Test({
	id = "R35-SAFELANE-UNSTACKED-SMALL-NO-SINGLE-PULL-DOUBLEWAVE",
	name = "R35: Unstacked Safelane Small Camp (3 creeps) at :16 refuses single-pulling at moderate equilibrium (0.45) to avoid double-waving into enemy offlane",
	source = "R35 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2 * 60 + 16.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(6150, -4500, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(-500, -500, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-6200, 3500, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(-6200, 3300, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(4400, -5100, 128) },
		},
		enemies = {},
		laneFrontLoc = {
			[TEAM_RADIANT] = { [LANE_BOT] = Vector(5600, -5800, 128) },
			[TEAM_DIRE]    = { [LANE_BOT] = Vector(5700, -5800, 128) },
		},
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.45, [LANE_TOP] = 0.45, [LANE_MID] = 0.50 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local dSafe = SP.GetDesire(w.allies[5])
	AssertEq(dSafe, 0, string.format("Unstacked Safelane Small Camp at eqAmt=0.45 must NOT single-pull at :16 (got %.2f)", dSafe or 0))
end)

Test({
	id = "R35-HEALTHY-SOLO-CORE-TAKES-CS-WHILE-SUPPORT-PULLS",
	name = "R35: A healthy (92% HP) melee Pos 1 core temporarily 1v2 while Pos 5 steps away to pull/stack MUST still step up and last-hit a killable creep",
	source = "R35 / laning/native_laning.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 20.0, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1500, level = 4, hp = 920, maxHp = 1000, atkDmg = 68, atkRange = 150, loc = Vector(6200, -4100, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 950,  level = 3, hp = 700, maxHp = 750,  loc = Vector(4000, -5000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, hp = 950, maxHp = 1000, atkRange = 150, loc = Vector(6200, -3550, 128) },
			{ pid = 6, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hp = 800, maxHp = 850,  atkRange = 150, loc = Vector(6320, -3500, 128) },
		},
		laneCreeps = {
			{ team = TEAM_DIRE,    loc = Vector(6200, -3940, 128), hp = 45,  maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(6200, -4020, 128), hp = 480, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6200, -3980, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6200, -3940, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.56 } },
	})
	local attacked = nil
	w.allies[1].Action_AttackUnit = function(_, tgt) attacked = tgt end
	local NativeLaning = require(GetScriptDirectory() .. '/FunLib/laning/native_laning')
	NativeLaning.Think(w.allies[1])
	AssertTrue(attacked ~= nil and attacked:GetTeam() == TEAM_DIRE,
		"Healthy 92% HP melee core temporarily 1v2 while support pulls must take safe immediate last-hit instead of backing 1200u away")
end)

Test({
	id = "R35-UNDER-OWN-TOWER-CS-ALLOWED-WHEN-PRESSURED",
	name = "R35: A pressured (40% HP) melee core under our alive T1 tower MUST securely last-hit an enemy creep dying under own tower",
	source = "R35 / laning/native_laning.lua",
}, function()
	local radBotT1 = Vector(4904, -6192, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 20.0, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1700, level = 5, hp = 440, maxHp = 1100, atkDmg = 72, atkRange = 150, loc = Vector(5020, -6050, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 4, hp = 680, maxHp = 780,  loc = Vector(3950, -5050, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_BOT, nw = 2000, level = 5, hp = 980, maxHp = 1100, atkRange = 150, loc = Vector(5780, -5950, 128) },
			{ pid = 6, pos = 4, lane = LANE_BOT, nw = 1300, level = 4, hp = 820, maxHp = 900,  atkRange = 150, loc = Vector(5850, -5900, 128) },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(5220, -6060, 128), hp = 50, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = radBotT1 }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5220, -6060, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.44 } },
	})
	local attacked = nil
	w.allies[1].Action_AttackUnit = function(_, tgt) attacked = tgt end
	local NativeLaning = require(GetScriptDirectory() .. '/FunLib/laning/native_laning')
	local des = NativeLaning.GetDesire(w.allies[1])
	NativeLaning.Think(w.allies[1])
	AssertGe(des, 0.80, string.format("Pressured 40%% HP core under alive T1 with immediate CS must hold LANING >=0.80 (got %.2f)", des or 0))
	AssertTrue(attacked ~= nil and attacked:GetTeam() == TEAM_DIRE,
		"Pressured 40% HP core under alive T1 must last-hit the enemy creep dying under own tower")
end)

Test({
	id = "R35-SUPPORT-DOOMED-CREEP-SALVAGE-NO-CORE-STEAL",
	name = "R35: Pos 5 salvages a doomed dying enemy creep when bot core is 850u away, yet strictly refuses to steal when bot core is within range",
	source = "R35 / laning/native_laning.lua",
}, function()
	local function runSalvageCase(coreLoc)
		local w = BuildWorld({
			myTeam = TEAM_RADIANT, time = 3 * 60 + 20.0, activeBotIdx = 5,
			allies = {
				{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1300, level = 3, hp = 900, maxHp = 1000, atkDmg = 65, atkRange = 150, loc = coreLoc },
				{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, hp = 900, maxHp = 950,  loc = Vector(-500, -500, 128) },
				{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1200, level = 3, hp = 900, maxHp = 1000, loc = Vector(-6200, 3500, 128) },
				{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, hp = 700, maxHp = 750,  loc = Vector(-6200, 3300, 128) },
				{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, hp = 700, maxHp = 750,  atkDmg = 55, atkRange = 450, loc = Vector(6150, -4550, 128) },
			},
			enemies = {},
			laneCreeps = {
				{ team = TEAM_DIRE,    loc = Vector(6200, -4250, 128), hp = 32,  maxHp = 300, name = "npc_dota_creep_badguys_ranged" },
				{ team = TEAM_RADIANT, loc = Vector(6200, -4320, 128), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
			},
			laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(6200, -4300, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(6200, -4250, 128) } },
			laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.56 } },
		})
		local attacked = nil
		w.allies[5].Action_AttackUnit = function(_, tgt) attacked = tgt end
		local NativeLaning = require(GetScriptDirectory() .. '/FunLib/laning/native_laning')
		NativeLaning.Think(w.allies[5])
		return attacked ~= nil and attacked:GetTeam() == TEAM_DIRE
	end

	AssertTrue(runSalvageCase(Vector(6150, -5100, 128)),
		"Pos 5 must salvage a 32-HP doomed ranged creep when bot core is 850u away and cannot reach it")
	AssertFalse(runSalvageCase(Vector(6200, -4380, 128)),
		"Pos 5 must NOT steal the enemy creep when bot core is standing 130u away in attack range")
end)

Test({
	id = "R35-SAFELANE-STACK-BEATS-PRESPAWN-BOUNTY-AND-CORE-SKIPS-DISTANT-LOTUS",
	name = "R35: At 3:48 Safelane Pos 5 yields pre-spawn 4:00 Bounty to finish Small Camp stack first, and Pos 1 core refuses 1500u Lotus hike during active lane waves",
	source = "R35 / rune/rune_desire.lua + aba_lotus.lua + aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local bountyLoc = Vector(-996, 4431, 128)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 3 * 60 + 48.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-6150, 4200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.90, loc = Vector(6200, -4000, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(6100, -4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(-4600, 4600, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-6150, 4150, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-6150, 4100, 128) } },
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(-6150, 4100, 128), hp = 400, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
		neutralCreeps = {
			{ loc = smallLoc, hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 350, maxHp = 350 },
		},
	})
	local origGetLoc, origGetStat, origGetType = _G.GetRuneSpawnLocation, _G.GetRuneStatus, _G.GetRuneType
	_G.GetRuneSpawnLocation = function(r) if r == RUNE_BOUNTY_1 then return bountyLoc end return origGetLoc(r) end
	_G.GetRuneStatus = function(r) if r == RUNE_BOUNTY_1 then return RUNE_STATUS_MISSING end return RUNE_STATUS_MISSING end
	_G.GetRuneType = function(r) if r == RUNE_BOUNTY_1 then return RUNE_BOUNTY end return RUNE_INVALID end
	local runeMode = w.loadMode("mode_rune_generic.lua")
	local dRune5 = runeMode.GetDesire()
	_G.GetRuneSpawnLocation, _G.GetRuneStatus, _G.GetRuneType = origGetLoc, origGetStat, origGetType
	AssertLe(dRune5, 0.05, string.format("At 3:48 Safelane Pos 5 must yield pre-spawn 4:00 bounty to Small Camp stack (got %.2f)", dRune5 or 0))

	local Lotus = require(GetScriptDirectory() .. '/FunLib/aba_lotus')
	local dLotus1 = Lotus.GetDesire(w.allies[1])
	AssertEq(dLotus1, 0, string.format("Pos 1 core farming active lane wave 1400u from Lotus Pool must NOT hike out of lane for Lotus (got %.2f)", dLotus1 or 0))
end)

Test({
	id = "R35-POS5-PULL-FARM-LASTHIT-DENY-AND-CLEANUP",
	name = "R35: After pulling allied wave into Safelane Small Camp, Pos 5 stays in pull_farm to last-hit neutrals, deny <50% allied creeps, and finish leftover neutrals before :00",
	source = "R35 / aba_stack_pull.lua",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2 * 60 + 22.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1200, level = 3, hpPct = 0.85, loc = Vector(-5600, 5400, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1200, level = 3, hpPct = 0.90, loc = Vector(6200, -4000, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 900,  level = 2, hpPct = 0.90, loc = Vector(6100, -4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 900,  level = 2, hpPct = 0.90, atkDmg = 58, atkRange = 450, loc = Vector(-4180, 5050, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5400, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5600, 5350, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.25 } },
		neutralCreeps = {
			{ loc = Vector(smallLoc.x - 10, smallLoc.y, 128), hp = 35, maxHp = 350 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y, 128), hp = 300, maxHp = 350 },
			{ loc = Vector(smallLoc.x - 30, smallLoc.y, 128), hp = 300, maxHp = 350 },
			{ loc = Vector(smallLoc.x, smallLoc.y + 20, 128), hp = 300, maxHp = 350 },
			{ loc = Vector(smallLoc.x, smallLoc.y - 20, 128), hp = 300, maxHp = 350 },
		},
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(smallLoc.x - 120, smallLoc.y + 80, 128), hp = 180, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	-- Arm pull -> transition to pull_out -> engage allied lane creep -> enters pull_farm!
	local d0 = SP.GetDesire(w.allies[5])
	AssertGe(d0, 0.78, "Pos 5 must start pull on stacked small camp")
	-- Simulate engagement: issue confirmed aggro attack -> pull_out -> neutral engages allied lane creep -> pull_farm!
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro issues attack (sets aggroIssuedAt)
	WORLD.neutralCreeps[1]._attackTarget = w.allies[5]
	WORLD.time = WORLD.time + 0.35
	SP.Think(w.allies[5]) -- confirmed aggro -> pull_out
	WORLD.neutralCreeps[1]._attackTarget = WORLD.laneCreeps[1]
	SP.Think(w.allies[5]) -- pull_out sees engagement -> enters pull_farm!
	WORLD.time = WORLD.time + 0.5
	local dFarm = SP.GetDesire(w.allies[5])
	AssertGe(dFarm, 0.80, string.format("Pos 5 must stay in pull_farm (>=0.80) to farm neutrals & deny creeps (got %.2f)", dFarm or 0))
	local hit = nil
	w.allies[5].Action_AttackUnit = function(_, tgt) hit = tgt end
	SP.Think(w.allies[5])
	AssertTrue(hit == WORLD.neutralCreeps[1], "Pos 5 in pull_farm must prioritize last-hitting the 35-HP killable neutral")
	-- Kill neutral 1; now neutral 2-5 are healthy (300 HP) while allied lane creep is 180/550 (<50%) -> deny/burn or finish!
	WORLD.neutralCreeps[1]._alive = false
	WORLD.laneCreeps[1]._hp = 35
	hit = nil
	SP.Think(w.allies[5])
	AssertTrue(hit == WORLD.laneCreeps[1], "Pos 5 in pull_farm must deny the 35-HP <50% allied lane creep")
	-- Once allied lane creep dies, Pos 5 MUST actively clear leftover neutral so camp respawns fresh at :00!
	WORLD.laneCreeps[1]._alive = false
	hit = nil
	SP.Think(w.allies[5])
	AssertTrue(hit ~= nil and hit:GetTeam() == TEAM_NEUTRAL, "Pos 5 in pull_farm must finish leftover neutral once allied wave dies so camp respawns at :00")
end)

Test({
	id = "R35-STACK-PULLOUT-NO-FOG-CAP-AND-WARD-YIELD",
	name = "R35: Stack pull_out projects >=1200u even when IsLocationPassable=false in Fog (preventing ranged neutrals stopping inside spawn box), and laning ward mode yields to active StackPull",
	source = "R35 / aba_stack_pull.lua + mode_ward_generic.lua",
}, function()
	local smallLoc = Vector(-3910.8, 4829.3, 128.0)
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 4 * 60 + 54.8, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-5600, 5400, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1700, level = 5, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, hpPct = 0.90, loc = Vector(6200, -4000, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1000, level = 3, hpPct = 0.90, loc = Vector(6100, -4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 950,  level = 3, hpPct = 0.90, atkDmg = 55, atkRange = 450, loc = Vector(-4330, 4845, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_TOP] = Vector(-5600, 5400, 128) }, [TEAM_RADIANT] = { [LANE_TOP] = Vector(-5600, 5350, 128) } },
		laneFrontAmount = { [TEAM_DIRE] = { [LANE_TOP] = 0.25 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 25, smallLoc.y, 128), hp = 400, maxHp = 400 },
		},
	})
	local origPassable = _G.IsLocationPassable
	_G.IsLocationPassable = function() return false end
	local SP = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
	local dStack = SP.GetDesire(w.allies[5])
	AssertGe(dStack, 0.85, "Pos 5 must be committed to stacking Safelane Small Camp at 4:54.8")

	-- Laning ward mode must yield 0 desire during active StackPull window so planting wards never hijacks :55 stack!
	local wardMode = w.loadMode("mode_ward_generic.lua")
	AssertEq(wardMode.GetDesire(), 0, "mode_ward_generic must yield 0 during active laning StackPull window")

	-- Tick-0 aggro must NOT skip attacking even if WasRecentlyDamagedByCreep is true; once attack fires, pull_out projects >=1200u!
	local moveDst = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) moveDst = pt end
	SP.Think(w.allies[5]) -- approach -> aggro
	SP.Think(w.allies[5]) -- aggro issues attack (sets aggroIssuedGameTime = GameTime())
	WORLD.time = WORLD.time + 0.55
	w.allies[5].GetLastAttackTime = function() return GameTime() end
	SP.Think(w.allies[5]) -- confirmed shot -> pull_out!
	_G.IsLocationPassable = origPassable
	AssertTrue(moveDst ~= nil, "pull_out must issue MoveToLocation")
	local pullDist = math.sqrt((moveDst.x - smallLoc.x) ^ 2 + (moveDst.y - smallLoc.y) ^ 2)
	AssertGe(pullDist, 1200, string.format("Stack pull_out must project >=1200u even in Fog (got %.0fu)", pullDist))
end)

Test({
	id = "R35-STASH-REGEN-HOLDS-BEHIND-TOWER-NO-FOUNTAIN-HIKE",
	name = "R35: A 16%-HP laner with healing consumable already purchased in Stash holds safely behind own alive T1 tower instead of marching 9000u to Fountain",
	source = "R35 / retreat/retreat_think.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 6 * 60 + 10, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1900, level = 5, hpPct = 0.16, loc = Vector(-5200, 5850, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1800, level = 5, hpPct = 0.90, loc = Vector(6200, -4000, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(6100, -4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.85, loc = Vector(-5400, 5600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 3, lane = LANE_TOP, nw = 2100, level = 5, hpPct = 0.85, loc = Vector(-6100, 4400, 128) },
		},
		towers = {
			{ team = TEAM_DIRE, loc = Vector(-4680, 5950, 128), hp = 1800, maxHp = 1800 },
		},
	})
	-- Simulate healing consumable waiting in Stash (slot 9) while courier prepares to deliver
	w.allies[1].FindItemSlot = function() return 9 end
	local RetThink = require(GetScriptDirectory() .. '/FunLib/retreat/retreat_think')
	local ftn = Vector(7000, 6500, 256)
	local bLoc = w.allies[1]:GetLocation()
	local dst, kind = RetThink.GetTargetLocation(w.allies[1], {}, {}, bLoc, ftn, 12200, w.enemies)
	AssertEq(kind, "ally_tower", "16% HP laner with healing consumable in Stash must hold safely behind allied T1 (ally_tower), NOT hike 9000u to fountain (got " .. tostring(kind) .. ")")
	AssertTrue(dst ~= nil and math.sqrt((dst.x + 4680) ^ 2 + (dst.y - 5950) ^ 2) <= 950, "Hold spot must stay behind Dire Top T1")
end)

Test({
	id = "R35-ENEMY-RESPAWN-DISCARDS-STALE-CORPSE-LASTLOC",
	name = "R35: When an enemy hero transitions dead->alive in Fog, UpdateTracker discards stale pre-death corpse GetHeroLastSeenInfo so counter_gank never chases a ghost across river",
	source = "R35 / strategy/tracker_combat.lua + strategy/gank_squad.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 34 * 60 + 10, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 9000, level = 15, hpPct = 0.85, loc = Vector(-3100, 2300, 128) },
			{ pid = 1, pos = 2, nw = 8200, level = 15, hpPct = 0.95, loc = Vector(-2900, 2200, 128) },
			{ pid = 2, pos = 3, nw = 11200, level = 16, hpPct = 0.95, loc = Vector(-2950, 2100, 128) },
			{ pid = 3, pos = 4, nw = 5500, level = 14, hpPct = 0.90, loc = Vector(-3000, 2350, 128) },
			{ pid = 4, pos = 5, nw = 7800, level = 15, hpPct = 0.95, loc = Vector(-3200, 1500, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 8300, level = 13, alive = false, visible = false, loc = Vector(-1579, 1015, 128) },
			{ pid = 6, pos = 2, nw = 14300, level = 19, alive = true, visible = false, loc = Vector(-3800, -500, 128) },
			{ pid = 7, pos = 3, nw = 11000, level = 14, alive = true, visible = false, loc = Vector(-3850, -400, 128) },
			{ pid = 8, pos = 4, nw = 7600, level = 12, alive = true, visible = false, loc = Vector(-3820, -520, 128) },
			{ pid = 9, pos = 5, nw = 5700, level = 11, alive = true, visible = false, loc = Vector(-3860, -570, 128) },
		},
	})
	local Strat = require(GetScriptDirectory() .. '/FunLib/aba_strategy')
	Strat.UpdateTracker()
	-- 35s later enemy 1 respawns in enemy Fountain (Fog), while engine GetHeroLastSeenInfo still returns pre-death spot (-1579, 1015) with age 4s!
	WORLD.time = WORLD.time + 35.0
	w.enemies[1]._alive = true
	w.enemies[1]._visible = false
	local origLastSeen = _G.GetHeroLastSeenInfo
	_G.GetHeroLastSeenInfo = function(pid)
		if pid == 5 then return { { location = Vector(-1579, 1015, 128), time_since_seen = 4.0 } } end
		return origLastSeen(pid)
	end
	Strat.UpdateTracker()
	local gankOrd = Strat.GetBotGankOrder(w.allies[2])
	_G.GetHeroLastSeenInfo = origLastSeen
	AssertFalse(gankOrd ~= nil and gankOrd.active and gankOrd.kind == "counter_gank" and gankOrd.targetPid == 5,
		"Respawned enemy in Fog with stale pre-death corpse GetHeroLastSeenInfo must NEVER trigger ghost counter_gank!")
end)

Test({
	id = "R35-NO-LATE-BEHIND-FAR-CORNER-TORMENTOR-DETOUR",
	name = "R35: At 48m when -8.8k behind with outer towers down and 4 enemies alive, soft Tormentor MUST NOT hijack the team 10,000u to a corner",
	source = "R35 / strategy/tormentor_decision.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 48 * 60 + 20, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 15600, level = 23, hpPct = 0.85, loc = Vector(600, 2200, 128) },
			{ pid = 1, pos = 2, nw = 12200, level = 20, hpPct = 0.95, loc = Vector(700, 2800, 128) },
			{ pid = 2, pos = 3, nw = 15200, level = 20, hpPct = 0.95, loc = Vector(1400, 3400, 128) },
			{ pid = 3, pos = 4, nw = 8200,  level = 21, hpPct = 0.70, loc = Vector(800, 2900, 128) },
			{ pid = 4, pos = 5, nw = 11800, level = 21, hpPct = 0.80, loc = Vector(1500, 3600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 16000, level = 22, alive = true,  loc = Vector(-4000, -4000, 128) },
			{ pid = 6, pos = 2, nw = 19500, level = 25, alive = true,  loc = Vector(-4100, -3900, 128) },
			{ pid = 7, pos = 3, nw = 16000, level = 22, alive = true,  loc = Vector(-4200, -4100, 128) },
			{ pid = 8, pos = 4, nw = 11500, level = 20, alive = true,  loc = Vector(-3900, -4200, 128) },
			{ pid = 9, pos = 5, nw = 9000,  level = 19, alive = false, loc = Vector(-4000, -4000, 128) },
		},
		towers = {
			{ team = TEAM_DIRE, slot = TOWER_TOP_3, loc = Vector(3500, 5800, 256), hp = 2500, maxHp = 2500 },
			{ team = TEAM_DIRE, slot = TOWER_MID_3, loc = Vector(4200, 3700, 256), hp = 2500, maxHp = 2500 },
			{ team = TEAM_DIRE, slot = TOWER_BOT_3, loc = Vector(6200, 3000, 256), hp = 2500, maxHp = 2500 },
		},
	})
	local st = w.Strategy.UpdateTracker()
	st.tormentorKilledCount = 1
	local lock = w.Strategy.GetTormentorLockLevel()
	AssertEq(lock, "none", "At 48m behind -8.8k with 4 enemies alive and outer towers down, soft Tormentor must NOT lock (got " .. tostring(lock) .. ")")
end)

Test({
	id = "R35-BEHIND-3MAN-T2-SPLIT-DISBANDS-ON-ENEMY-RESPAWN",
	name = "R35: When -4.6k behind with only 3 allies at enemy Mid T2 (2 teammates 6500u away) and 4 enemies alive/respawning within 10s, push campaign disbands cleanly before 3v5 wipe",
	source = "R35 / strategy/push_campaign.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 44 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 14200, level = 22, hpPct = 1.0, loc = Vector(-2350, -2170, 128) },
			{ pid = 1, pos = 2, nw = 11400, level = 20, hpPct = 1.0, loc = Vector(-2390, -2160, 128) },
			{ pid = 2, pos = 3, nw = 14600, level = 20, hpPct = 0.98, loc = Vector(2728, 5733, 128) },
			{ pid = 3, pos = 4, nw = 7300,  level = 20, hpPct = 0.96, loc = Vector(-2460, -2290, 128) },
			{ pid = 4, pos = 5, nw = 10800, level = 20, hpPct = 1.0, loc = Vector(2490, 5765, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 14000, level = 20, alive = false, reviveTime = 7.0, loc = Vector(-6800, -6400, 256) },
			{ pid = 6, pos = 2, nw = 18500, level = 24, alive = false, reviveTime = 8.0, loc = Vector(-6800, -6400, 256) },
			{ pid = 7, pos = 3, nw = 13500, level = 20, alive = false, reviveTime = 9.0, loc = Vector(-6800, -6400, 256) },
			{ pid = 8, pos = 4, nw = 9500,  level = 18, alive = true,  loc = Vector(-3400, -3200, 128) },
			{ pid = 9, pos = 5, nw = 7400,  level = 17, alive = false, reviveTime = 6.0, loc = Vector(-6800, -6400, 256) },
		},
		towers = {
			{ team = TEAM_RADIANT, slot = TOWER_MID_2, loc = Vector(-3550, -2790, 128), hp = 2200, maxHp = 2500 },
		},
	})
	local st = w.Strategy.UpdateTracker()
	for _, ep in ipairs({ 5, 6, 7, 9 }) do if st.enemies[ep] then st.enemies[ep].reviveTime = 7.0 end end
	st.pushCampaign = { active = true, lane = LANE_MID, targetTier = 2, startedAt = WORLD.time - 20, isCounterPush = false, pushSquad = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true } }
	local res = w.Strategy.EvaluatePushCampaign(w.allies[1])
	AssertFalse(res ~= nil and res.active, "Behind -4.6k 3-man split at enemy Mid T2 must disband before 4 enemies respawn into a 3v5 wipe (got reason=" .. tostring(res and res.reason) .. ")")
end)
