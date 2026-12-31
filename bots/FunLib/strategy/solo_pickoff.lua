-- ============================================================================
-- strategy/solo_pickoff.lua
-- Solo Pickoff / Assassin Core strategic layer & dynamic jungle release.
--
-- Supports ganking/pickoff cores (e.g. stealth/burst cores playing Pos 1/2/3
-- who clear neutral camps slowly) with:
--   1. Automatic detection of pickoff-assassin cores (innate stealth/burst or
--      invis + silence/nuke build without heavy jungle-cleave items).
--   2. Dynamic half-map jungle release so the partner farming core (Pos 1/2)
--      can farm BOTH left and right safe quadrants uncontested!
--   3. Strict Bot-Fog-fair hunting of isolated enemies & stealth patrolling of
--      enemy jungle camps (avoiding enemy tower true-sight & enemy clusters).
--   4. Late-game teamfight transition when holding teamfight Scepter upgrades.
-- ============================================================================

local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')

local M = {}

local PICKOFF_INVIS_SPELLS = {
	npc_dota_hero_nyx_assassin = "nyx_assassin_vendetta",
	npc_dota_hero_bounty_hunter = "bounty_hunter_wind_walk",
	npc_dota_hero_clinkz = "clinkz_wind_walk",
	npc_dota_hero_riki = "riki_permanent_invisibility",
	npc_dota_hero_spirit_breaker = "spirit_breaker_charge_of_darkness",
}

-- Mid gank/tempo cores that follow the 2-min Power Rune -> Sidelane Gank -> TP-Back-Mid loop once Ult is trained
local MID_GANK_TEMPO_ULTS = {
	npc_dota_hero_nyx_assassin = "nyx_assassin_vendetta",
	npc_dota_hero_queenofpain = "queenofpain_sonic_wave",
	npc_dota_hero_puck = "puck_dream_coil",
	npc_dota_hero_storm_spirit = "storm_spirit_ball_lightning",
	npc_dota_hero_void_spirit = "void_spirit_astral_step",
	npc_dota_hero_ember_spirit = "ember_spirit_fire_remnant",
	npc_dota_hero_tiny = "tiny_toss",
	npc_dota_hero_tusk = "tusk_walrus_punch",
	npc_dota_hero_primal_beast = "primal_beast_pulverize",
	npc_dota_hero_night_stalker = "night_stalker_darkness",
	npc_dota_hero_spirit_breaker = "spirit_breaker_charge_of_darkness",
	npc_dota_hero_bounty_hunter = "bounty_hunter_track",
	npc_dota_hero_clinkz = "clinkz_wind_walk",
	npc_dota_hero_riki = "riki_permanent_invisibility",
	npc_dota_hero_earth_spirit = "earth_spirit_magnetize",
	npc_dota_hero_kunkka = "kunkka_ghostship",
	npc_dota_hero_lina = "lina_laguna_blade",
	npc_dota_hero_lion = "lion_finger_of_death",
	npc_dota_hero_skywrath_mage = "skywrath_mage_mystic_flare",
}

local HEAVY_FARM_ITEMS = {
	"item_bfury", "item_radiance", "item_maelstrom", "item_mjollnir",
	"item_hand_of_midas", "item_mask_of_madness",
}

local PICKOFF_BURST_ITEMS = {
	"item_orchid", "item_bloodthorn",
	"item_dagon", "item_dagon_2", "item_dagon_3", "item_dagon_4", "item_dagon_5",
}

local ENEMY_TOWER_SLOTS = {
	TOWER_TOP_1, TOWER_MID_1, TOWER_BOT_1,
	TOWER_TOP_2, TOWER_MID_2, TOWER_BOT_2,
	TOWER_TOP_3, TOWER_MID_3, TOWER_BOT_3,
}

local function HasAnyItem(unit, list)
	if unit == nil or unit:IsNull() then return false end
	for i = 1, #list do
		if unit:FindItemSlot(list[i]) >= 0 then return true end
	end
	return false
end

