-- ============================================================================
-- Suite 31: Iter-14 Laning Cross-Map Gank Discipline & Low-Mana Hunt Guard
-- Neutral Lineup-Agnostic Authoritative Regression Suite
-- ============================================================================

-- 1. During laning phase (<10m), Pos 2 midlaner MUST NOT be pulled across the map (>2600u)
--    for a sidelane hunt_hero call (especially when low mana / unable to cast full combo).
Test({
	id = "R14-LANING-POS2-NO-CROSSMAP-HUNT",
	name = "R14: During laning phase (<10m), Pos 2 midlaner is NOT pulled across the map (>2600u) into sidelane hunt_hero",
	source = "Iter-14 / gank_squad.lua BuildGankSquad",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 490, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2000, level = 5, hpPct = 0.85, mpPct = 0.60, loc = Vector(5500, -4500, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 6, hpPct = 0.90, mpPct = 0.20, mana = 180, maxMana = 900, canTP = true, loc = Vector(-500, -400, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1500, level = 5, hpPct = 0.70, mpPct = 0.70, loc = Vector(-6100, 2600, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1200, level = 4, hpPct = 0.75, mpPct = 0.75, loc = Vector(-6000, 2500, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1200, level = 4, hpPct = 0.75, mpPct = 0.75, loc = Vector(5400, -4600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 2100, level = 5, hpPct = 0.85, loc = Vector(-6000, 3600, 128) },
			{ pid = 6, pos = 2, nw = 2200, level = 6, hpPct = 0.90, loc = Vector(200, 100, 128) },
			{ pid = 7, pos = 3, nw = 2100, level = 5, hpPct = 0.90, loc = Vector(6000, -3600, 128) },
			{ pid = 8, pos = 4, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(6200, -3500, 128) },
			{ pid = 9, pos = 5, nw = 1500, level = 4, hpPct = 0.85, loc = Vector(-5900, 3500, 128) },
		},
	})
	local order = w.Strategy.GetBotGankOrder(w.allies[2])
	local crossMapHunt = (order ~= nil and order.active and order.kind == "hunt_hero")
	AssertFalse(crossMapHunt,
		"Pos 2 midlaner during laning (<10m) MUST NOT be pulled across the map into sidelane hunt_hero")
end)

-- 2. Post-laning (>=10m), a low-mana hero (<30% MP and <240 mana) >2200u away is NOT drafted into cross-map hunt_hero.
Test({
	id = "R14-LOW-MANA-NO-FAR-HUNT",
	name = "R14: Post-laning hero with <30% MP and <240 mana is NOT drafted into distant (>2200u) hunt_hero squad",
	source = "Iter-14 / gank_squad.lua BuildGankSquad",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 900, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 5500, level = 10, hpPct = 0.90, mpPct = 0.80, loc = Vector(4500, -4500, 128) },
			{ pid = 1, pos = 2, nw = 5800, level = 11, hpPct = 0.90, mpPct = 0.18, mana = 160, maxMana = 900, canTP = true, loc = Vector(-500, -500, 128) },
			{ pid = 2, pos = 3, nw = 4800, level = 10, hpPct = 0.85, mpPct = 0.70, loc = Vector(-4200, 3800, 128) },
			{ pid = 3, pos = 4, nw = 3200, level = 8,  hpPct = 0.85, mpPct = 0.70, loc = Vector(-4100, 3700, 128) },
			{ pid = 4, pos = 5, nw = 3000, level = 8,  hpPct = 0.85, mpPct = 0.70, loc = Vector(-4300, 3900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 9000, level = 13, hpPct = 0.85, loc = Vector(-4600, 4400, 128) },
			{ pid = 6, pos = 2, nw = 5500, level = 10, hpPct = 0.90, loc = Vector(4500, 4000, 128) },
			{ pid = 7, pos = 3, nw = 5000, level = 10, hpPct = 0.90, loc = Vector(4600, 4100, 128) },
			{ pid = 8, pos = 4, nw = 3200, level = 8,  hpPct = 0.90, loc = Vector(4700, 4200, 128) },
			{ pid = 9, pos = 5, nw = 3000, level = 8,  hpPct = 0.90, loc = Vector(4800, 4300, 128) },
		},
	})
	local order = w.Strategy.GetBotGankOrder(w.allies[2])
	local farHunt = (order ~= nil and order.active and order.kind == "hunt_hero")
	AssertFalse(farHunt,
		"Low-mana (<30% MP, <240 mana) hero >2200u away must NOT be drafted into distant hunt_hero")
end)

