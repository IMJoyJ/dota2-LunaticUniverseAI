-- Suite 67: Iter-54 regressions (melee solo 1v2 <56% HP outside own T1 firing arc safety)
-- All tests strictly hero/ability/buff/item-neutral.

Test({
	id = "R52-MELEE-SOLO-1V2-HALF-HP-NO-OUTSIDE-T1-ARC-BAIT-CS",
	name = "Iter54: A 49% HP melee (150-range) solo 1v2 core MUST NOT walk 916u outside own T1 (beyond 650u tower firing arc) into <=660u of 2 healthy enemy heroes for a bait creep (desire < 0.80), yet CAN CS once the wave crashes within <=550u under own T1",
	source = "Iter54 / laning/native_laning.lua (melee solo 1v2 <56% HP >650u outside own T1 guard)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local outsideCreepLoc = Vector(5666, -5640, 128) -- 918u outside Rad Bot T1!
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 6 * 60 + 45, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2075, level = 5, maxHp = 1150, hpPct = 0.49, atkRange = 150, atkDmg = 72, loc = Vector(5376, -5713, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2000, level = 6, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1900, level = 5, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 4, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1600, level = 4, activeMode = BOT_MODE_FARM, loc = Vector(4517, -5285, 128) }, -- pulling Small Camp 960u behind trees!
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2100, level = 4, maxHp = 1070, hpPct = 1.00, atkRange = 150, loc = Vector(5875, -5449, 128) }, -- 283u from outsideCreepLoc
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1600, level = 4, maxHp = 720,  hpPct = 0.89, atkRange = 630, loc = Vector(6150, -5200, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = outsideCreepLoc }, [TEAM_DIRE] = { [LANE_BOT] = outsideCreepLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.34 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = outsideCreepLoc, hp = 45, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	local desOut = NL.GetDesire(w.allies[1], st)
	AssertLt(desOut or 0, 0.80, string.format("49%% HP melee solo 1v2 core MUST NOT step 918u outside T1 into 2 healthy enemies (got %.2f)", desOut or 0))
	-- Once wave crashes safely under own T1 (<=550u from T1), same 49% HP melee core CAN still last-hit safely!
	WORLD.laneCreeps[1]._loc = Vector(5200, -6050, 128) -- 317u from Rad Bot T1
	w.allies[1]._loc = Vector(5060, -6100, 128)
	local desIn = NL.GetDesire(w.allies[1], NL.CreateState())
	AssertGe(desIn or 0, 0.84, string.format("Same 49%% HP melee core MUST still last-hit creep crashing safely at 317u under own T1 (got %.2f)", desIn or 0))
end)

Test({
	id = "R52-LOW-HP-SOLO-SIDELANE-CORE-NO-DEEP-MARCH-WHILE-SUPPORT-STACKS",
	name = "Iter54: When a 41% HP melee solo sidelane core (Pos 5 stacking Small Camp) has allied creeps pushing deep toward enemy T1 (frontAmt=0.62) with enemies alive in Fog, anchor MUST stay on safe half (amt<=0.44) instead of marching 2200u out to die",
	source = "Iter54 / laning/native_laning.lua (solo low-HP sidelane core frontAmt<=0.40 clamp)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local deepFront = GetLocationAlongLane(LANE_BOT, 0.62)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 8 * 60 + 35, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 2170, level = 5, maxHp = 1230, hpPct = 0.41, atkRange = 150, atkDmg = 74, loc = Vector(5300, -5800, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 2100, level = 7, loc = Vector(-300, -300, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 2400, level = 6, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1500, level = 5, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1600, level = 5, activeMode = BOT_MODE_FARM, loc = Vector(4477, -5070, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, lane = LANE_TOP, nw = 2600, level = 6, loc = Vector(-5400, 4500, 128) },
			{ pid = 6, pos = 2, lane = LANE_MID, nw = 3200, level = 7, loc = Vector(400, 400, 128) },
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 2400, level = 5, loc = Vector(6312, -3205, 128) }, -- >1600u ahead
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1800, level = 5, loc = Vector(6780, -2812, 128) },
			{ pid = 9, pos = 5, lane = LANE_TOP, nw = 1600, level = 5, loc = Vector(-5200, 4700, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = deepFront }, [TEAM_DIRE] = { [LANE_BOT] = deepFront } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.62 } },
		laneCreeps = {},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local st = NL.CreateState()
	NL.Think(w.allies[1], st)
	AssertTrue(st.lastAnchorLoc ~= nil, "native_laning must compute lastAnchorLoc")
	local ancAmt = GetAmountAlongLane(LANE_BOT, st.lastAnchorLoc).amount
	AssertLe(ancAmt, 0.44, string.format("41%% HP melee solo sidelane core MUST stay on safe half (amt<=0.44) when wave pushes deep (got amt=%.2f)", ancAmt))
