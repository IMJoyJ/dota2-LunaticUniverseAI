-- ============================================================================
-- Suite 32: Iteration-15 Neutral Regressions
-- Zero hero/ability/buff/item names — pure role/state-machine contracts.
-- ============================================================================

Test({
	id = "R15-FARM-NO-KILL-LEAD-SHUTOFF",
	name = "R15: Core MUST keep farming when team leads by +25 kills and no push campaign is active",
	source = "R15 / farm_desire.lua (no +20 kill-lead farm shutoff)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 2160, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 11500, level = 17, kills = 10, loc = Vector(3400, 3200, 128) },
			{ pid = 1, pos = 2, nw = 9500, level = 17, kills = 8, loc = Vector(2200, 1400, 128) },
			{ pid = 2, pos = 3, nw = 12800, level = 18, kills = 12, loc = Vector(1800, 2600, 128) },
			{ pid = 3, pos = 4, nw = 8400, level = 16, kills = 4, loc = Vector(2600, 2800, 128) },
			{ pid = 4, pos = 5, nw = 7900, level = 16, kills = 2, loc = Vector(3000, 3600, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 13500, level = 19, kills = 4, loc = Vector(-5200, -4800, 256) },
			{ pid = 6, pos = 2, nw = 13600, level = 18, kills = 2, loc = Vector(-4800, -4600, 256) },
			{ pid = 7, pos = 3, nw = 7200, level = 12, kills = 1, loc = Vector(-5400, -4400, 256) },
			{ pid = 8, pos = 4, nw = 8000, level = 13, kills = 1, loc = Vector(-4600, -5000, 256) },
			{ pid = 9, pos = 5, nw = 6000, level = 11, kills = 1, loc = Vector(-5000, -5200, 256) },
		},
	})
	local farm = w.loadMode("mode_farm_generic.lua")
	local d = farm.GetDesire()
	AssertGe(d, 0.45, "Core with +27 kill lead and no active push MUST still get positive farm desire (got " .. tostring(d) .. ")")
end)

Test({
	id = "R15-PICKOFF-PRIORITY-SQUISHY-OVER-TANK",
	name = "R15: Pickoff assassin prioritizes squishy high-value target over tanky frontline bruiser at equal distance",
	source = "R15 / solo_pickoff.lua target archetype priority",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 1320, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 8500, level = 13, loc = Vector(3500, 4200, 128) },
			{ pid = 1, pos = 2, nw = 8200, level = 14, hpPct = 0.95, mpPct = 0.90, loc = Vector(0, 0, 128) },
			{ pid = 2, pos = 3, nw = 8000, level = 13, loc = Vector(3000, 3500, 128) },
			{ pid = 3, pos = 4, nw = 4800, level = 11, loc = Vector(2800, 3600, 128) },
			{ pid = 4, pos = 5, nw = 4500, level = 10, loc = Vector(3200, 3400, 128) },
		},
		enemies = {
			-- Equidistant (~2000u) isolated targets: pid 5 = tanky STR frontline (3200 maxHp), pid 6 = squishy AGI carry (1650 maxHp)
			{ pid = 5, pos = 3, nw = 8200, level = 14, hpPct = 0.90, maxHp = 3200, loc = Vector(-2000, 200, 128) },
			{ pid = 6, pos = 1, nw = 8600, level = 14, hpPct = 0.90, maxHp = 1650, loc = Vector(200, -2000, 128) },
			{ pid = 7, pos = 2, nw = 8000, level = 13, loc = Vector(-5500, -5200, 256) },
			{ pid = 8, pos = 4, nw = 4400, level = 10, loc = Vector(-5600, -5100, 256) },
			{ pid = 9, pos = 5, nw = 4200, level = 10, loc = Vector(-5400, -5300, 256) },
		},
	})
	w.enemies[1].GetPrimaryAttribute = function() return ATTRIBUTE_STRENGTH end
	w.enemies[2].GetPrimaryAttribute = function() return ATTRIBUTE_AGILITY end
	local origIsPick = w.Strategy.IsPickoffAssassinCore
	local origCross = w.Strategy.CanPickoffCrossRiver
	w.Strategy.IsPickoffAssassinCore = function(u) return u ~= nil and u:GetPlayerID() == 1 end
	w.Strategy.CanPickoffCrossRiver = function(u) return u ~= nil and u:GetPlayerID() == 1 end
	local ord = w.Strategy.GetSoloPickoffOrder(w.allies[2])
	w.Strategy.IsPickoffAssassinCore = origIsPick
	w.Strategy.CanPickoffCrossRiver = origCross
	AssertTrue(ord ~= nil and ord.active and ord.targetPid == 6,
		"Pickoff assassin MUST prefer squishy AGI carry (pid=6) over 3200HP STR tank (pid=5), got targetPid=" .. tostring(ord and ord.targetPid))
end)