-- 3. Dynamic Half-Map Jungle Release: when Pos 1 releases its half-map jungle (non-farming pickoff core),
--    Pos 2 farming core MUST NOT receive the -1600 half-map penalty in Pos 1's quadrant (can farm BOTH halves!).
Test({
	id = "R14-DYNAMIC-JUNGLE-RELEASE",
	name = "R14: When Pos 1 releases jungle ownership (pickoff core), Pos 2 farming core has no -1600 penalty in our_safe quadrant",
	source = "Iter-14 / control_zone.lua & solo_pickoff.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 960, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 5600, level = 11, hpPct = 0.90, loc = Vector(2200, 1800, 128) },
			{ pid = 1, pos = 2, nw = 6400, level = 12, hpPct = 0.92, loc = Vector(-2200, -1400, 128) },
			{ pid = 2, pos = 3, nw = 4800, level = 10, loc = Vector(-4200, 3200, 128) },
			{ pid = 3, pos = 4, nw = 3200, level = 8,  loc = Vector(-4000, 3000, 128) },
			{ pid = 4, pos = 5, nw = 3000, level = 8,  loc = Vector(3200, -4200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 6200, level = 11, loc = Vector(3800, 4600, 128) },
			{ pid = 6, pos = 2, nw = 6000, level = 11, loc = Vector(2400, 2600, 128) },
			{ pid = 7, pos = 3, nw = 5000, level = 10, loc = Vector(5000, 1500, 128) },
			{ pid = 8, pos = 4, nw = 3200, level = 8,  loc = Vector(4200, 3800, 128) },
			{ pid = 9, pos = 5, nw = 3000, level = 8,  loc = Vector(3600, 4400, 128) },
		},
	})
	-- Simulate Pos 1 as a pickoff core releasing half-map jungle ownership via neutral hook
	local origRelease = w.Strategy.ShouldReleaseHalfMapJungle
	w.Strategy.ShouldReleaseHalfMapJungle = function(u)
		return u ~= nil and u:GetPlayerID() == 0
	end
	local safeSpot = Vector(2200, -4600, 128)
	local pref = w.Strategy.GetCoreHalfSidePreference(w.allies[2], safeSpot)
	w.Strategy.ShouldReleaseHalfMapJungle = origRelease
	AssertGt(pref, -100, "Pos 2 farming core must NOT be penalized in our_safe when Pos 1 released half-map jungle (got " .. tostring(pref) .. ")")
end)

-- 4. Solo Pickoff Order: pickoff core with healthy HP/MP hunts isolated visible enemy (0 nearby enemy backups)
--    and does NOT jump into a clustered 3-enemy group.
Test({
	id = "R14-SOLO-PICKOFF-ISOLATED",
	name = "R14: Pickoff assassin core hunts an isolated visible enemy (>=3400u from enemy base) via solo_pickoff order",
	source = "Iter-14 / solo_pickoff.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 960, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 6000, level = 11, hpPct = 0.92, mpPct = 0.85, loc = Vector(1200, -200, 128) },
			{ pid = 1, pos = 2, nw = 6800, level = 12, hpPct = 0.92, loc = Vector(-2000, -1800, 128) },
			{ pid = 2, pos = 3, nw = 5000, level = 10, loc = Vector(-4200, 2600, 128) },
			{ pid = 3, pos = 4, nw = 3400, level = 8,  loc = Vector(-4100, 2500, 128) },
			{ pid = 4, pos = 5, nw = 3200, level = 8,  loc = Vector(3000, -4200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 6200, level = 10, hpPct = 0.72, loc = Vector(3200, -600, 128) },
			{ pid = 6, pos = 2, nw = 6500, level = 11, loc = Vector(-3800, 4800, 128) },
			{ pid = 7, pos = 3, nw = 5200, level = 10, loc = Vector(-3700, 4900, 128) },
			{ pid = 8, pos = 4, nw = 3400, level = 8,  loc = Vector(-3900, 4700, 128) },
			{ pid = 9, pos = 5, nw = 3200, level = 8,  loc = Vector(-3600, 4800, 128) },
		},
	})
	local origIsPickoff = w.Strategy.IsPickoffAssassinCore
	local origCross = w.Strategy.CanPickoffCrossRiver
	w.Strategy.IsPickoffAssassinCore = function(u) return u ~= nil and u:GetPlayerID() == 0 end
	w.Strategy.CanPickoffCrossRiver = function(u) return u ~= nil and u:GetPlayerID() == 0 end
	local ord = w.Strategy.GetSoloPickoffOrder(w.allies[1])
	w.Strategy.IsPickoffAssassinCore = origIsPickoff
	w.Strategy.CanPickoffCrossRiver = origCross
	AssertTrue(ord ~= nil and ord.active and ord.kind == "solo_pickoff" and ord.targetPid == 5,
		"Pickoff core MUST generate solo_pickoff order targeting isolated visible enemy pid=5")