end)

Test({
	id = "R52-HEALER-LEFTOVER-600HP-CLEANED-BY-HEALTHY-POS5",
	name = "Iter54: When a healthy (>=65% HP) Safelane Pos 5 spots 2 injured healer-camp leftovers (597 total HP <= 650) at :15, she MUST arm pull_farm (>=0.90) to clear the camp instead of deadlocking unstackable healer leftovers for 3 minutes",
	source = "Iter54 / aba_stack_pull.lua (healer-camp 650 HP leftover cleanup)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 4 * 60 + 15.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1600, level = 4, hpPct = 0.85, loc = Vector(5800, -5100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1700, level = 5, hpPct = 0.85, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1600, level = 4, hpPct = 0.90, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 1100, level = 3, hpPct = 0.90, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 1100, level = 3, hpPct = 0.78, atkRange = 150, loc = Vector(smallLoc.x + 280, smallLoc.y - 120, 136) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(5800, -5100, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(5850, -5050, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.40 } },
		neutralCreeps = {
			{ loc = smallLoc, hp = 313, maxHp = 450, isHealerNeutral = true },
			{ loc = Vector(smallLoc.x + 25, smallLoc.y, 136), hp = 284, maxHp = 500 },
		},
	})
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local des, reason = SP.GetDesire(w.allies[5])
	AssertGe(des or 0, 0.90, string.format("Healthy Pos 5 spotting 2 injured healer-camp leftovers (597 HP) at :15 MUST arm pull_farm >=0.90 (got des=%.2f reason=%s)", des or 0, tostring(reason)))
end)