function M.Init(S, State, common)
	local function GetPickoffAbility(unit)
		if unit == nil or unit:IsNull() then return nil end
		local sp = PICKOFF_INVIS_SPELLS[unit:GetUnitName()]
		if sp == nil then return nil end
		local ab = unit:GetAbilityByName(sp)
		if ab ~= nil and not ab:IsNull() and ab:IsTrained() then
			return ab
		end
		return nil
	end

	-- True when a Pos 1/2/3 core plays a solo pickoff/assassin macro game rather than
	-- traditional jungle power-farming (slow camp clear + stealth/burst pickoff kit).
	function S.IsPickoffAssassinCore(unit)
		if unit == nil or unit:IsNull() then return false end
		local pos = J.GetPosition(unit)
		if pos == nil or pos > 3 then return false end
		if HasAnyItem(unit, HEAVY_FARM_ITEMS) then return false end
		if GetPickoffAbility(unit) ~= nil then return true end
		-- Generic item-based detection: any core buying Silver Edge/Shadow Blade + Orchid/Dagon
		if (unit:FindItemSlot("item_invis_sword") >= 0 or unit:FindItemSlot("item_silver_edge") >= 0)
			and HasAnyItem(unit, PICKOFF_BURST_ITEMS) then
			return true
		end
		return false
	end

	local function GetMidGankUlt(unit)
		if unit == nil or unit:IsNull() then return nil end
		local sp = MID_GANK_TEMPO_ULTS[unit:GetUnitName()]
		if sp == nil then return nil end
		local ab = unit:GetAbilityByName(sp)
		if ab ~= nil and not ab:IsNull() and ab:IsTrained() then
			return ab
		end
		return nil
	end

	-- True for Pos 2 mid gank/tempo cores (Nyx/QoP/Puck/Spirits/etc.) that rotate off 2-min Power Runes with ult ready.
	function S.IsMidGankTempoCore(unit)
		if unit == nil or unit:IsNull() then return false end
		local pos = J.GetPosition(unit)
		if pos ~= 2 then return false end
		return GetMidGankUlt(unit) ~= nil or S.IsPickoffAssassinCore(unit)
	end

	-- True when a mid gank/tempo core currently has its key gank ult/invis ready (or active) to convert a sidelane kill.
	function S.HasReadyMidGankUlt(unit)
		if unit == nil or unit:IsNull() or not unit:IsAlive() then return false end
		if J.IsRealInvisible(unit) then return true end
		local ab = GetMidGankUlt(unit)
		if ab == nil then return false end
		local cd = ab:GetCooldownTimeRemaining() or 99
		local mc = ab:GetManaCost() or 0
		return cd <= 3.0 and (unit:GetMana() or 0) >= mc
	end

	-- Lineup-level tempo detector: true if ANY allied core (Pos 1-3) is a pickoff/gank tempo core
	-- so supports dynamically prioritize early offensive enemy-jungle vision for our gankers!
	function S.TeamHasPickoffOrGankCore()
		for i = 1, 5 do
			local ally = GetTeamMember(i)
			if ally ~= nil and not ally:IsNull() then
				local pos = J.GetPosition(ally)
				if pos ~= nil and pos <= 3 then
					local nm = ally:GetUnitName()
					if S.IsPickoffAssassinCore(ally) or PICKOFF_INVIS_SPELLS[nm] ~= nil or (pos == 2 and MID_GANK_TEMPO_ULTS[nm] ~= nil) then
						return true
					end
				end
			end
		end
		return false
	end

	-- Post-gank Mid TP-Return: after a Mid 2-min rune->sidelane gank finishes (success or fail),
	-- immediately TP back to alive Mid T1 so Mid catches the next wave & waits for ult CD cleanly!
	function S.ShouldMidGankReturnTP(bot)
		if bot == nil or bot:IsNull() or not bot:IsAlive() then return false, nil end
		local now = DotaTime()
		local turbo = common.IsTurbo()
		if J.GetPosition(bot) ~= 2 then return false, nil end
		if now >= (turbo and (11.5 * 60) or (18 * 60)) then return false, nil end
		if bot._midGankReturnUntil == nil or now >= bot._midGankReturnUntil then return false, nil end

		local midT1 = GetTower(GetTeam(), TOWER_MID_1)
		if midT1 == nil or midT1:IsNull() or not midT1:IsAlive() then
			bot._midGankReturnUntil = nil
			return false, nil
		end
		local midLoc = midT1:GetLocation()
		if J.GetDistance(bot:GetLocation(), midLoc) < 2600 then
			bot._midGankReturnUntil = nil
			return false, nil
		end
		-- Wait until either ult is spent (on CD > 6s) or >=14s elapsed and no live enemies remain right next to us
		local nearEn = bot:GetNearbyHeroes(1150, true, BOT_MODE_NONE) or {}
		if #nearEn >= 1 then return false, nil end
		local elapsed = now - (bot._midGankStartedAt or 0)
		local ultSpent = not S.HasReadyMidGankUlt(bot)
		if not ultSpent and elapsed < 14.0 then return false, nil end

		local tp = J.GetItem2(bot, 'item_tpscroll')
		if tp == nil or tp:IsNull() or not tp:IsFullyCastable() or (bot:GetMana() or 0) < (tp:GetManaCost() or 75) then
			return false, nil
		end
		return true, midLoc
	end

	-- True when this core releases its half-map jungle ownership to the partner core!
	function S.ShouldReleaseHalfMapJungle(unit)
		if unit == nil or unit:IsNull() then return false end
		local now = DotaTime()
		local turbo = common.IsTurbo()
		if now < (turbo and (5 * 60) or (8.5 * 60)) then return false end
		return S.IsPickoffAssassinCore(unit)
	end

	-- Dynamic Macro Role Inheritance (100% general, zero hero hardcoding):
	-- Normally Pos 1 & Pos 2 are the two primary farm cores while Pos 3/4/5 group to gank/invade.
	-- Whenever Pos 1 OR Pos 2 is a non-farming pickoff/gank core (releasing its half-map jungle)
	-- AND Pos 3 is a real farming core (not a pickoff core):
	--   * The pickoff core (Pos 1 or Pos 2) dynamically assumes effPos = 3 (leads 3/4/5 ganks & invades!)
	--   * Pos 3 dynamically inherits the vacated farm-core slot (effPos = 1 or 2) so it farms uncontested
	--     and is NOT dragged away into cross-map 3/4/5 ganks!
	function S.GetEffectiveMacroRole(unit)
		if unit == nil or unit:IsNull() then return 3 end
		local pos = J.GetPosition(unit) or 3
		if pos >= 4 then return pos end

		local releasedCorePos = nil
		local pos3IsPickoff = false
		for i = 1, 5 do
			local ally = GetTeamMember(i)
			if ally ~= nil and not ally:IsNull() then
				local ap = J.GetPosition(ally)
				if (ap == 1 or ap == 2) and S.ShouldReleaseHalfMapJungle(ally) then
					if releasedCorePos == nil then releasedCorePos = ap end
				elseif ap == 3 and S.ShouldReleaseHalfMapJungle(ally) then
					pos3IsPickoff = true
				end
			end
		end

		if releasedCorePos ~= nil and not pos3IsPickoff then
			if pos == releasedCorePos then
				return 3 -- Pickoff Pos 1/2 shifts into the active Gank/Invade leader slot!
			elseif pos == 3 then
				return releasedCorePos -- Farming Pos 3 inherits the vacated primary farm-core slot!
			end
		end
		return pos
	end

	-- True when pickoff core currently has stealth active or ready (allows safe enemy-half hunt).
	function S.CanPickoffCrossRiver(unit)
		if unit == nil or unit:IsNull() or not unit:IsAlive() then return false end
		if not S.IsPickoffAssassinCore(unit) then return false end
		if J.GetHP(unit) < 0.52 then return false end
		if J.IsRealInvisible(unit) then return true end
		local ab = GetPickoffAbility(unit)
		if ab ~= nil and ab:GetCooldownTimeRemaining() <= 4.0 and unit:GetMana() >= (ab:GetManaCost() or 0) then
			return true
		end
		for _, nm in ipairs({ "item_invis_sword", "item_silver_edge" }) do
			local sl = unit:FindItemSlot(nm)
			if sl >= 0 and sl <= 5 then
				local it = unit:GetItemInSlot(sl)
				if it ~= nil and not it:IsNull() and it:GetCooldownTimeRemaining() <= 4.0 then
					return true
				end
			end
		end
		return false
	end

	local function IsUnderAliveEnemyTowerTrueSight(loc, margin)
		if loc == nil then return false end
		local r = margin or 1020
		local enTeam = GetOpposingTeam()
		for i = 1, #ENEMY_TOWER_SLOTS do
			local tw = GetTower(enTeam, ENEMY_TOWER_SLOTS[i])
			if tw ~= nil and not tw:IsNull() and tw:IsAlive() and J.GetDistance(loc, tw:GetLocation()) <= r then
				return true
			end
		end
		return false
	end

	local function CountOtherKnownEnemiesNear(skipPid, loc, radius)
		local cnt = 0
		for pid, en in pairs(State.enemies) do
			if pid ~= skipPid and en.alive and en.lastLoc ~= nil and (en.lastLoc.x ~= 0 or en.lastLoc.y ~= 0)
			and (en.lastSeenAgo or 999) <= 15.0 and J.GetDistance(en.lastLoc, loc) <= radius then
				cnt = cnt + 1
			end
		end
		return cnt
	end

	local function CollectEnemyJunglePatrolSpots(myTeam, enAncLoc)
		local spots = {}
		for _, sp in pairs(GetNeutralSpawners() or {}) do
			if sp ~= nil and sp.location ~= nil and sp.team ~= myTeam then
				local loc = sp.location
				local farCorner = (math.abs(loc.x) > 5900 and math.abs(loc.y) > 5900)
				if not farCorner
				and (enAncLoc == nil or J.GetDistance(loc, enAncLoc) >= 3700)
				and not IsUnderAliveEnemyTowerTrueSight(loc, 1080) then
					spots[#spots + 1] = { loc = loc, isLarge = (sp.type == "large" or sp.type == "ancient") }
				end
			end
		end
		return spots
	end

	function S.AdvanceSoloPickoffPatrol(bot)
		if bot == nil or bot:IsNull() then return nil end
		local pid = bot:GetPlayerID()
		State.soloPickoff = State.soloPickoff or {}
		local st = State.soloPickoff[pid]
		if st == nil then return nil end
		local now = DotaTime()
		st.visited = st.visited or {}
		if st.patrolLoc ~= nil then
			st.visited[#st.visited + 1] = { loc = st.patrolLoc, t = now }
		end
		-- Prune old visited patrol points (>55s) so continuous jungle sweep stays fresh
		local kept = {}
		for i = 1, #st.visited do
			if now - st.visited[i].t <= 55.0 then kept[#kept + 1] = st.visited[i] end
		end
		st.visited = kept
		st.patrolLoc = nil
		return true
	end

	function S.GetSoloPickoffOrder(bot)
		if bot == nil or bot:IsNull() or not bot:IsAlive() then return { active = false, desire = 0 } end
		local now = DotaTime()
		local turbo = common.IsTurbo()
		local isMidGanker = S.IsMidGankTempoCore(bot)
		local isPickoff = S.IsPickoffAssassinCore(bot)
		if not isPickoff and not isMidGanker then return { active = false, desire = 0 } end

		-- Yield to hard team objectives, base defense, or active assigned tower defense
		if S.GetTormentorLockLevel() ~= "none" or S.IsRoshanCommitted() or S.IsAssignedDefender(bot) then
			return { active = false, desire = 0 }
		end
		local myTeam = GetTeam()
		local ourAnc = GetAncient(myTeam)
		local enAnc = GetAncient(GetOpposingTeam())
		if ourAnc == nil or enAnc == nil then return { active = false, desire = 0 } end
		if J.Utils.CountEnemyHeroesOnHighGround(myTeam) >= 1
		or J.Utils.CountEnemyHeroesNear(ourAnc:GetLocation(), 2600) >= 1 then
			return { active = false, desire = 0 }
		end

		S.UpdateTracker()
		local bLoc = bot:GetLocation()
		local enAncLoc = enAnc:GetLocation()

		-- 0. Mid Gank-Core 2-Min Power Rune -> Sidelane Gank Window (6:00..16:00 / Turbo 3:30..10:00):
		--    Ult on CD -> stay mid and farm; Ult READY -> check 2-min rune, then immediately scan the adjacent
		--    sidelane for <=72% HP or overextended enemy heroes with allied lane follow-up -> gank -> TP back mid!
		local midGankStart = turbo and (3.5 * 60) or (5.8 * 60)
		local midGankEnd = turbo and (10.5 * 60) or (16.5 * 60)
		if isMidGanker and now >= midGankStart and now <= midGankEnd
		and S.HasReadyMidGankUlt(bot)
		and J.GetHP(bot) >= 0.58 and J.GetMP(bot) >= 0.36 then
			local minute = math.floor(now / 60)
			local second = now % 60
			local topRuneLoc = GetRuneSpawnLocation(RUNE_POWERUP_1)
			local botRuneLoc = GetRuneSpawnLocation(RUNE_POWERUP_2)
			local dTopRune = topRuneLoc and J.GetDistance(bLoc, topRuneLoc) or 9999
			local dBotRune = botRuneLoc and J.GetDistance(bLoc, botRuneLoc) or 9999
			local nearRiverRune = (math.min(dTopRune, dBotRune) <= 2100)
			local inPostRuneWindow = (minute % 2 == 0 and second >= 2 and second <= 42) or nearRiverRune
			if inPostRuneWindow then
				local ourTopT1 = GetTower(myTeam, TOWER_TOP_1)
				local ourBotT1 = GetTower(myTeam, TOWER_BOT_1)
				local enTopT1 = GetTower(GetOpposingTeam(), TOWER_TOP_1)
				local enBotT1 = GetTower(GetOpposingTeam(), TOWER_BOT_1)
				local bestSide, bestSideScore = nil, -999999
				for pid, en in pairs(State.enemies) do
					if en.alive and en.lastLoc ~= nil and (en.lastLoc.x ~= 0 or en.lastLoc.y ~= 0)
					and (en.lastSeenAgo or 999) <= 12.0 then
						local eLoc = en.lastLoc
						-- Identify sidelane enemies (Top-Left or Bot-Right, far from Mid center)
						local isTopSide = (eLoc.x < -1800 and eLoc.y > 1200)
						local isBotSide = (eLoc.x > 1200 and eLoc.y < -1800)
						if isTopSide or isBotSide then
							local dBot = J.GetDistance(bLoc, eLoc)
							local dEnAnc = J.GetDistance(eLoc, enAncLoc)
							local underTw = IsUnderAliveEnemyTowerTrueSight(eLoc, 900)
							local allyNear = false
							for _, al in pairs(State.allies) do
								if al.alive and al.pid ~= bot:GetPlayerID() and al.loc ~= nil and J.GetDistance(al.loc, eLoc) <= 2200 then
									allyNear = true; break
								end
							end
							local overextended = false
							if isTopSide and ourTopT1 ~= nil and enTopT1 ~= nil then
								overextended = J.GetDistance(eLoc, ourTopT1:GetLocation()) < J.GetDistance(eLoc, enTopT1:GetLocation()) + 500
							elseif isBotSide and ourBotT1 ~= nil and enBotT1 ~= nil then
								overextended = J.GetDistance(eLoc, ourBotT1:GetLocation()) < J.GetDistance(eLoc, enBotT1:GetLocation()) + 500
							end
							local halfHp = (en.hp or 1.0) <= 0.72
							if dBot <= 5400 and dEnAnc >= 3600 and allyNear and (halfHp or overextended) and (not underTw or (en.hp or 1.0) <= 0.35) then
								local sideMatchBonus = ((isTopSide and dTopRune <= dBotRune) or (isBotSide and dBotRune < dTopRune)) and 900 or 0
								local sc = sideMatchBonus + (1.0 - (en.hp or 1.0)) * 2200 + (overextended and 700 or 0) - dBot * 0.35
								if sc > bestSideScore then
									bestSideScore = sc
									bestSide = en
								end
							end
						end
					end
				end
				if bestSide ~= nil then
					if bot._midGankStartedAt == nil or (now - bot._midGankStartedAt) > 35.0 then
						bot._midGankStartedAt = now
					end
					bot._midGankReturnUntil = now + 45.0
					return {
						active = true,
						kind = "mid_rune_gank",
						targetPid = bestSide.pid,
						targetLoc = bestSide.lastLoc,
						isPatrol = false,
						wantInvis = true,
						isSmoked = J.IsRealInvisible(bot),
						desire = 0.89,
					}
				end
			end
		end

		if not isPickoff then return { active = false, desire = 0 } end
		if now < (turbo and (5 * 60) or (8.5 * 60)) then return { active = false, desire = 0 } end

		-- Must have healthy HP & enough mana for a full pickoff combo (or already invisible closing in!)
		local isInvisNow = J.IsRealInvisible(bot)
		local minHp = isInvisNow and 0.45 or 0.58
		local minMp = isInvisNow and 0.25 or 0.36
		if J.GetHP(bot) < minHp or J.GetMP(bot) < minMp then
			return { active = false, desire = 0 }
		end

		-- Yield to an active non-counterPush team siege campaign when we should join
		local pc = S.GetActivePushCampaign and S.GetActivePushCampaign() or nil
		if pc ~= nil and pc.active and not pc.isCounterPush and S.ShouldJoinPushCampaign(bot) then
			return { active = false, desire = 0 }
		end
		-- Late-game Scepter transition: if we have Scepter & >=3 allies are actively clashing nearby, fight with team!
		if bot:HasScepter() and now >= (turbo and (18 * 60) or (30 * 60)) then
			local alliesNear = 0
			for _, al in pairs(State.allies) do
				if al.alive and al.pid ~= bot:GetPlayerID() and al.loc ~= nil and J.GetDistance(bLoc, al.loc) <= 2800 then
					alliesNear = alliesNear + 1
				end
			end
			if alliesNear >= 3 and #J.GetLastSeenEnemiesNearLoc(bLoc, 2600) >= 2 then
				return { active = false, desire = 0 }
			end
		end

		local hasBurstItem = HasAnyItem(bot, PICKOFF_BURST_ITEMS)
		local canStealth = S.CanPickoffCrossRiver(bot)

		-- 1. Hunt isolated visible / recently spotted enemy hero (pure Bot Fog legal!)
		-- Before completing first burst item (Orchid/Dagon), focus on killable targets (wounded <=70%, squishy support,
		-- or nearby ally follow-up <=2400u) instead of solo-diving full-HP higher-NW enemy carries!
		local botNW = (bot.GetNetWorth and bot:GetNetWorth()) or 0
		local bestTarget, bestScore = nil, -999999
		for pid, en in pairs(State.enemies) do
			if en.alive and en.lastLoc ~= nil and (en.lastLoc.x ~= 0 or en.lastLoc.y ~= 0)
			and (en.lastSeenAgo or 999) <= 16.0 then
				local eLoc = en.lastLoc
				local dEnAnc = J.GetDistance(eLoc, enAncLoc)
				local underTw = IsUnderAliveEnemyTowerTrueSight(eLoc, 920)
				local othersNear = CountOtherKnownEnemiesNear(pid, eLoc, 2000)
				local lowHpFinisher = (en.hp or 1.0) <= 0.35
				local allyFollowup = false
				for _, al in pairs(State.allies) do
					if al.alive and al.pid ~= bot:GetPlayerID() and al.loc ~= nil and J.GetDistance(al.loc, eLoc) <= 2400 then
						allyFollowup = true; break
					end
				end
				local eUnit = en.unit
				local estMaxHp = (eUnit ~= nil and not eUnit:IsNull() and eUnit.GetMaxHealth ~= nil and eUnit:GetMaxHealth()) or (750 + (en.level or 6) * 125)
				local primAttr = (eUnit ~= nil and not eUnit:IsNull() and eUnit.GetPrimaryAttribute ~= nil) and eUnit:GetPrimaryAttribute() or nil
				local enPos = en.pos or 3
				local killableNow = hasBurstItem
					or ((en.hp or 1.0) <= 0.65)
					or (enPos >= 4)
					or (estMaxHp <= 1950)
					or allyFollowup
					or ((en.nw or 0) <= botNW + 300 and estMaxHp < 2500)
				if dEnAnc >= 3400 and (not underTw or lowHpFinisher) and othersNear == 0 and killableNow then
					local dBot = J.GetDistance(bLoc, eLoc)
					-- Before finishing first burst item (Orchid/Dagon), only take nearby opportunistic pickoffs
					-- (<=3200u) instead of 8500u cross-map walks that starve lane farm and delay Orchid timing!
					local maxHuntDist = hasBurstItem and (canStealth and 8500 or 4500) or 3200
					if dBot <= maxHuntDist then
						-- Assassin Target Priority: strongly prefer squishy INT supports & squishy AGI carries
						-- we can one-shot, while penalizing high-HP STR frontline tanks!
						local archetypeBonus = 0
						if primAttr == ATTRIBUTE_AGILITY and enPos <= 2 and estMaxHp <= 2550 then
							archetypeBonus = 2100 -- priority #1: squishy AGI carry
						elseif primAttr == ATTRIBUTE_INTELLECT and (enPos >= 4 or estMaxHp <= 2200) then
							archetypeBonus = 1750 -- priority #1b: squishy INT support / mage
						elseif primAttr == ATTRIBUTE_STRENGTH and estMaxHp >= 2200 then
							archetypeBonus = -1600 -- avoid wasting assassin burst on STR frontline tanks!
						elseif estMaxHp >= 2600 then
							archetypeBonus = -1100
						end
						local squishyBonus = (estMaxHp <= 2100) and 1200 or 0
						local lowHpBonus = (1.0 - (en.hp or 1.0)) * 2200
						local coreBonus = math.min(1800, (en.nw or 2000) * 0.12)
						local burstBonus = hasBurstItem and 600 or 0
						local sc = archetypeBonus + squishyBonus + lowHpBonus + coreBonus + burstBonus - dBot * 0.42
						if sc > bestScore then
							bestScore = sc
							bestTarget = en
						end
					end
				end
			end
		end

		if bestTarget ~= nil then
			return {
				active = true,
				kind = "solo_pickoff",
				targetPid = bestTarget.pid,
				targetLoc = bestTarget.lastLoc,
				isPatrol = false,
				wantInvis = true,
				isSmoked = isInvisNow,
				desire = 0.85,
			}
		end

		-- 2. Enemies hidden in Fog -> stealth-patrol enemy jungle camps to assassinate solo farmers!
		-- Gate blind deep enemy-jungle patrol until holding a real pickoff burst item (Orchid/Dagon/Bloodthorn) or Lv15+
		-- so early-game pickoff cores farm safe lane waves cleanly to finish Orchid on timing!
		if not canStealth or (not hasBurstItem and bot:GetLevel() < 15) then
			return { active = false, desire = 0 }
		end
		-- Don't wander alone into deep enemy jungle when enemy is dead (<2 alive) or severely down allies
		local aliveEn = 0
		for _, en in pairs(State.enemies) do if en.alive then aliveEn = aliveEn + 1 end end
		if aliveEn < 2 then return { active = false, desire = 0 } end

		local pid = bot:GetPlayerID()
		State.soloPickoff = State.soloPickoff or {}
		local st = State.soloPickoff[pid]
		if st == nil then
			st = { patrolLoc = nil, visited = {} }
			State.soloPickoff[pid] = st
		end

		-- Reuse current patrol spot if still safe and unvisited
		if st.patrolLoc ~= nil then
			if IsUnderAliveEnemyTowerTrueSight(st.patrolLoc, 1020)
			or S.IsLocationThreatenedByEnemyCoreOrGroup(bot, st.patrolLoc, 1700) then
				st.patrolLoc = nil
			end
		end

		if st.patrolLoc == nil then
			local spots = CollectEnemyJunglePatrolSpots(myTeam, enAncLoc)
			local bestLoc, bestPScore = nil, -999999
			for i = 1, #spots do
				local loc = spots[i].loc
				local recentlyVisited = false
				for j = 1, #st.visited do
					if now - st.visited[j].t <= 55.0 and J.GetDistance(loc, st.visited[j].loc) <= 550 then
						recentlyVisited = true; break
					end
				end
				if not recentlyVisited then
					-- Avoid known multi-enemy clusters (we want SOLO farmers, not 3-man deathballs!)
					local multiEnemy = CountOtherKnownEnemiesNear(-1, loc, 2100) >= 2
					if not multiEnemy then
						local dBot = J.GetDistance(bLoc, loc)
						local sc = (spots[i].isLarge and 450 or 0) - dBot * 0.45
						if not IsLocationVisible(loc) then sc = sc + 350 end
						if sc > bestPScore then bestPScore, bestLoc = sc, loc end
					end
				end
			end
			if bestLoc == nil and #spots > 0 then
				st.visited = {}
				bestLoc = spots[1].loc
			end
			st.patrolLoc = bestLoc
		end

		if st.patrolLoc ~= nil then
			return {
				active = true,
				kind = "solo_pickoff",
				targetPid = nil,
				targetLoc = st.patrolLoc,
				isPatrol = true,
				wantInvis = true,
				isSmoked = isInvisNow,
				desire = 0.84,
			}
		end

		return { active = false, desire = 0 }
	end

	function S.IsSoloPickoffActive(bot)
		local ord = S.GetSoloPickoffOrder(bot)
		return ord ~= nil and ord.active == true
	end
end

return M