end)

-- 5. Laning Lv1-5 Support 1v2 Safety: Pos 4/5 support MUST NOT override native_laning with ATK>0.58
--    into 2 healthy enemies when lane partner is low-HP (<48%) or far away (>1150u).
Test({
	id = "R14-LANING-SUPP-NO-1V2-DIVE",
	name = "R14: Lv4 support facing 2 healthy enemies with low-HP/distant partner caps native_attack desire <= 0.58",
	source = "Iter-14 / native_attack.lua GetDesire",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 280, activeBotIdx = 4,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1400, level = 4, hpPct = 0.85, loc = Vector(5400, -5600, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1600, level = 5, hpPct = 0.85, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1300, level = 4, hpPct = 0.40, loc = Vector(-6100, 4900, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 4, hpPct = 0.72, loc = Vector(-5300, 4050, 128), attackRange = 550, attackDamage = 58 },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 850,  level = 3, hpPct = 0.85, loc = Vector(5200, -5800, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 1500, level = 4, hpPct = 0.82, loc = Vector(-5250, 4550, 128) },
			{ pid = 6, pos = 2, nw = 1600, level = 5, hpPct = 0.90, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1400, level = 4, hpPct = 0.88, loc = Vector(5600, -5200, 128) },
			{ pid = 8, pos = 4, nw = 950,  level = 3, hpPct = 0.88, loc = Vector(5800, -5000, 128) },
			{ pid = 9, pos = 5, nw = 950,  level = 4, hpPct = 0.85, loc = Vector(-5450, 4500, 128) },
		},
	})
	local NativeAttack = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')
	local d = NativeAttack.GetDesire(w.allies[4], NativeAttack.CreateState())
	AssertLe(d, 0.58, "Lv4 support must NOT dive 1v2 with low-HP/distant partner (got attack desire " .. tostring(d) .. ")")
end)

-- 6. Laning Lv1-5 Support Even 2v2 Discipline: Pos 5 support MUST NOT launch all-in ATK>0.58
--    into 2 healthy non-stunned enemies in an even 2v2 while lane core is farming.
Test({
	id = "R14-LANING-SUPP-NO-HEALTHY-2V2-ALLIN",
	name = "R14: Lv3 support in even 2v2 vs healthy non-stunned enemies caps native_attack desire <= 0.58",
	source = "Iter-14 / native_attack.lua GetDesire",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 195, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.88, mode = BOT_MODE_LANING, loc = Vector(6100, -4200, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.85, loc = Vector(-6100, 4200, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 800,  level = 3, hpPct = 0.85, loc = Vector(-6200, 4300, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 800,  level = 3, hpPct = 0.88, mode = BOT_MODE_LANING, loc = Vector(6050, -4300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-5900, 4500, 128) },
			{ pid = 6, pos = 2, nw = 1200, level = 4, hpPct = 0.90, loc = Vector(200, 200, 128) },
			{ pid = 7, pos = 3, nw = 1150, level = 3, hpPct = 0.90, loc = Vector(6200, -3800, 128) },
			{ pid = 8, pos = 4, nw = 850,  level = 3, hpPct = 0.88, loc = Vector(6250, -3700, 128) },
			{ pid = 9, pos = 5, nw = 850,  level = 3, hpPct = 0.90, loc = Vector(-5800, 4600, 128) },
		},
	})
	local NativeAttack = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')
	local d = NativeAttack.GetDesire(w.allies[5], NativeAttack.CreateState())
	AssertLe(d, 0.58, "Lv3 support in healthy even 2v2 must cap attack desire <= 0.58 (got " .. tostring(d) .. ")")
end)