Test({
	id = "R52-DEEP-LANE-CHASE-LV1-BLOCKS-HEALTHY-TARGET-EVEN-2V1-VISIBLE",
	name = "Iter54: During Lv1-5 laning, a duo MUST NOT chase a healthy (62% HP) enemy within 1300u of enemy T1 (>=2600u from own T1) even if the 2nd enemy stepped into Fog (desire=0)",
	source = "Iter54 / attack/native_attack.lua (deepLaneChase tHpL<0.45 guard on localAllies>#enemies)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local dirBotT1 = Vector(6208, -1664, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 85, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 850, level = 2, maxHp = 860, hpPct = 0.85, atkRange = 150, loc = Vector(6100, -3100, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 850, level = 2, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 850, level = 2, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 750, level = 1, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 750, level = 2, maxHp = 750, hpPct = 0.85, atkRange = 150, loc = Vector(6050, -3200, 128) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 820, level = 2, maxHp = 820, hpPct = 0.62, atkRange = 150, loc = Vector(6350, -2800, 128) }, -- 1145u from dirBotT1, 3643u from radBotT1!
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	WORLD.towers[TEAM_DIRE][TOWER_BOT_1]._loc = dirBotT1
	local NA = require(GetScriptDirectory() .. "/FunLib/attack/native_attack")
	local des = NA.GetDesire(w.allies[1], NA.CreateState())
	AssertEq(des or 0, 0, string.format("Lv2 duo MUST NOT chase a 62%% HP enemy 1145u from enemy T1 (got %.2f)", des or 0))
end)

Test({
	id = "R52-PULL-FARM-KEEPS-FARMING-WHEN-CORE-SAFE-UNDER-OWN-T1",
	name = "Iter54: During Pos 5 pull_farm with pulled allied creeps fighting stacked neutrals, Pos 5 MUST stay in pull_farm (>=0.90) when Pos 1 is 36% HP safely under own T1, and a 150u melee Pos 5 near a low-HP neutral MUST hold within <=175u (not back off 215u+)",
	source = "Iter54 / aba_stack_pull.lua (pull_farm T1 coreDying threshold 0.28 & melee holdNear <=155u)",
}, function()
	local smallLoc = Vector(3978.5, -5026.5, 136.0)
	local radBotT1 = Vector(4896, -6140, 128)
	local neutLoc = Vector(smallLoc.x + 25, smallLoc.y - 25, 136)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 20.0, activeBotIdx = 5,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, maxHp = 970, hpPct = 0.36, atkRange = 150, loc = Vector(4820, -6120, 128) }, -- 78u from Rad Bot T1!
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, maxHp = 750, hpPct = 0.72, atkRange = 150, atkDmg = 55, loc = Vector(neutLoc.x + 95, neutLoc.y - 95, 136) },
		},
		enemies = {
			{ pid = 7, pos = 3, lane = LANE_BOT, nw = 1200, level = 3, loc = Vector(5360, -6050, 128) }, -- 545u outside T1 poke (not diving <480u)
			{ pid = 8, pos = 4, lane = LANE_BOT, nw = 1100, level = 3, loc = Vector(5500, -5900, 128) },
		},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = Vector(4950, -6120, 128) }, [TEAM_DIRE] = { [LANE_BOT] = Vector(4950, -6120, 128) } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.24 } },
		neutralCreeps = {
			{ loc = neutLoc, hp = 155, maxHp = 400 },
			{ loc = Vector(smallLoc.x - 20, smallLoc.y, 136), hp = 360, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 20, smallLoc.y + 15, 136), hp = 380, maxHp = 500 },
			{ loc = Vector(smallLoc.x - 10, smallLoc.y - 20, 136), hp = 420, maxHp = 500 },
			{ loc = Vector(smallLoc.x + 10, smallLoc.y + 30, 136), hp = 400, maxHp = 400 },
		},
		laneCreeps = {
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 40, smallLoc.y - 40, 136), hp = 450, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
			{ team = TEAM_RADIANT, loc = Vector(smallLoc.x + 55, smallLoc.y - 50, 136), hp = 460, maxHp = 550, name = "npc_dota_creep_goodguys_melee" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	w.allies[1].WasRecentlyDamagedByAnyHero = function() return true end
	local SP = require(GetScriptDirectory() .. "/FunLib/aba_stack_pull")
	local savedCreeps = WORLD.laneCreeps
	WORLD.laneCreeps = {}
	SP.GetDesire(w.allies[5]); SP.Think(w.allies[5]) -- approach -> aggro
	WORLD.time = 3 * 60 + 21.0
	w.allies[5].WasRecentlyDamagedByCreep = function() return true end
	SP.Think(w.allies[5]) -- aggro -> pull_out
	WORLD.laneCreeps = savedCreeps
	WORLD.laneCreeps[1]._attackTarget = WORLD.neutralCreeps[1]
	WORLD.time = 3 * 60 + 23.0
	SP.Think(w.allies[5]) -- pull_out -> pull_farm
	WORLD.time = 3 * 60 + 24.0
	local desKeep = SP.GetDesire(w.allies[5])
	AssertGe(desKeep or 0, 0.90, string.format("Pos 5 in pull_farm MUST stay >=0.90 when 36%% HP Pos 1 is safely under own T1 (got %.2f)", desKeep or 0))
	-- Melee Pos 5 taking creep aggro near 155-HP low neutral MUST hold close (<=175u) to secure last-hit instead of fleeing 215u+ away!
	local moveDest = nil
	w.allies[5].Action_MoveToLocation = function(_, pt) moveDest = pt end
	SP.Think(w.allies[5])
	if moveDest ~= nil then
		local dHold = math.sqrt((moveDest.x - neutLoc.x) ^ 2 + (moveDest.y - neutLoc.y) ^ 2)
		AssertLe(dHold, 175, string.format("Melee Pos 5 near 155-HP neutral MUST hold within <=175u (got %.0fu)", dHold))
	end
	-- If Pos 1 under T1 drops to critically dying 24% HP while taking hero damage, Pos 5 MUST exit pull_farm to help!
	w.allies[1]._hp = math.floor(w.allies[1]._maxHp * 0.24)
	WORLD.time = 3 * 60 + 25.0
	local desCrit = SP.GetDesire(w.allies[5])
	AssertEq(desCrit or 0, 0, string.format("Pos 5 MUST exit pull_farm when Pos 1 drops to critically dying 24%% HP under hero attack (got %.2f)", desCrit or 0))
end)

