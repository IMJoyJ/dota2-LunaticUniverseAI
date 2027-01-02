-- Suite 63: Iter-50 regressions (I-16 HG T2 bypass requires >=+2 man advantage instead of 4v3 suicide climb)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R48-I16-HG-BYPASS-REQUIRES-PLUS2-MAN-ADVANTAGE",
	name = "Iter50: With >=2 enemy outer T2 towers still alive and 2 enemies dead, a 4v3 squad (our #1 core dead, only +1 man advantage) standing outside enemy Mid T3 MUST still be blocked from climbing HG (blockedByT2Rule=true), whereas a full 5v3 squad (+2 man advantage) on-site IS allowed",
	source = "Iter50 / strategy/push_campaign.lua (EvaluateHighGroundPush I-16 aliveAllies >= aliveEnemies + 2)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 44 * 60 + 10,
		allies = {
			{ pid = 0, pos = 1, nw = 20700, level = 24, alive = true,  loc = Vector(2717, 2307, 128) },
			{ pid = 1, pos = 2, nw = 21600, level = 25, alive = false, reviveTime = 71, loc = Vector(1431, 1277, 128) },
			{ pid = 2, pos = 3, nw = 14400, level = 20, alive = true,  loc = Vector(2542, 2256, 128) },
			{ pid = 3, pos = 4, nw = 10700, level = 21, alive = true,  loc = Vector(2659, 2303, 128) },
			{ pid = 4, pos = 5, nw = 10600, level = 20, alive = true,  loc = Vector(2735, 2231, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 22900, level = 25, alive = true,  loc = Vector(6800, 5688, 128) },
			{ pid = 6, pos = 2, nw = 15300, level = 18, alive = false, reviveTime = 35, loc = Vector(1973, 1607, 128) },
			{ pid = 7, pos = 3, nw = 12800, level = 19, alive = true,  loc = Vector(-3276, 1455, 128) },
			{ pid = 8, pos = 4, nw = 11400, level = 15, alive = true,  loc = Vector(4007, 3757, 128) },
			{ pid = 9, pos = 5, nw = 11000, level = 16, alive = false, reviveTime = 20, loc = Vector(2096, 1363, 128) },
		},
		deadTowers = { [TEAM_DIRE] = { [TOWER_TOP_1] = true, [TOWER_MID_1] = true, [TOWER_BOT_1] = true, [TOWER_MID_2] = true } },
	})
	local hg4v3 = w.Strategy.EvaluateHighGroundPush()
	AssertFalse(hg4v3.allowed, "4v3 with 2 enemy T2s still alive & our #1 core dead MUST NOT bypass I-16 to climb Mid T3")
	AssertTrue(hg4v3.blockedByT2Rule, "4v3 with 2 enemy T2s alive MUST set blockedByT2Rule=true")

	-- Revive Pos 2 so we have a true 5v3 (+2 man advantage) on-site at Mid T3 -> allowed!
	WORLD.time = 44 * 60 + 12
	w.allies[2]._alive = true
	w.allies[2]._loc = Vector(2600, 2200, 128)
	w.Strategy.UpdateTracker()
	local hg5v3 = w.Strategy.EvaluateHighGroundPush()
	AssertTrue(hg5v3.allowed, "5v3 (+2 man advantage) on-site with +25k live lead MUST be allowed to bypass T2 rule and climb HG")
end)