-- 7. Early post-laning (10:40) OOM hero (<20% MP) must NOT force local_outnumber organic T1 dive
--    against a healthy enemy T1 while dead enemies respawn within 9s!
Test({
	id = "R14-EARLY-OOM-NO-T1-ORGANIC-DIVE",
	name = "R14: Early post-laning OOM hero (<20% MP) with enemies respawning <=9s does NOT force local_outnumber T1 push",
	source = "Iter-14 / organic_macro.lua EvaluateOrganicLanePush",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 640, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 2800, level = 7, hpPct = 0.85, mpPct = 0.50, loc = Vector(5100, -5200, 128) },
			{ pid = 1, pos = 2, nw = 2900, level = 8, hpPct = 0.95, mpPct = 0.12, mana = 90, maxMana = 750, loc = Vector(-6000, 3820, 128) },
			{ pid = 2, pos = 3, nw = 2400, level = 6, alive = false, reviveTime = 12, loc = Vector(-6070, 2570, 128) },
			{ pid = 3, pos = 4, nw = 1600, level = 6, hpPct = 0.72, mpPct = 0.80, loc = Vector(-6080, 3890, 128) },
			{ pid = 4, pos = 5, nw = 1500, level = 5, hpPct = 0.95, mpPct = 0.14, loc = Vector(-6270, 3860, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 2900, level = 6, alive = false, reviveTime = 6, loc = Vector(-5140, 3430, 128) },
			{ pid = 6, pos = 2, nw = 3500, level = 8, hpPct = 0.60, loc = Vector(-4450, 5810, 128) },
			{ pid = 7, pos = 3, nw = 2500, level = 6, hpPct = 0.95, loc = Vector(6110, -4320, 128) },
			{ pid = 8, pos = 4, nw = 2100, level = 5, hpPct = 0.95, loc = Vector(6570, 220, 128) },
			{ pid = 9, pos = 5, nw = 1900, level = 5, alive = false, reviveTime = 7, loc = Vector(-5460, 3270, 128) },
		},
	})
	local res = w.Strategy.EvaluateOrganicLanePush(w.allies[2], LANE_TOP)
	AssertFalse(res ~= nil and res.allow, "OOM hero at 10:40 with enemies respawning in 6-7s must NOT force organic T1 dive")
end)

-- 8. Squishy low-maxHP laner with <=280 absolute HP (even at 46% HP!) off-tower facing a nearby visible
--    enemy within 950u MUST trigger strong retreat (>=0.85) instead of standing in 1-shot nuke range!
Test({
	id = "R14-LANING-LOW-ABS-HP-RETREAT",
	name = "R14: Squishy laner at 260/560 abs HP (46%) off-tower facing enemy within 700u triggers retreat >= 0.85",
	source = "Iter-14 / retreat_desire.lua & native_laning.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 370, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_TOP, nw = 1700, level = 4, hpPct = 0.85, loc = Vector(-6000, 4800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1800, level = 5, hpPct = 0.85, loc = Vector(400, 400, 128) },
			{ pid = 2, pos = 3, lane = LANE_BOT, nw = 1500, level = 4, maxHp = 560, hpPct = 0.464, loc = Vector(6100, -3800, 128) },
			{ pid = 3, pos = 4, lane = LANE_BOT, nw = 1100, level = 4, hpPct = 0.50, loc = Vector(6150, -3750, 128) },
			{ pid = 4, pos = 5, lane = LANE_TOP, nw = 1000, level = 4, hpPct = 0.80, loc = Vector(-6100, 4900, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 2000, level = 4, hpPct = 0.80, loc = Vector(5750, -4300, 128) },
			{ pid = 6, pos = 2, nw = 2200, level = 5, hpPct = 0.90, loc = Vector(-100, -100, 128) },
			{ pid = 7, pos = 3, nw = 1700, level = 4, hpPct = 0.90, loc = Vector(-5800, 4400, 128) },
			{ pid = 8, pos = 4, nw = 1300, level = 4, hpPct = 0.90, loc = Vector(-5900, 4300, 128) },
			{ pid = 9, pos = 5, nw = 1800, level = 4, hpPct = 0.92, loc = Vector(6050, -4350, 128) },
		},
	})
	local ret = w.loadMode("mode_retreat_generic.lua")
	local d = ret.GetDesire()
	AssertGe(d, 0.85, "Squishy laner at 260 abs HP off-tower facing enemy at 550u must retreat >= 0.85 (got " .. tostring(d) .. ")")