Test({
	id = "R52-MELEE-CORE-NO-ALLIES-SHEDS-4-CREEP-SWARM-UNDER-T1",
	name = "Iter54: When Pos 5 pulls allied wave away (0 allied creeps) and 4 full-HP enemy creeps swarm a 65% HP melee core under own T1 with no killable creep, native_laning MUST step back to shed creep aggro to T1 instead of facetanking 4 creeps",
	source = "Iter54 / laning/native_laning.lua (heavyCreepSwarm >=3 aggro shed & meleeNoTankWave 270u standback)",
}, function()
	local radBotT1 = Vector(4896, -6140, 128)
	local frontLoc = Vector(5020, -6120, 128)
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 3 * 60 + 35, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, lane = LANE_BOT, nw = 1100, level = 3, maxHp = 970, hpPct = 0.65, atkRange = 150, atkDmg = 68, loc = Vector(4980, -6120, 128) },
			{ pid = 1, pos = 2, lane = LANE_MID, nw = 1200, level = 4, loc = Vector(-200, -200, 128) },
			{ pid = 2, pos = 3, lane = LANE_TOP, nw = 1100, level = 3, loc = Vector(-6000, 4400, 128) },
			{ pid = 3, pos = 4, lane = LANE_TOP, nw = 900,  level = 3, loc = Vector(-5900, 4200, 128) },
			{ pid = 4, pos = 5, lane = LANE_BOT, nw = 900,  level = 3, activeMode = BOT_MODE_FARM, loc = Vector(4100, -5350, 128) },
		},
		enemies = {},
		laneFrontLoc = { [TEAM_RADIANT] = { [LANE_BOT] = frontLoc }, [TEAM_DIRE] = { [LANE_BOT] = frontLoc } },
		laneFrontAmount = { [TEAM_RADIANT] = { [LANE_BOT] = 0.23 } },
		laneCreeps = {
			{ team = TEAM_DIRE, loc = Vector(5010, -6115, 128), hp = 540, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(5025, -6135, 128), hp = 540, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(5035, -6105, 128), hp = 540, maxHp = 550, name = "npc_dota_creep_badguys_melee" },
			{ team = TEAM_DIRE, loc = Vector(5050, -6120, 128), hp = 300, maxHp = 300, name = "npc_dota_creep_badguys_ranged" },
		},
	})
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._loc = radBotT1
	for i = 1, 4 do WORLD.laneCreeps[i]._attackTarget = w.allies[1] end
	WORLD.towers[TEAM_RADIANT][TOWER_BOT_1]._attackTarget = WORLD.laneCreeps[1]
	local NL = require(GetScriptDirectory() .. "/FunLib/laning/native_laning")
	local attacked, movedTo = false, nil
	w.allies[1].Action_AttackUnit = function() attacked = true end
	w.allies[1].Action_MoveToLocation = function(_, pt) movedTo = pt end
	NL.Think(w.allies[1], NL.CreateState())
	AssertFalse(attacked, "Melee core swarmed by 4 full-HP enemy creeps with 0 allied creeps MUST NOT stand and twPrep/attack")
	AssertTrue(movedTo ~= nil, "Melee core swarmed by 4 full-HP enemy creeps MUST step back to shed aggro to T1")
	AssertLt(movedTo.x, 4900, string.format("Aggro-shed step-back MUST pull behind T1 (x<4900; got x=%.0f)", movedTo.x))
end)