Test({
	id = "R15-MID-RUNE-GANK-SIDELANE-OPPORTUNITY",
	name = "R15: Mid gank core near 2-min river rune with ult ready launches sidelane gank onto wounded enemy with ally nearby",
	source = "R15 / solo_pickoff.lua mid 2-min rune->sidelane gank loop",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_DIRE, time = 490, activeBotIdx = 2, -- 8:10 (2-min Power Rune window)
		allies = {
			{ pid = 0, pos = 1, nw = 3200, level = 7, loc = Vector(-5200, 5100, 128) },
			{ pid = 1, pos = 2, nw = 3400, level = 7, hpPct = 0.90, mpPct = 0.80, loc = Vector(-1500, 1100, 128) },
			{ pid = 2, pos = 3, nw = 3000, level = 6, loc = Vector(5600, -4800, 128) },
			{ pid = 3, pos = 4, nw = 1800, level = 5, loc = Vector(5400, -5000, 128) },
			{ pid = 4, pos = 5, nw = 1700, level = 5, loc = Vector(-5400, 5300, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 3100, level = 6, hpPct = 0.95, loc = Vector(5800, -5400, 128) },
			{ pid = 6, pos = 2, nw = 3300, level = 7, hpPct = 0.90, loc = Vector(-200, -200, 128) },
			{ pid = 7, pos = 3, nw = 2900, level = 6, hpPct = 0.55, loc = Vector(-4900, 4800, 128) }, -- wounded top-lane enemy!
			{ pid = 8, pos = 4, nw = 1800, level = 5, hpPct = 0.88, loc = Vector(-5000, 4900, 128) },
			{ pid = 9, pos = 5, nw = 1700, level = 5, hpPct = 0.90, loc = Vector(5900, -5300, 128) },
		},
	})
	local origMid = w.Strategy.IsMidGankTempoCore
	local origUlt = w.Strategy.HasReadyMidGankUlt
	w.Strategy.IsMidGankTempoCore = function(u) return u ~= nil and u:GetPlayerID() == 1 end
	w.Strategy.HasReadyMidGankUlt = function(u) return u ~= nil and u:GetPlayerID() == 1 end
	local ord = w.Strategy.GetSoloPickoffOrder(w.allies[2])
	w.Strategy.IsMidGankTempoCore = origMid
	w.Strategy.HasReadyMidGankUlt = origUlt
	AssertTrue(ord ~= nil and ord.active and ord.kind == "mid_rune_gank" and ord.targetPid == 7,
		"Mid gank core near top rune with ult ready MUST launch mid_rune_gank onto wounded top enemy pid=7 (got kind=" .. tostring(ord and ord.kind) .. " pid=" .. tostring(ord and ord.targetPid) .. ")")
end)

Test({
	id = "R15-POS3-BEHIND-NO-FOUNTAIN-FREEZE",
	name = "R15: Full-HP Pos 3 respawning in fountain while behind with no nearby camps catches safe own-half lane wave instead of freezing at 0.00",
	source = "R15 / farm_desire.lua Pos 3 behind safe lane-wave fallback",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2580, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 11200, level = 18, loc = Vector(400, -4700, 128) },
			{ pid = 1, pos = 2, nw = 10400, level = 18, loc = Vector(-600, 2200, 128) },
			{ pid = 2, pos = 3, nw = 12800, level = 19, hpPct = 1.0, loc = Vector(-6760, -6240, 256) }, -- respawned in Radiant fountain
			{ pid = 3, pos = 4, nw = 8900, level = 17, loc = Vector(-4000, 900, 128) },
			{ pid = 4, pos = 5, nw = 9100, level = 17, loc = Vector(-1200, -4700, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 16500, level = 22, loc = Vector(5200, 4800, 256) },
			{ pid = 6, pos = 2, nw = 19500, level = 24, loc = Vector(4800, 4600, 256) },
			{ pid = 7, pos = 3, nw = 10200, level = 17, loc = Vector(5400, 4400, 256) },
			{ pid = 8, pos = 4, nw = 12500, level = 18, loc = Vector(4600, 5000, 256) },
			{ pid = 9, pos = 5, nw = 11500, level = 18, loc = Vector(5000, 5200, 256) },
		},
		laneFrontLoc = {
			[TEAM_RADIANT] = {
				[LANE_TOP] = Vector(-6200, -1800, 128),
				[LANE_MID] = Vector(-3600, -3200, 128),
				[LANE_BOT] = Vector(-2000, -6100, 128),
			},
		},
	})
	-- Force empty neutral camps so Pos 3 must fall back to a safe own-half lane wave
	GetNeutralSpawners = function() return {} end
	local farm = w.loadMode("mode_farm_generic.lua")
	local d = farm.GetDesire()
	AssertGe(d, 0.55, "Full-HP Pos 3 in fountain while behind with no camps MUST fall back to safe own-half lane wave (got " .. tostring(d) .. ")")
end)

