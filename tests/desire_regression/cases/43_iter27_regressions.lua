-- Suite 43: Iter-27 systemic regressions (never wipe planned skillList when a transformed hero's spells temporarily return nil)

Test({
	id = "R27-TEMP-MISSING-ABILITY-PRESERVES-SKILL-LIST",
	name = "R27: When a hero temporarily loses access to base spells (e.g. shapeshift/transform returning nil from GetAbilityByName), SelectNextUpgradableSkill MUST preserve every planned skill entry and resume leveling once restored",
	source = "R27 / aba_skill.lua",
}, function()
	local w = BuildWorld({ myTeam = TEAM_RADIANT, time = 10 * 60, activeBotIdx = 2 })
	local Skill = require(GetScriptDirectory() .. '/FunLib/aba_skill')
	local bot = w.allies[2]

	local transformed = true
	local abMap = {
		skill_a = { _lv = 3, _max = 4, _ult = false, _req = 7 },
		skill_b = { _lv = 1, _max = 4, _ult = false, _req = 1 },
		skill_c = { _lv = 1, _max = 4, _ult = false, _req = 1 },
		skill_u = { _lv = 1, _max = 3, _ult = true,  _req = 12 },
	}
	bot.GetAbilityByName = function(_, nm)
		if transformed then return nil end
		local st = abMap[nm]
		if st == nil then return nil end
		return {
			GetLevel = function() return st._lv end,
			GetMaxLevel = function() return st._max end,
			IsHidden = function() return false end,
			IsUltimate = function() return st._ult end,
			GetHeroLevelRequiredToUpgrade = function() return st._req end,
			CanAbilityBeUpgraded = function() return st._lv < st._max end,
		}
	end

	local plan = { "skill_c", "skill_a", "skill_b", "skill_b", "skill_u", "skill_b", "skill_c", "skill_c", "skill_u" }
	-- Tick while transformed (all GetAbilityByName return nil): must return nil AND keep all 9 entries intact!
	local idx1, nm1 = Skill.SelectNextUpgradableSkill(bot, bot:GetUnitName(), 7, plan)
	AssertEq(idx1, nil, "While transformed (all base spells nil), SelectNextUpgradableSkill must defer leveling")
	AssertEq(nm1, nil, "Deferred leveling must return nil skill name")
	AssertEq(#plan, 9, "Transformed tick MUST NOT delete planned skills from skillList!")

	-- Restore normal form at Lv7: must immediately pick Entry #1 ("skill_c")!
	transformed = false
	local idx2, nm2 = Skill.SelectNextUpgradableSkill(bot, bot:GetUnitName(), 7, plan)
	AssertEq(idx2, 1, "Once restored to normal form, must immediately resume leveling Entry #1")
	AssertEq(nm2, "skill_c", "Must resolve Entry #1 skill_c cleanly")
end)

Test({
	id = "R27-DUAL-CORE-HG-SPLIT-AND-IMMEDIATE-RELEASE",
	name = "R27: During unengaged enemy 5-man T3 standoff, BOTH TP-ready Pos 1 & Pos 2 push opposite lanes while Pos 3/4/5 hold HG; enemy TP defense or 5-man HG breach immediately releases them to TP home",
	source = "R27 / organic_macro.lua + tower_defense.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 28 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 10500, level = 15, hpPct = 1.0, canTP = true, loc = Vector(3200, -5800, 128) },
			{ pid = 1, pos = 2, nw = 9800,  level = 15, hpPct = 1.0, canTP = true, loc = Vector(-5600, 3200, 128) },
			{ pid = 2, pos = 3, nw = 8500,  level = 14, hpPct = 1.0, canTP = true, loc = Vector(-4700, -4200, 384) },
			{ pid = 3, pos = 4, nw = 5500,  level = 12, hpPct = 1.0, canTP = true, loc = Vector(-4800, -4300, 384) },
			{ pid = 4, pos = 5, nw = 5200,  level = 12, hpPct = 1.0, canTP = true, loc = Vector(-4900, -4400, 384) },
		},
		enemies = {
			-- 5 enemies posturing outside Radiant Mid T3 (-4641, -4141) at ~1350u distance (not forcing HG yet)
			{ pid = 5, pos = 1, nw = 13500, level = 17, loc = Vector(-3650, -3200, 128) },
			{ pid = 6, pos = 2, nw = 12800, level = 17, loc = Vector(-3550, -3100, 128) },
			{ pid = 7, pos = 3, nw = 10500, level = 15, loc = Vector(-3700, -3250, 128) },
			{ pid = 8, pos = 4, nw = 7800,  level = 14, loc = Vector(-3600, -3150, 128) },
			{ pid = 9, pos = 5, nw = 7200,  level = 14, loc = Vector(-3500, -3050, 128) },
		},
		deadTowers = { [TEAM_RADIANT] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_TOP_2] = true, [TOWER_MID_2] = true, [TOWER_BOT_2] = true } },
	})
	w.Strategy.UpdateTracker()
	local ex1 = w.Strategy.GetHGThreatLaneCorePids(LANE_MID)
	AssertTrue(ex1[0] == true and ex1[1] == true,
		"During unengaged Mid T3 standoff, BOTH TP-ready Pos 1 & Pos 2 outside must be exempted to push Bot & Top")

	-- Trigger C: Enemy TPs back to Bot to answer Pos 1 -> Pos 1 releases immediately while Pos 2 stays exempted!
	local tps = GetIncomingTeleports()
	tps[1] = { playerid = 5, location = Vector(3400, -5600, 128), time_remaining = 2.0 }
	local ex2 = w.Strategy.GetHGThreatLaneCorePids(LANE_MID)
	AssertFalse(ex2[0] == true, "When enemy TPs to defend Pos 1's threat lane, Pos 1 MUST release immediately to TP home")
	AssertTrue(ex2[1] == true, "Unanswered Pos 2 on opposite Top lane must stay pushing")

	-- Trigger B: >=3 enemies climb PAST Mid T3 onto our High Ground plateau -> BOTH Pos 1 & Pos 2 release for 5v5 HG fight!
	tps[1] = nil
	for i = 1, 4 do w.enemies[i]._loc = Vector(-4750 - i * 40, -4250 - i * 30, 384) end
	w.State.lastTrackerUpdate = -100
	local ex3 = w.Strategy.GetHGThreatLaneCorePids(LANE_MID)
	AssertFalse(ex3[0] == true or ex3[1] == true,
		"When >=3 enemies climb past T3 onto High Ground, BOTH TP-ready cores MUST release immediately for 5v5 HG defense")