Test({
	id = "R52-STASH-HOLD-DELIVERS-MAJOR-SUBITEM-OVER-CHEAP-FILLER-POST-12M",
	name = "Iter54: Past 12m, if a 6-slotted hero still holds a <=150g starter filler in main slots 0..5 while a >=1800g intermediate completed piece sits in Stash, ShouldHoldUncombinedInStash MUST return false so courier delivers it immediately",
	source = "Iter54 / courier_usage.lua (post-12m >=1800g sub-item over <=150g filler delivery)",
}, function()
	local w = BuildWorld({ myTeam = TEAM_RADIANT, time = 22 * 60, activeBotIdx = 2 })
	local origCost = _G.GetItemCost
	local costs = { slot0 = 675, slot1 = 100, slot2 = 1500, slot3 = 450, slot4 = 505, slot5 = 805, sub_major = 2050, other_part = 2050 }
	_G.GetItemCost = function(nm) return costs[nm] or 0 end
	local function mk(nm) return { IsNull = function() return false end, GetName = function() return nm end } end
	local inv = { [0] = mk("slot0"), [1] = mk("slot1"), [2] = mk("slot2"), [3] = mk("slot3"), [4] = mk("slot4"), [5] = mk("slot5"), [9] = mk("sub_major") }
	local bot = w.allies[2]
	bot.GetItemInSlot = function(_, s) return inv[s] end
	bot.currBuyingItemInPurchaseList = "final_combined"
	bot.currBuyingBasicItemList = { "other_part" }
	bot.currBuyingRequiredCounts = { sub_major = 1, other_part = 1 }
	bot.currBuyingProtectedSet = { sub_major = true, other_part = true }
	local CourMod = require(GetScriptDirectory() .. "/FunLib/" .. "item" .. "_usage/courier_usage")
	local X = {}
	CourMod.Register(X, { bot = bot, team = TEAM_RADIANT, nCourierReturnTime = -100, nCourierLastActionTime = -100, nCourierDeliverTime = -100 })
	AssertFalse(X.ShouldHoldUncombinedInStash(bot, nil), "2050g sub-item in Stash replacing 100g starter filler in main slot MUST NOT be held past 12m")
	-- Once the 100g filler is upgraded to real 1200g gear, mid-recipe components stay cleanly held in Stash!
	costs.slot1 = 1200
	AssertTrue(X.ShouldHoldUncombinedInStash(bot, nil), "Once all 6 main slots hold real >150g gear, uncombined mid-recipe piece still holds cleanly in Stash")
	_G.GetItemCost = origCost
end)

Test({
	id = "R52-HALF-MAP-STABLE-NO-PINGPONG-ON-LONE-LOW-NW-SUP",
	name = "Iter54: A single low-NW enemy support flashing in a corner of our_safe MUST NOT evict Pos 1 across 7,500u from all of our_safe, while an enemy core (>=1.05x avg NW) or >=2 enemies invading our_safe STILL evicts Pos 1 cleanly",
	source = "Iter54 / strategy/control_zone.lua (enemyThreatInQuad>=2 prevents lone-support half-map whipsaw)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 24 * 60, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, nw = 7500, level = 12, loc = Vector(1200, -4500, 128) }, -- our_safe
			{ pid = 1, pos = 2, nw = 7200, level = 13, loc = Vector(-4500, -200, 128) }, -- our_triangle
			{ pid = 2, pos = 3, nw = 6200, level = 12, loc = Vector(-1500, -400, 128) },
			{ pid = 3, pos = 4, nw = 4800, level = 11, loc = Vector(-1800, -600, 128) },
			{ pid = 4, pos = 5, nw = 4200, level = 10, loc = Vector(-1900, -700, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 11500, level = 14, loc = Vector(1200, 2800, 128) },
			{ pid = 6, pos = 2, nw = 8300,  level = 14, loc = Vector(5800, -200, 128) },
			{ pid = 7, pos = 3, nw = 6700,  level = 11, loc = Vector(6000, -100, 128) },
			{ pid = 8, pos = 4, nw = 5500,  level = 11, loc = Vector(4690, -7986, 128) }, -- lone low-NW support in our_safe corner!
			{ pid = 9, pos = 5, nw = 4200,  level = 9,  loc = Vector(4300, -400, 128) },
		},
	})
	w.Strategy.UpdateTracker()
	local safeLoc = Vector(45, -4907, 128)
	AssertGt(w.Strategy.GetCoreHalfSidePreference(w.allies[1], safeLoc), 1000, "Lone low-NW enemy support in our_safe corner MUST NOT evict Pos 1 from all of our_safe")
	-- Once a 2nd enemy joins our_safe (2+ invasion), Pos 1 MUST shift away cleanly!
	w.enemies[5]._loc = Vector(4200, -6000, 128)
	WORLD.time = 24 * 60 + 2
	w.Strategy.UpdateTracker()
	AssertLt(w.Strategy.GetCoreHalfSidePreference(w.allies[1], safeLoc), -1500, "2+ enemies invading our_safe MUST still evict Pos 1 to safe half")
