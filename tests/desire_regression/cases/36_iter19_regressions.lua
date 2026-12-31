-- ============================================================================
-- Suite 36: Iteration-19 Neutral Regressions
-- Zero hero/ability/buff/item names — pure geometry/state-machine contracts.
-- ============================================================================

Test({
	id = "R19-BASE-DEFENSE-NO-1V5-OFF-HG-RETREAT-SUPPRESSION",
	name = "R19: Lone hero caught off High Ground (<4200u from Ancient) vs 5 enemies while T4s stand MUST get >=0.90 retreat (not capped to 0.30)",
	source = "R19 / retreat_desire.lua defendingOwnBase 1v5 off-HG anti-stagger fix",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2680, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 18000, level = 22, hpPct = 0.95, loc = Vector(2700, -4800, 128) },
			{ pid = 1, pos = 2, nw = 15000, level = 19, hpPct = 0.85, loc = Vector(-6468, -2474, 128) },
			{ pid = 2, pos = 3, nw = 11000, level = 17, hpPct = 0.95, loc = Vector(-6444, -4400, 256) },
			{ pid = 3, pos = 4, nw = 6000,  level = 15, hpPct = 0.95, loc = Vector(-6490, -4450, 256) },
			{ pid = 4, pos = 5, nw = 8500,  level = 16, hpPct = 0.95, loc = Vector(-6370, -4420, 256) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 24000, level = 22, hpPct = 1.0, loc = Vector(-6340, -2620, 128) },
			{ pid = 6, pos = 2, nw = 16000, level = 19, hpPct = 0.9, loc = Vector(-6480, -2800, 128) },
			{ pid = 7, pos = 3, nw = 14000, level = 18, hpPct = 1.0, loc = Vector(-6450, -3000, 128) },
			{ pid = 8, pos = 4, nw = 12000, level = 17, hpPct = 1.0, loc = Vector(-6316, -2726, 128) },
			{ pid = 9, pos = 5, nw = 10000, level = 17, hpPct = 1.0, loc = Vector(-6370, -2743, 128) },
		},
	})
	-- Radiant Ancient is at z=256 (height 256); bot at (-6468, -2474) is on low ground (height 128) facing 5 enemies alone!
	local origHeight = GetHeightLevel
	GetHeightLevel = function(loc)
		if loc ~= nil and loc.x < -4200 and loc.y < -3100 then return 256 end
		return 128
	end
	local dRet = w.loadMode("mode_retreat_generic.lua").GetDesire()
	GetHeightLevel = origHeight
	AssertGe(dRet, 0.90,
		"Lone hero caught 1v5 off High Ground while T4s still stand MUST get >=0.90 retreat desire (got " .. tostring(dRet) .. ")")
end)

Test({
	id = "R19-BASE-DEFENSE-GROUPED-ON-HG-STILL-STANDS",
	name = "R19: 4 healthy defenders grouped ON own High Ground plateau vs 4 siegers STILL suppress premature retreat (<=0.35)",
	source = "R19 / retreat_desire.lua grouped HG stand-and-fight preservation",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 2500, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 18000, level = 22, hpPct = 0.70, loc = Vector(-6450, -3800, 256) },
			{ pid = 1, pos = 2, nw = 16000, level = 20, hpPct = 0.55, loc = Vector(-6500, -3700, 256) },
			{ pid = 2, pos = 3, nw = 14000, level = 19, hpPct = 0.65, loc = Vector(-6400, -3750, 256) },
			{ pid = 3, pos = 4, nw = 10000, level = 17, hpPct = 0.60, loc = Vector(-6520, -3850, 256) },
			{ pid = 4, pos = 5, nw = 9000,  level = 16, hpPct = 0.85, loc = Vector(3000, -4500, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 18000, level = 21, hpPct = 0.80, loc = Vector(-6460, -3350, 256) },
			{ pid = 6, pos = 2, nw = 15000, level = 19, hpPct = 0.80, loc = Vector(-6480, -3320, 256) },
			{ pid = 7, pos = 3, nw = 13000, level = 18, hpPct = 0.80, loc = Vector(-6420, -3300, 256) },
			{ pid = 8, pos = 4, nw = 10000, level = 17, hpPct = 0.80, loc = Vector(-6400, -3280, 256) },
			{ pid = 9, pos = 5, nw = 9000,  level = 16, hpPct = 0.90, loc = Vector(4000, 4000, 128) },
		},
	})
	local origHeight = GetHeightLevel
	GetHeightLevel = function(loc)
		if loc ~= nil and loc.x < -4200 and loc.y < -3100 then return 256 end
		return 128
	end
	local dRet = w.loadMode("mode_retreat_generic.lua").GetDesire()
	GetHeightLevel = origHeight
	AssertLe(dRet, 0.35,
		"4 healthy defenders grouped ON own High Ground plateau vs 4 siegers MUST keep retreat suppressed <=0.35 (got " .. tostring(dRet) .. ")")
end)