end)

Test({
	id = "R27-GANK-INVADE-HUNTS-SOLO-CARRY-NO-POS2-FORCED-ROAM",
	name = "R27: Enemy-jungle gank invasion targets solo farming enemy carry's camp (never blacklists solo cores), and a behind 3-man Pos 3/4/5 squad with solid CC does NOT unconditionally force Pos 2 off farm",
	source = "R27 / gank_squad.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 24 * 60, activeBotIdx = 3,
		allies = {
			{ pid = 0, pos = 1, nw = 9000, level = 14, hpPct = 1.0, loc = Vector(1500, -5000, 128) },
			{ pid = 1, pos = 2, nw = 8200, level = 14, hpPct = 1.0, loc = Vector(-4200, -1500, 128) },
			{ pid = 2, pos = 3, nw = 7600, level = 13, hpPct = 1.0, stunDur = 2.5, loc = Vector(-1800, 1800, 128) },
			{ pid = 3, pos = 4, nw = 5400, level = 11, hpPct = 1.0, stunDur = 2.0, loc = Vector(-1600, 1900, 128) },
			{ pid = 4, pos = 5, nw = 5200, level = 11, hpPct = 1.0, stunDur = 2.0, loc = Vector(-1700, 1700, 128) },
		},
		enemies = {
			-- Top-NW carry farming alone in enemy jungle camp area (-850, 4400) while team is elsewhere
			{ pid = 5, pos = 1, nw = 10200, level = 14, hpPct = 0.72, loc = Vector(-850, 4400, 128) },
			{ pid = 6, pos = 2, nw = 9600,  level = 14, loc = Vector(5200, -1200, 128) },
			{ pid = 7, pos = 3, nw = 8500,  level = 13, loc = Vector(5400, -1400, 128) },
			{ pid = 8, pos = 4, nw = 6400,  level = 12, loc = Vector(5300, -1100, 128) },
			{ pid = 9, pos = 5, nw = 6000,  level = 12, loc = Vector(5100, -1300, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true } },
	})
	w.Strategy.UpdateTracker()
	local orderP3 = w.Strategy.GetBotGankOrder(w.allies[3])
	local orderP2 = w.Strategy.GetBotGankOrder(w.allies[2])
	AssertTrue(orderP3 ~= nil and orderP3.active and orderP3.kind == "hunt_hero",
		string.format("3-man Pos 3/4/5 squad must actively hunt isolated farming carry even at -5k deficit (got active=%s, kind=%s)",
			tostring(orderP3 and orderP3.active), tostring(orderP3 and orderP3.kind)))
	AssertFalse(orderP2 ~= nil and orderP2.active,
		"When Pos 3/4/5 squad already beats the isolated target, Pos 2 MUST stay free to farm instead of forced 4-man roam")
end)