end)

Test({
	id = "R52-FARM-CATCHES-NEAR-BASE-WAVE-BEFORE-DISTANT-CAMP",
	name = "Iter54: When a safe lane wave approaches within <=5600u of our Ancient (<=3200u from core) and hero is not actively clearing a camp (nearest camp >900u away), farm_desire MUST catch the incoming base wave instead of letting our tower waste it",
	source = "Iter54 / farm/farm_desire.lua (catchBaseWave priority over distant neutral camp)",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 24 * 60 + 30, activeBotIdx = 2,
		allies = {
			{ pid = 0, pos = 1, nw = 7600, level = 12, loc = Vector(1200, -4600, 128) },
			{ pid = 1, pos = 2, nw = 7200, level = 13, hpPct = 0.90, loc = Vector(-5000, -1000, 128) },
			{ pid = 2, pos = 3, nw = 6200, level = 12, loc = Vector(4000, -5200, 128) },
			{ pid = 3, pos = 4, nw = 4800, level = 11, loc = Vector(1200, -1500, 128) },
			{ pid = 4, pos = 5, nw = 4200, level = 10, loc = Vector(4800, -5000, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, nw = 10500, level = 14, loc = Vector(1500, 1200, 128) },
			{ pid = 6, pos = 2, nw = 8000,  level = 13, loc = Vector(3500, -800, 128) },
			{ pid = 7, pos = 3, nw = 6600,  level = 11, loc = Vector(-900, 4600, 128) },
			{ pid = 8, pos = 4, nw = 5500,  level = 11, loc = Vector(5200, -3300, 128) },
			{ pid = 9, pos = 5, nw = 4200,  level = 9,  loc = Vector(5800, -3700, 128) },
		},
		laneFrontLoc = {
			[TEAM_RADIANT] = { [LANE_TOP] = Vector(-6400, 1000, 128), [LANE_MID] = Vector(1800, 1400, 128), [LANE_BOT] = Vector(5800, -4800, 128) },
			[TEAM_DIRE]    = { [LANE_TOP] = Vector(-6400, 1000, 128), [LANE_MID] = Vector(1800, 1400, 128), [LANE_BOT] = Vector(5800, -4800, 128) },
		},
		availableCamps = {
			{ cattr = { location = Vector(-3900, -200, 256), type = "medium" }, type = "medium" }, -- 1360u away (>900u), while Top base wave is 2440u away!
		},
	})
	w.Strategy.UpdateTracker()
	local FD = require(GetScriptDirectory() .. "/FunLib/farm/farm_desire")
	local st = { botName = "test_core_2", sec = 30, preferedCamp = nil, availableCamp = {}, hLaneCreepList = {}, farmTargetKind = "none", targetLane = nil, farmState = 0, runMode = false, runTime = 0, shouldRunTime = 0, bInitDone = true, beHighFarmer = true, teamTime = -100, assembleTime = -100, countTime = 0, allyKills = 5, enemyKills = 7, nLostCount = 40, nWinCount = 30, CleanupCachedVarsTime = 0, team = TEAM_RADIANT }
	local des = FD.GetDesireHelper(w.allies[2], st, {})
	AssertGe(des or 0, 0.60, "Pos 2 should actively farm incoming near-base Top wave (got " .. tostring(des) .. ")")
	AssertEq(st.farmTargetKind, "lane_wave", "Core MUST catch near-base incoming wave before walking 1360u to a neutral camp")
	AssertEq(st.targetLane, LANE_TOP, "Core MUST pick the near-base Top wave (got " .. tostring(st.targetLane) .. ")")
end)
