-- ============================================================================
-- Suite 37: Iteration-20 Neutral Regressions
-- Zero hero/ability/buff/item names — pure skill-sync & level-up invariants.
-- ============================================================================

local function makeMockSpell(name, lv, maxLv, reqLv, canUp, isUlt, hidden)
	return {
		GetName = function() return name end,
		GetLevel = function() return lv end,
		GetMaxLevel = function() return maxLv end,
		GetHeroLevelRequiredToUpgrade = function() return reqLv end,
		CanAbilityBeUpgraded = function() return canUp end,
		IsUltimate = function() return isUlt == true end,
		IsHidden = function() return hidden == true end,
		IsTalent = function() return false end,
	}
end

Test({
	id = "R20-PREGAME-LV1-ZERO-PTS-PRESERVES-FIRST-SKILL",
	name = "R20: At PRE_GAME (Lv1, availPts=0 before horn), SyncSkillListToHeroState MUST keep Entry #1 intact",
	source = "R20 / aba_skill.lua SyncSkillListToHeroState PRE_GAME Entry #1 preservation",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = -65, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-6600, -6300, 256) },
			{ pid = 1, pos = 2, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-6600, -6300, 256) },
			{ pid = 2, pos = 3, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-6600, -6300, 256) },
			{ pid = 3, pos = 4, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-6600, -6300, 256) },
			{ pid = 4, pos = 5, nw = 600, level = 1, hpPct = 1.0, loc = Vector(-6600, -6300, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 600, level = 1, hpPct = 1.0, loc = Vector(6600, 6300, 256) },
			{ pid = 6, pos = 2, nw = 600, level = 1, hpPct = 1.0, loc = Vector(6600, 6300, 256) },
			{ pid = 7, pos = 3, nw = 600, level = 1, hpPct = 1.0, loc = Vector(6600, 6300, 256) },
			{ pid = 8, pos = 4, nw = 600, level = 1, hpPct = 1.0, loc = Vector(6600, 6300, 256) },
			{ pid = 9, pos = 5, nw = 600, level = 1, hpPct = 1.0, loc = Vector(6600, 6300, 256) },
		},
	})
	local spells = {
		slot_e = makeMockSpell("slot_e", 0, 4, 1, true, false, false),
		slot_q = makeMockSpell("slot_q", 0, 4, 1, true, false, false),
		slot_w = makeMockSpell("slot_w", 0, 4, 1, true, false, false),
		slot_r = makeMockSpell("slot_r", 0, 3, 6, false, true, false),
	}
	local mockBot = {
		GetLevel = function() return 1 end,
		GetAbilityPoints = function() return 0 end,
		GetUnitName = function() return "mock_unit" end,
		GetAbilityByName = function(_, n) return spells[n] end,
		GetAbilityInSlot = function() return nil end,
	}
	local plan = { "slot_e", "slot_q", "slot_q", "slot_w", "slot_q", "slot_r" }
	local synced = w.J.Skill.SyncSkillListToHeroState(mockBot, plan)
	AssertEq(#synced, #plan, "PRE_GAME Lv1 availPts=0 MUST keep all " .. tostring(#plan) .. " entries (got " .. tostring(#synced) .. ")")
	AssertEq(synced[1], "slot_e", "PRE_GAME Entry #1 MUST remain 'slot_e' (got " .. tostring(synced[1]) .. ")")
end)