Test({
	id = "R15-PICKOFF-SWAP-POS3-INHERITS-FARM-NO-GANK",
	name = "R15: When Pos 2 is a pickoff core releasing jungle, Pos 3 dynamically inherits farm-core slot (effPos=2) while Pos 2 leads ganks (effPos=3)",
	source = "R15 / solo_pickoff.lua, control_zone.lua, gank_squad.lua dynamic macro role inheritance",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1500, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 9000,  level = 14, hpPct = 0.95, loc = Vector(2200, -4500, 128) },
			{ pid = 1, pos = 2, nw = 8500,  level = 14, hpPct = 0.95, loc = Vector(-600, 800, 128) },
			{ pid = 2, pos = 3, nw = 10500, level = 15, hpPct = 0.95, loc = Vector(-3400, -800, 128) },
			{ pid = 3, pos = 4, nw = 5200,  level = 12, hpPct = 0.95, loc = Vector(-500, 600, 128) },
			{ pid = 4, pos = 5, nw = 5000,  level = 12, hpPct = 0.95, loc = Vector(-400, 700, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 8800, level = 14, loc = Vector(5200, 4800, 256) },
			{ pid = 6, pos = 2, nw = 8600, level = 14, loc = Vector(4900, 4600, 256) },
			{ pid = 7, pos = 3, nw = 7600, level = 13, loc = Vector(5000, 4500, 256) },
			{ pid = 8, pos = 4, nw = 5100, level = 11, loc = Vector(4800, 4700, 256) },
			{ pid = 9, pos = 5, nw = 4800, level = 11, loc = Vector(5100, 4900, 256) },
		},
	})
	local origRel = w.Strategy.ShouldReleaseHalfMapJungle
	w.Strategy.ShouldReleaseHalfMapJungle = function(u) return u ~= nil and u:GetPlayerID() == 1 end
	local effP2 = w.Strategy.GetEffectiveMacroRole(w.allies[2])
	local effP3 = w.Strategy.GetEffectiveMacroRole(w.allies[3])
	local triPrefP3 = w.Strategy.GetCoreHalfSidePreference(w.allies[3], Vector(-3800, 100, 128))
	w.Strategy.ShouldReleaseHalfMapJungle = origRel
	AssertEq(effP2, 3, "Pickoff Pos 2 MUST shift into effPos=3 (gank leader)")
	AssertEq(effP3, 2, "Farming Pos 3 MUST inherit effPos=2 (vacated primary farm core)")
	AssertGe(triPrefP3, 1400, "Farming Pos 3 inheriting Pos 2 slot MUST get strong home-quadrant preference in our_triangle (got " .. tostring(triPrefP3) .. ")")
end)

Test({
	id = "R15-ANCIENT-CAMP-DPS-GATE",
	name = "R15: Low-attack-damage caster core prefers normal camp over magic-resistant Ancient camp, while high-DPS core prefers Ancient camp",
	source = "R15 / control_zone.lua PickControlZoneNeutralCamp physical Ancient-clearing gate",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1500, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 7200, level = 14, hpPct = 0.90, loc = Vector(800, -4500, 128) },
			{ pid = 1, pos = 2, nw = 9500, level = 15, hpPct = 0.95, loc = Vector(-3400, 400, 128) },
			{ pid = 2, pos = 3, nw = 8000, level = 14, hpPct = 0.90, loc = Vector(-4200, 2600, 128) },
			{ pid = 3, pos = 4, nw = 4800, level = 11, hpPct = 0.90, loc = Vector(-3000, 2000, 128) },
			{ pid = 4, pos = 5, nw = 4500, level = 11, hpPct = 0.90, loc = Vector(1600, -4000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 9200, level = 14, loc = Vector(5200, 4800, 256) },
			{ pid = 6, pos = 2, nw = 9000, level = 14, loc = Vector(4900, 4600, 256) },
			{ pid = 7, pos = 3, nw = 7500, level = 13, loc = Vector(5000, 4500, 256) },
			{ pid = 8, pos = 4, nw = 4800, level = 11, loc = Vector(4800, 4700, 256) },
			{ pid = 9, pos = 5, nw = 4500, level = 11, loc = Vector(5100, 4900, 256) },
		},
	})
	local camps = {
		{ cattr = { location = Vector(1200, -4400, 128), type = "ancient", team = TEAM_RADIANT } },
		{ cattr = { location = Vector(1350, -4600, 128), type = "large", team = TEAM_RADIANT } },
	}
	w.allies[1].GetAttackDamage = function() return 95 end
	local pickLow = w.Strategy.PickControlZoneNeutralCamp(w.allies[1], camps)
	AssertTrue(pickLow ~= nil and pickLow.cattr.type == "large",
		"Low-DPS caster core (95 atk, no farm kit) MUST pick normal large camp over magic-resistant Ancient camp (got " .. tostring(pickLow and pickLow.cattr.type) .. ")")
	w.allies[1].GetAttackDamage = function() return 185 end
	local pickHigh = w.Strategy.PickControlZoneNeutralCamp(w.allies[1], camps)
	AssertTrue(pickHigh ~= nil and pickHigh.cattr.type == "ancient",
		"High-DPS physical core (185 atk) MUST prefer own-side Ancient camp (got " .. tostring(pickHigh and pickHigh.cattr.type) .. ")")
end)