end)

Test({
	id = "R14-HG-ATTACK-NO-DROP-LOWGROUND",
	name = "R14: Defender on own HG plateau MUST NOT get Attack desire to chase out-of-range low-ground siegers down the ramp",
	source = "R14 / native_attack.lua HG elevation discipline",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2680, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 13500, level = 19, hpPct = 0.90, atkRange = 150, loc = Vector(4450, 3900, 256) },
			{ pid = 1, pos = 2, nw = 12000, level = 18, hpPct = 0.0, alive = false, loc = Vector(4000, 2300, 128) },
			{ pid = 2, pos = 3, nw = 12800, level = 18, hpPct = 0.95, atkRange = 600, loc = Vector(4480, 3950, 256) },
			{ pid = 3, pos = 4, nw = 7600, level = 16, hpPct = 0.95, atkRange = 600, loc = Vector(4520, 4000, 256) },
			{ pid = 4, pos = 5, nw = 6800, level = 15, hpPct = 0.0, alive = false, loc = Vector(3770, 3120, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11500, level = 16, hpPct = 0.90, loc = Vector(3500, 2900, 128) },
			{ pid = 6, pos = 2, nw = 14000, level = 20, hpPct = 0.90, loc = Vector(3430, 2850, 128) },
			{ pid = 7, pos = 3, nw = 10500, level = 16, hpPct = 0.90, loc = Vector(3620, 3100, 128) },
			{ pid = 8, pos = 4, nw = 10200, level = 15, hpPct = 0.90, loc = Vector(3660, 3050, 128) },
			{ pid = 9, pos = 5, nw = 6500, level = 13, hpPct = 0.90, loc = Vector(3450, 2860, 128) },
		},
	})
	local atk = w.loadMode("mode_attack_generic.lua")
	local d = atk.GetDesire()
	AssertLe(d, 0.05, "Ranged defender on HG plateau must NOT chase low-ground siegers beyond attack range (got " .. tostring(d) .. ")")
end)

Test({
	id = "R14-PUSH-SQUAD-NO-BASE-ESCORT-SCATTER",
	name = "R14: 4-man push squad already at enemy T2 MUST NOT scatter 9000u back to own base wave when no enemies cut it",
	source = "R14 / push/think.ts anti-scatter escort guard",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2560, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 13000, level = 19, loc = Vector(-200, -5800, 128) },
			{ pid = 1, pos = 2, nw = 11500, level = 18, loc = Vector(-450, -6100, 128) },
			{ pid = 2, pos = 3, nw = 12200, level = 18, loc = Vector(-500, -5400, 128) },
			{ pid = 3, pos = 4, nw = 7200, level = 16, loc = Vector(-520, -6150, 128) },
			{ pid = 4, pos = 5, nw = 6400, level = 15, loc = Vector(-800, -5200, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11000, level = 15, alive = false, loc = Vector(20, -3535, 128) },
			{ pid = 6, pos = 2, nw = 13000, level = 19, loc = Vector(-1760, 2880, 128) },
			{ pid = 7, pos = 3, nw = 9800, level = 15, loc = Vector(-7000, -6500, 256) },
			{ pid = 8, pos = 4, nw = 9500, level = 14, loc = Vector(-4400, -3800, 256) },
			{ pid = 9, pos = 5, nw = 6000, level = 12, alive = false, loc = Vector(-3099, 2072, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_MID_2] = true } },
		laneFrontLoc = { [TEAM_DIRE] = { [LANE_BOT] = Vector(6280, 1980, 128) } },
	})
	local pushBot = w.loadMode("mode_push_tower_bot_generic.lua")
	pushBot.Think()
	local acts = w.allies[3]._actions or {}
	local badRetreatToOwnBase = false
	for _, a in ipairs(acts) do
		if a.loc ~= nil and a.loc.x > 4000 and a.loc.y > 0 then
			badRetreatToOwnBase = true
		end
	end
	AssertFalse(badRetreatToOwnBase, "4-man push squad at enemy Bot T2 must NOT walk 9000u back to own Dire Bot T2")
end)
