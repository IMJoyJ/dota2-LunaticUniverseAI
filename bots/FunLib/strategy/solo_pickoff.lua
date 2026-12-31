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

	-- True when this core releases its half-map jungle ownership to the partner core!
	function S.ShouldReleaseHalfMapJungle(unit)
		if unit == nil or unit:IsNull() then return false end
		local now = DotaTime()
		local turbo = common.IsTurbo()
		if now < (turbo and (5 * 60) or (8.5 * 60)) then return false end
		return S.IsPickoffAssassinCore(unit)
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
		if now < (turbo and (5 * 60) or (8.5 * 60)) then return { active = false, desire = 0 } end
		if not S.IsPickoffAssassinCore(bot) then return { active = false, desire = 0 } end

		-- Must have healthy HP & enough mana for a full pickoff combo (or already invisible closing in!)
		local isInvisNow = J.IsRealInvisible(bot)
		local minHp = isInvisNow and 0.45 or 0.58
		local minMp = isInvisNow and 0.25 or 0.36
		if J.GetHP(bot) < minHp or J.GetMP(bot) < minMp then
			return { active = false, desire = 0 }
		end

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
		-- Yield to an active non-counterPush team siege campaign when we should join
		local pc = S.GetActivePushCampaign and S.GetActivePushCampaign() or nil
		if pc ~= nil and pc.active and not pc.isCounterPush and S.ShouldJoinPushCampaign(bot) then
			return { active = false, desire = 0 }
		end
		-- Late-game Scepter transition: if we have Scepter & >=3 allies are actively clashing nearby, fight with team!
		if bot:HasScepter() and now >= (turbo and (18 * 60) or (30 * 60)) then
			local bLoc = bot:GetLocation()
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

		S.UpdateTracker()
		local bLoc = bot:GetLocation()
		local enAncLoc = enAnc:GetLocation()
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
				local killableNow = hasBurstItem
					or (bot:GetLevel() >= 12)
					or ((en.hp or 1.0) <= 0.70)
					or ((en.pos or 3) >= 4)
					or allyFollowup
					or ((en.nw or 0) <= botNW + 500)
				if dEnAnc >= 3400 and (not underTw or lowHpFinisher) and othersNear == 0 and killableNow then
					local dBot = J.GetDistance(bLoc, eLoc)
					if dBot <= (canStealth and 8500 or 4500) then
						-- Prefer squishy / high-value / low-HP targets we can burst down solo
						local estMaxHp = 750 + (en.level or 6) * 125
						local squishyBonus = (estMaxHp <= 2100) and 1400 or 0
						local lowHpBonus = (1.0 - (en.hp or 1.0)) * 2200
						local coreBonus = math.min(2000, (en.nw or 2000) * 0.14)
						local burstBonus = hasBurstItem and 600 or 0
						local sc = squishyBonus + lowHpBonus + coreBonus + burstBonus - dBot * 0.42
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
		-- Gate blind deep enemy-jungle patrol until holding a real pickoff burst item (Orchid/Dagon/Bloodthorn) or Lv12+
		-- so early-game pickoff cores farm safe lane waves cleanly to finish Orchid on timing!
		if not canStealth or (not hasBurstItem and bot:GetLevel() < 12) then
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