Test({
	id = "R20-MIDGAME-RELOAD-IGNORES-AUTO-ATTR-POINTS",
	name = "R20: Mid-game reload at Lv22 (7 auto-leveled attribute points outside plan) MUST preserve all unlearned skills and talents",
	source = "R20 / aba_skill.lua SyncSkillListToHeroState exact per-skill credit",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1800, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 15000, level = 22, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 1, pos = 2, nw = 15000, level = 22, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 2, pos = 3, nw = 12000, level = 20, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 3, pos = 4, nw = 8000,  level = 18, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 4, pos = 5, nw = 7000,  level = 17, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 15000, level = 22, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 6, pos = 2, nw = 15000, level = 22, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 7, pos = 3, nw = 12000, level = 20, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 8, pos = 4, nw = 8000,  level = 18, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 9, pos = 5, nw = 7000,  level = 17, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
		},
	})
	-- Hero is Lv22 with 14 skills + 1 tier10 + 7 auto-attributes = 22 spent, 0 availPts,
	-- still missing 1 point of slot_e + tier15 + tier20 + tier25!
	local spells = {
		slot_q = makeMockSpell("slot_q", 4, 4, 7, false, false, false),
		slot_w = makeMockSpell("slot_w", 4, 4, 7, false, false, false),
		slot_e = makeMockSpell("slot_e", 3, 4, 7, true,  false, false),
		slot_r = makeMockSpell("slot_r", 3, 3, 18, false, true, false),
		tier10 = makeMockSpell("tier10", 1, 1, 10, false, false, false),
		tier15 = makeMockSpell("tier15", 0, 1, 15, true,  false, false),
		tier20 = makeMockSpell("tier20", 0, 1, 20, true,  false, false),
		tier25 = makeMockSpell("tier25", 0, 1, 25, false, false, false),
	}
	local mockBot = {
		GetLevel = function() return 22 end,
		GetAbilityPoints = function() return 0 end,
		GetUnitName = function() return "mock_unit" end,
		GetAbilityByName = function(_, n) return spells[n] end,
		GetAbilityInSlot = function() return nil end,
	}
	local plan = {
		"slot_e", "slot_q", "slot_q", "slot_w", "slot_q", "slot_r", "slot_q", "slot_w", "slot_w",
		"tier10",
		"slot_w", "slot_r", "slot_e", "slot_e",
		"tier15",
		"slot_e", "slot_r",
		"tier20", "tier25",
	}
	local synced = w.J.Skill.SyncSkillListToHeroState(mockBot, plan)
	AssertEq(#synced, 4, "Lv22 reload MUST keep exact 4 unlearned entries (got " .. tostring(#synced) .. ")")
	AssertEq(synced[1], "tier15", "First remaining entry MUST be tier15 (got " .. tostring(synced[1]) .. ")")
	AssertEq(synced[2], "slot_e", "Second remaining entry MUST be 4th slot_e (got " .. tostring(synced[2]) .. ")")
	AssertEq(synced[3], "tier20", "Third remaining entry MUST be tier20 (got " .. tostring(synced[3]) .. ")")
	AssertEq(synced[4], "tier25", "Fourth remaining entry MUST be tier25 (got " .. tostring(synced[4]) .. ")")
end)

Test({
	id = "R20-LOCKED-TIER-TALENT-NOT-DELETED-AND-SCANS-FORWARD",
	name = "R20: Level-gated head entry (CanAbilityBeUpgraded=false despite reqLv<=botLevel) MUST NOT be deleted; scans forward and preserves it until unlocked",
	source = "R20 / aba_skill.lua SelectNextUpgradableSkill non-destructive forward scan",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 1200, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 1, pos = 2, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 2, pos = 3, nw = 8000, level = 13, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 3, pos = 4, nw = 5000, level = 11, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
			{ pid = 4, pos = 5, nw = 4500, level = 10, hpPct = 1.0, loc = Vector(-2000, -2000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 6, pos = 2, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 7, pos = 3, nw = 8000, level = 13, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 8, pos = 4, nw = 5000, level = 11, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
			{ pid = 9, pos = 5, nw = 4500, level = 10, hpPct = 1.0, loc = Vector(2000, 2000, 128) },
		},
	})
	-- Simulate Lv14 where tier15 reports reqLv=10 but CanAbilityBeUpgraded()=false
	local spells = {
		tier15 = makeMockSpell("tier15", 0, 1, 10, false, false, false),
		slot_e = makeMockSpell("slot_e", 3, 4, 7,  true,  false, false),
		slot_r = makeMockSpell("slot_r", 2, 3, 18, false, true,  false),
	}
	local mockBot = {
		GetAbilityByName = function(_, n) return spells[n] end,
	}
	local queue = { "tier15", "slot_e", "slot_r" }
	local idx, name = w.J.Skill.SelectNextUpgradableSkill(mockBot, "mock_unit", 14, queue)
	AssertEq(idx, 2, "Must select index 2 ('slot_e') while index 1 ('tier15') is locked (got idx=" .. tostring(idx) .. ")")
	AssertEq(name, "slot_e", "Must pick 'slot_e' (got " .. tostring(name) .. ")")
	table.remove(queue, idx)
	AssertEq(queue[1], "tier15", "Locked 'tier15' MUST remain intact at queue[1] instead of being deleted (got " .. tostring(queue[1]) .. ")")

	-- Now at Lv18, proactive ultimate priority MUST pick slot_r ahead of tier15!
	spells.tier15 = makeMockSpell("tier15", 0, 1, 10, true, false, false)
	spells.slot_r = makeMockSpell("slot_r", 2, 3, 18, true, true,  false)
	local idx18, name18 = w.J.Skill.SelectNextUpgradableSkill(mockBot, "mock_unit", 18, queue)
	AssertEq(name18, "slot_r", "At Lv18, proactive ultimate priority MUST pick 'slot_r' ahead of 'tier15' (got " .. tostring(name18) .. ")")
	table.remove(queue, idx18)

	-- Finally at Lv23, preserved tier15 is still at queue[1] and selected immediately!
	local idx23, name23 = w.J.Skill.SelectNextUpgradableSkill(mockBot, "mock_unit", 23, queue)
	AssertEq(idx23, 1, "At Lv23, preserved 'tier15' MUST be at queue[1]")
	AssertEq(name23, "tier15", "At Lv23, preserved 'tier15' MUST be selected (got " .. tostring(name23) .. ")")
end)
