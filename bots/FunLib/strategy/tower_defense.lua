-- ============================================================================
-- strategy/tower_defense.lua
-- Tower defense economics, proportional defender allocation, and high-ground focus.
-- ============================================================================

local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
local Localization = require(GetScriptDirectory() .. '/FunLib/localization')

local M = {}

function M.Init(S, State, common)
	-- ============================================================================
	-- 5. Tower Defense Economics, Proportional Allocation & Human Callout
	-- ============================================================================
	local function GetEnemyAttackersNear(loc, radius)
		local attackers = {}
		local attackerNW = 0
		local seen = {}

		for pid, enemy in pairs(State.enemies) do
			if enemy.alive and enemy.lastLoc ~= nil and (enemy.lastLoc.x ~= 0 or enemy.lastLoc.y ~= 0) and enemy.lastSeenAgo <= 6.0 then
				if J.GetDistance(enemy.lastLoc, loc) <= radius then
					seen[pid] = true
					attackers[#attackers + 1] = enemy
					attackerNW = attackerNW + enemy.nw * (enemy.hasAegis and 2.0 or 1.0)
				end
			end
		end

		local enemyTeamIds = {}
		for _, pid in ipairs(GetTeamPlayers(GetOpposingTeam()) or {}) do
			enemyTeamIds[pid] = true
		end
		for _, tp in ipairs(GetIncomingTeleports() or {}) do
			if tp ~= nil and enemyTeamIds[tp.playerid] and not seen[tp.playerid] then
				if J.GetDistance(tp.location, loc) <= radius + 400 then
					local enemy = State.enemies[tp.playerid]
					if enemy ~= nil then
						seen[tp.playerid] = true
						attackers[#attackers + 1] = enemy
						attackerNW = attackerNW + enemy.nw * (enemy.hasAegis and 2.0 or 1.0)
					end
				end
			end
		end

		return attackers, attackerNW
	end

	function S.EvaluateTowerDefense(bot, lane, building, tier)
		S.UpdateTracker()
		if bot == nil or building == nil or building:IsNull() then
			return { decision = "none", assigned = false, desire = 0, attackerCount = 0, attackerNW = 0, undefendable = false, needHuman = false }
		end

		-- First Tormentor hard lock: forbid tower defense until 1st Tormentor is killed
		if S.GetTormentorLockLevel() == "hard" then
			return { decision = "yield_tormentor", assigned = false, desire = 0, attackerCount = 0, attackerNW = 0, undefendable = false, needHuman = false }
		end

		-- Don't peel off committed Roshan or lead/HG team push to defend outer T1/T2 towers
		if tier <= 2 then
			if S.IsRoshanCommitted() then
				return { decision = "yield_roshan", assigned = false, desire = 0, attackerCount = 0, attackerNW = 0, undefendable = false, needHuman = false }
			end
			local camp = State.pushCampaign
			if camp ~= nil and camp.active and (camp.targetTier >= 3 or (camp.targetTier >= tier and not camp.isCounterPush and S.EvaluateHighGroundPush().lead >= 4000)) then
				return { decision = "skip_push_priority", assigned = false, desire = 0, attackerCount = 0, attackerNW = 0, undefendable = false, needHuman = false }
			end
		end

		local now = DotaTime()
		local turbo = common.IsTurbo()
		local cached = State.lastDefendEval[lane]
		local eval = nil
		if cached ~= nil and (now - cached.t) < 0.45 and cached.building == building then
			eval = cached.eval
		else
			local loc = building:GetLocation()
			-- Match defend/desire's 2500u scan on post-laning T2 so tower_defense NEVER returns "no_heroes"
			-- while 3-5 enemies (or Aegis pushers) sit 1800-2500u from T2 and defend/desire TPs our whole team onto a doomed T2!
			local inLaningWindow = now < (turbo and (5.5 * 60) or (11 * 60))
			local threatRadius = (not inLaningWindow and tier == 2) and 2500 or ((tier <= 2) and 1950 or 2200)
			local attackers, attackerNW = GetEnemyAttackersNear(loc, threatRadius)
			local attackerCount = #attackers
			if tier <= 3 and not inLaningWindow and attackerCount >= 1 then
				attackers, attackerNW = GetEnemyAttackersNear(loc, 2450)
				attackerCount = #attackers
				-- Catch 3-5 man outer T1/T2 pushes whose backliners are 2450-3800u behind the 2 frontliners!
				if tier <= 2 and attackerCount == 2 then
					local wideAtt, wideNW = GetEnemyAttackersNear(loc, 3800)
					if #wideAtt >= 3 then
						attackers, attackerNW, attackerCount = wideAtt, wideNW, #wideAtt
					end
				end
			end
			-- Sync T2/T3 defense with organic_macro's early lane-march warning so Pos 3/4/5 stage behind our T2/T3
			-- BEFORE 3-5 enemies arrive on top of the tower (instead of late multi-TPing after enemies are on site!).
			if (tier == 2 or tier == 3) and attackerCount == 0 and not inLaningWindow and S.GetEnemyGroupedPushThreat ~= nil then
				local grpThreat = S.GetEnemyGroupedPushThreat()
				if grpThreat ~= nil and grpThreat.active and grpThreat.lane == lane and (grpThreat.tier or 1) == tier then
					local marchLimit = (tier == 3) and 5200 or 4400
					local marchers, marchNW = {}, 0
					for _, enemy in pairs(State.enemies) do
						if enemy.alive and enemy.lastLoc ~= nil and (enemy.lastLoc.x ~= 0 or enemy.lastLoc.y ~= 0)
						and (enemy.lastSeenAgo or 999) <= 8.0 and J.GetDistance(enemy.lastLoc, loc) <= marchLimit then
							local czM = S.GetLocationControlInfo and S.GetLocationControlInfo(enemy.lastLoc) or nil
							if czM == nil or not czM.isEnemySide then
								marchers[#marchers + 1] = enemy
								marchNW = marchNW + (enemy.nw or 0) * (enemy.hasAegis and 2.0 or 1.0)
							end
						end
					end
					if #marchers >= 3 then
						attackers, attackerNW, attackerCount = marchers, marchNW, #marchers
					end
				end
			end

			local activeCamp = State.pushCampaign
			local campPrioOuter = (tier <= 2) and activeCamp ~= nil and activeCamp.active and (not activeCamp.isCounterPush) and ((activeCamp.targetTier or 0) >= tier)
			if campPrioOuter and attackerCount <= 1 then
				for dPid, dEntry in pairs(State.assignedDefenders) do
					if dEntry ~= nil and dEntry.lane == lane then State.assignedDefenders[dPid] = nil end
				end
				return { decision = "skip_push_priority", assigned = false, desire = 0, attackerCount = attackerCount, attackerNW = attackerNW, undefendable = false, needHuman = false }
			end

			-- During laning phase, let standard laning + retreat handle normal 1v1 / 2v2 lanes on T1
			if attackerCount == 0 or (inLaningWindow and tier == 1 and attackerCount <= 2) then
				if State.hg3ManDefense ~= nil and State.hg3ManDefense.lane == lane then
					State.hg3ManDefense = nil
				end
				-- Immediately release assigned defenders for this lane so FARM never stalls 2s in LANE(0.22)!
				for dPid, dEntry in pairs(State.assignedDefenders) do
					if dEntry ~= nil and dEntry.lane == lane then State.assignedDefenders[dPid] = nil end
				end
				eval = {
					decision = "no_heroes",
					attackerCount = 0,
					attackerNW = 0,
					assignedIds = {},
					undefendable = false,
					needHuman = false,
				}
			else
				local incomingAllyTp = {}
				local myTeamIds = {}
				for _, pid in ipairs(GetTeamPlayers(GetTeam()) or {}) do
					myTeamIds[pid] = true
				end
				for _, tp in ipairs(GetIncomingTeleports() or {}) do
					if tp ~= nil and myTeamIds[tp.playerid] and J.GetDistance(tp.location, loc) <= 2800 then
						incomingAllyTp[tp.playerid] = true
					end
				end

				local botResponders = {}
				local humanResponders = {}
				local botRespondNW = 0
				local humanRespondNW = 0
				local presentHumanNW = 0
				local missingHumans = {}

				-- Outer T1/T2: T2 base-to-tower corridor is ~3200-4400u (count base/T3 defenders up to 4500u for T2);
				-- T1 stays tightly capped at 3800u so distant walkers without TP never trickle-feed 2v5!
				local minEnDistPre = 99999
				for _, aPre in ipairs(attackers) do
					if aPre.lastLoc ~= nil then
						local daPre = J.GetDistance(aPre.lastLoc, loc)
						if daPre < minEnDistPre then minEnDistPre = daPre end
					end
				end
				if minEnDistPre > 90000 then minEnDistPre = 1200 end
				local enemyArriveSecPre = math.max(0, (minEnDistPre - 950) / 340.0)
				local twHpPctPre = (building.GetHealth ~= nil and building.GetMaxHealth ~= nil)
					and (building:GetHealth() / math.max(1, building:GetMaxHealth())) or 1.0
				local holdWindowSec = enemyArriveSecPre + (twHpPctPre >= 0.55 and 9.5 or (twHpPctPre >= 0.35 and 5.5 or 0.0))
				local fountainLocDef = J.GetTeamFountain()
				local closeRadius = (tier >= 3) and 7200 or ((tier == 2) and 4500 or ((attackerCount >= 2) and 3800 or 3200))
				for pid, ally in pairs(State.allies) do
					local revSec = (not ally.alive) and (ally.reviveTime or 999) or 0
					local respawnCanTP = ally.canTP or ally.hasBoT
					if not respawnCanTP and not ally.alive and ally.unit ~= nil and not ally.unit:IsNull() then
						local tpIt = ally.unit:GetItemInSlot(15)
						if tpIt ~= nil and (tpIt:GetCooldownTimeRemaining() or 999) <= (revSec + 2.0) then
							respawnCanTP = true
						end
					end
					local imminentRespawnT2 = (not ally.alive) and (tier == 2) and (twHpPctPre >= 0.35)
						and (revSec <= 10.0) and (revSec + 3.5 <= holdWindowSec)
						and (respawnCanTP or (fountainLocDef ~= nil and J.GetDistance(fountainLocDef, loc) <= 4600))
					if (ally.alive and ally.loc ~= nil) or imminentRespawnT2 then
						local aLoc = ally.alive and ally.loc or fountainLocDef
						local dist = (aLoc ~= nil) and J.GetDistance(aLoc, loc) or 4500
						local isClose = ally.alive and (dist <= closeRadius)
						local isTPing = ally.alive and (incomingAllyTp[pid] == true)
						local healthyForOuter = (not ally.alive) or (tier >= 3) or ((ally.hp or 1.0) >= 0.48)
						local canReach = healthyForOuter and (imminentRespawnT2 or isClose or isTPing or ally.canTP or (tier >= 3))
						if canReach then
							local entry = {
								pid = pid,
								ally = ally,
								dist = dist,
								isClose = isClose,
								isTPing = isTPing,
								respawnEta = imminentRespawnT2 and (revSec + 3.5) or nil,
							}
							if ally.isHuman then
								humanResponders[#humanResponders + 1] = entry
								humanRespondNW = humanRespondNW + ally.nw
								if (ally.alive and dist <= 2800) or isTPing then
									presentHumanNW = presentHumanNW + ally.nw
								else
									missingHumans[#missingHumans + 1] = ally
								end
							else
								botResponders[#botResponders + 1] = entry
								botRespondNW = botRespondNW + ally.nw
							end
						end
					end
				end

				local totalRespondNW = botRespondNW + humanRespondNW
				-- C-05 Resolution: Model defending outer tower as (1.15 - n * 0.15) heroes (NO phantom fog enemy inflation!).
				-- Weight visibly battered attackers (<55% HP, no Aegis) so 5 battered half-HP siegers do NOT scare 5 full-HP
				-- defenders into conceding T2 for free!
				local attackerPower = 0
				local attackerHasAegis = false
				local hpWeightedAttackerNW = 0
				for _, a in ipairs(attackers) do
					if a.hasAegis then attackerHasAegis = true end
					local aHp = a.hp or 1.0
					local hpNWMult = (not a.hasAegis and aHp < 0.55) and math.max(0.55, 0.50 + aHp * 0.90) or 1.0
					hpWeightedAttackerNW = hpWeightedAttackerNW + (a.nw or 0) * (a.hasAegis and 2.0 or 1.0) * hpNWMult
					attackerPower = attackerPower + S.ComputeHeroPower(a.nw, a.level, math.max(0.5, aHp)) * (a.hasAegis and 1.65 or 1.0)
				end
				local effAttackerNW, effAttackerPower, effAttackerCount = hpWeightedAttackerNW, attackerPower, attackerCount
				local responderBasePower = 0
				local responderCount = #botResponders + #humanResponders
				for _, r in ipairs(botResponders) do
					local rHp = r.respawnEta ~= nil and 1.0 or math.max(0.4, r.ally.hp)
					responderBasePower = responderBasePower + S.ComputeHeroPower(r.ally.nw, r.ally.level, rHp)
				end
				for _, r in ipairs(humanResponders) do
					local rHp = r.respawnEta ~= nil and 1.0 or math.max(0.4, r.ally.hp)
					responderBasePower = responderBasePower + S.ComputeHeroPower(r.ally.nw, r.ally.level, rHp)
				end
				local avgRespNW = (responderCount > 0) and (totalRespondNW / responderCount) or 6000
				local avgRespPow = (responderCount > 0) and (responderBasePower / responderCount) or 6000
				local towerHeroEq = (tier <= 2 and S.GetTowerHeroEquivalent ~= nil) and S.GetTowerHeroEquivalent(attackerCount) or 0
				local towerAdvantage = (tier <= 2) and math.floor(towerHeroEq * avgRespNW) or math.huge
				local towerPowerBonus = (tier <= 2) and (towerHeroEq * avgRespPow) or 0
				local responderPower = common.ApplyNumbersMultiplier(responderBasePower, responderCount, effAttackerCount) + towerPowerBonus
				local totalLeadDef = (State.totalAllyNW or 0) - (State.totalEnemyNW or 0)
				local p345RespCount = 0
				for _, r in ipairs(botResponders) do if (r.ally.pos or 5) >= 3 then p345RespCount = p345RespCount + 1 end end
				for _, r in ipairs(humanResponders) do if (r.ally.pos or 5) >= 3 then p345RespCount = p345RespCount + 1 end end
				local twHpPct = (building.GetHealth ~= nil and building.GetMaxHealth ~= nil)
					and (building:GetHealth() / math.max(1, building:GetMaxHealth())) or 1.0
				local pos1CloseToOuter = false
				for _, r in ipairs(botResponders) do if (r.ally.pos == 1) and (r.dist <= 2800 or r.isTPing) then pos1CloseToOuter = true end end
				for _, r in ipairs(humanResponders) do if (r.ally.pos == 1) and (r.dist <= 2800 or r.isTPing) then pos1CloseToOuter = true end end
				-- Behind Outer-Tower Split Doctrine: when behind (< -2.5k) vs >=3 enemies pushing outer T1/T2,
				-- Pos 3/4/5 group to wave-clear safely behind the tower while Pos 1 & Pos 2 split-push opposite lanes.
				-- Against a full 5-man march on T2 while Pos 1 is across the map (>2800u away), concede T2 and pre-stage behind T3 (`prestage_hg`)!
				local useBehind345Outer = (not inLaningWindow) and (tier <= 2) and (attackerCount >= 3)
					and not (tier == 2 and attackerCount >= 5 and not pos1CloseToOuter)
					and not (tier == 2 and attackerCount >= 5 and responderCount < attackerCount and (totalRespondNW + towerAdvantage < effAttackerNW * 0.96))
					and (totalLeadDef < -2500) and (not attackerHasAegis) and (p345RespCount >= 2) and (twHpPct >= 0.25)

				local isGroupedPush = (not inLaningWindow) and ((attackerCount >= 3) or (tier == 2 and attackerCount >= 2))
				local downHeroOuterSuicide = isGroupedPush and (tier <= 2)
					and ((attackerCount >= 4 and responderCount <= 3) or (attackerCount >= 3 and responderCount <= attackerCount - 2))
					and (totalRespondNW + towerAdvantage < effAttackerNW * 1.10)
				local enemyTeamAegis = attackerHasAegis or (S.DoesEnemyTeamHaveAegis ~= nil and S.DoesEnemyTeamHaveAegis())
				local aegisOuterSuicide = isGroupedPush and (tier <= 2) and enemyTeamAegis
					and (attackerCount >= 3 or (tier == 2 and totalLeadDef < -2500 and attackerCount >= 2))
					and (totalLeadDef < 6000 or totalRespondNW + towerAdvantage < attackerNW * 1.08)
				local nwUndefendable = (not useBehind345Outer) and isGroupedPush and (tier <= 2) and (attackerCount >= 3) and (totalRespondNW + towerAdvantage < effAttackerNW * 0.96)
				local powerUndefendable = (not useBehind345Outer) and isGroupedPush and (tier <= 2) and (attackerCount >= 3) and (responderPower < attackerPower * 0.80)

				-- Outer Tower Gathering-Speed Check (User Spec):
				-- If an outer T1/T2 tower will mathematically die BEFORE defenders can gather (`towerTTD < gatherSec + 2.5`),
				-- do NOT feed staggered onto the doomed outer tower — immediately concede T2 and pre-stage behind High Ground T3!
				local doomedBeforeGather = false
				if not inLaningWindow and tier <= 2 and attackerCount >= 2 then
					local minEnDist = 99999
					-- Realistic armor + Reinforced (50%) structure DPS: T1 (12 armor ~0.30x), T2 (16 armor ~0.25x)
					local towerDmgMult = (tier == 1) and 0.30 or 0.25
					local estTowerDps = 55
					for _, a in ipairs(attackers) do
						if a.lastLoc ~= nil then
							local da = J.GetDistance(a.lastLoc, loc)
							if da < minEnDist then minEnDist = da end
						end
						estTowerDps = estTowerDps + (45 + (a.level or 10) * 6.5 + (a.nw or 5000) * 0.0055) * towerDmgMult
					end
					if minEnDist > 90000 then minEnDist = 1200 end
					local enemyArriveSec = math.max(0, (minEnDist - 950) / 340.0)
					local twCurHp = (building.GetHealth ~= nil) and (building:GetHealth() or 1800) or 1800
					local glyphBonusSec = (tier == 2 and twHpPct >= 0.45 and GetGlyphCooldown ~= nil and GetGlyphCooldown() <= 0) and 5.0 or 0.0
					local towerTTD = enemyArriveSec + twCurHp / math.max(80, estTowerDps) + glyphBonusSec
					local etas = {}
					local remoteTpCount = 0
					local t1SwarmedZone = (tier == 1 and attackerCount >= 3 and minEnDist <= 1650)
					local function AddRespEta(r)
						local eta
						local walkEta = math.max(0, (r.dist - 900) / 340.0)
						if r.respawnEta ~= nil then eta = r.respawnEta
						elseif r.dist <= 1350 then eta = 0.0
						elseif r.isTPing then eta = 2.0
						elseif r.ally.canTP and r.dist > 2200 then
							remoteTpCount = remoteTpCount + 1
							-- Model realistic Dota 2 multi-TP channel stagger (3.5s -> 5.5s -> 6.5s -> 7.5s)
							-- and safe-TP fallback to T2 when >=3 enemies already swarm a low-HP outer T1.
							local tpEta = t1SwarmedZone
								and (7.0 + (remoteTpCount - 1) * 1.5)
								or ((remoteTpCount == 1) and 3.5 or (4.5 + (remoteTpCount - 1) * 1.0))
							eta = math.min(tpEta, walkEta)
						else eta = walkEta end
						etas[#etas + 1] = eta
					end
					for _, r in ipairs(botResponders) do AddRespEta(r) end
					for _, r in ipairs(humanResponders) do AddRespEta(r) end
					table.sort(etas)
					local needIdx = math.min(#etas, math.max(2, math.min(useBehind345Outer and 3 or 4, attackerCount)))
					local gatherSec = (needIdx >= 1 and etas[needIdx] ~= nil) and etas[needIdx] or 99.0
					local t1LocalWaveClear = (tier == 1 and attackerCount <= 2 and twHpPct >= 0.35 and etas[1] ~= nil and etas[1] <= 3.5)
					if (not t1LocalWaveClear and gatherSec >= 2.0 and towerTTD < gatherSec + 2.5) or (tier == 2 and twHpPct <= 0.12 and attackerCount >= 2) then
						doomedBeforeGather = true
					end
				end

				local t3SlotLane = (lane == LANE_TOP) and TOWER_TOP_3 or ((lane == LANE_BOT) and TOWER_BOT_3 or TOWER_MID_3)
				local t3AliveLane = (tier == 2) and (function()
					local tw3 = GetTower(GetTeam(), t3SlotLane)
					return tw3 ~= nil and not tw3:IsNull() and tw3:IsAlive()
				end)() or false
				-- Sticky T2 Concession: once an outer T2 has been conceded into `prestage_hg`, NEVER un-concede it
				-- mid-siege (e.g. when a dead support respawns in Fountain) and march defenders downhill out of HG!
				local prevUndefLane = State.undefendable[lane]
				local stickyConcededT2 = (tier == 2 and t3AliveLane and prevUndefLane ~= nil
					and prevUndefLane.tower == building and now <= (prevUndefLane.untilTime or -1)
					and attackerCount >= 2 and (twHpPct < 0.85 or totalLeadDef < -1500 or attackerCount >= 3))

				if (stickyConcededT2 or doomedBeforeGather or aegisOuterSuicide or downHeroOuterSuicide or nwUndefendable or powerUndefendable) and tier == 2 and t3AliveLane then
					State.undefendable[lane] = { untilTime = now + 14.0, tower = building }
					J.Utils.GameStates = J.Utils.GameStates or {}
					J.Utils.GameStates.undefendableTowers = State.undefendable
					local threatCorePids = (S.GetHGThreatLaneCorePids ~= nil) and S.GetHGThreatLaneCorePids(lane) or {}
					local ourAncPre = GetAncient(GetTeam())
					local ourAncPreLoc = (ourAncPre ~= nil and not ourAncPre:IsNull()) and ourAncPre:GetLocation() or nil
					local ancSafePre = (ourAncPreLoc == nil or J.Utils.CountEnemyHeroesNear(ourAncPreLoc, 1650) == 0)
						and (J.Utils.CountEnemyHeroesOnHighGround(GetTeam()) == 0)
					local preAssigned = {}
					local t3TwPre = GetTower(GetTeam(), t3SlotLane)
					local t3LocPre = (t3TwPre ~= nil and not t3TwPre:IsNull()) and t3TwPre:GetLocation() or nil
					local enemyCloseToT3 = false
					if t3LocPre ~= nil then
						for _, a in ipairs(attackers) do
							if a.lastLoc ~= nil and J.GetDistance(a.lastLoc, t3LocPre) <= 2350 then
								enemyCloseToT3 = true; break
							end
						end
					end
					for pidA, allyA in pairs(State.allies) do
						if allyA.alive and not allyA.isHuman then
							-- Outer T2 is still alive and HG is untouched: never force a Pos 1/2 core already
							-- counter-pushing outside our base (>3800u from Ancient, >3200u from T2), OR a healthy
							-- Pos 1/2 away from the doomed T2 (>2200u) while non-Aegis enemies are still >2350u from T3
							-- and T2 still has >=35% HP, to stand AFK behind an untouched T3 instead of farming/splitting!
							local farCounterCorePre = ancSafePre and (allyA.pos == 1 or allyA.pos == 2)
								and allyA.loc ~= nil and J.GetDistance(allyA.loc, loc) > 3200
								and (ourAncPreLoc == nil or J.GetDistance(allyA.loc, ourAncPreLoc) > 3800)
							local canCoreSplitFarmPre = ancSafePre and (not enemyTeamAegis) and (not enemyCloseToT3) and (twHpPct >= 0.35)
								and (allyA.pos == 1 or allyA.pos == 2) and (allyA.hp or 1.0) >= 0.60
								and allyA.loc ~= nil and J.GetDistance(allyA.loc, loc) > 2200
							if not threatCorePids[pidA] and not farCounterCorePre and not canCoreSplitFarmPre then
								preAssigned[pidA] = true
								State.assignedDefenders[pidA] = { lane = lane, untilTime = now + 2.0 }
							else
								State.assignedDefenders[pidA] = nil
							end
						end
					end
					eval = {
						decision = "prestage_hg",
						attackerCount = attackerCount,
						attackerNW = attackerNW,
						totalRespondNW = totalRespondNW,
						botRespondNW = botRespondNW,
						assignedIds = preAssigned,
						undefendable = true,
						preStageHG = true,
						needHuman = false,
					}
				elseif doomedBeforeGather or downHeroOuterSuicide or aegisOuterSuicide or nwUndefendable or powerUndefendable then
					State.undefendable[lane] = { untilTime = now + 14.0, tower = building }
					for dPid, dEntry in pairs(State.assignedDefenders) do
						if dEntry ~= nil and dEntry.lane == lane then State.assignedDefenders[dPid] = nil end
					end
					J.Utils.GameStates = J.Utils.GameStates or {}
					J.Utils.GameStates.undefendableTowers = State.undefendable

					local laneName = common.GetLaneDisplayName(lane)
					local fmt = Localization.Get('say_defend_give_up')
					local gtNow = GameTime()
					local lastGlobal = State.chatCooldown['defend_give_up_global'] or -999
					if fmt and (gtNow - lastGlobal) >= 35.0 then
						if common.SendTeamChatOnce(bot, 'defend_give_up_' .. tostring(lane), string.format(fmt, laneName), 65) then
							State.chatCooldown['defend_give_up_global'] = gtNow
						end
					end

					eval = {
						decision = "give_up",
						attackerCount = attackerCount,
						attackerNW = attackerNW,
						totalRespondNW = totalRespondNW,
						botRespondNW = botRespondNW,
						assignedIds = {},
						undefendable = true,
						needHuman = false,
					}
				else
					State.undefendable[lane] = nil
					J.Utils.GameStates = J.Utils.GameStates or {}
					J.Utils.GameStates.undefendableTowers = State.undefendable

					local needHuman = (#missingHumans > 0) and (
						(tier <= 2 and (botRespondNW + presentHumanNW + towerAdvantage < attackerNW))
						or (tier >= 3 and (botRespondNW + presentHumanNW < attackerNW))
					)

					if needHuman then
						local laneName = common.GetLaneDisplayName(lane)
						local missingNames = common.FormatPositionPlayers(missingHumans)
						local fmt = Localization.Get('say_defend_need_human')
						if fmt then
							local okFmt, msg = pcall(string.format, fmt, missingNames, laneName)
							if common.SendTeamChatOnce(bot, 'defend_need_human_' .. tostring(lane), okFmt and msg or fmt, 25) then
								pcall(bot.ActionImmediate_Ping, bot, loc.x, loc.y, false)
							end
						end
					end

					local assignedIds = {}
					local humanAlreadyThere = (presentHumanNW > 0)

					if tier >= 3 then
						local myTeamDef = GetTeam()
						local ourAncDef = GetAncient(myTeamDef)
						local enemiesAtAncDef = (ourAncDef ~= nil) and J.Utils.CountEnemyHeroesNear(ourAncDef:GetLocation(), 1650) or 0
						local behindState = S.GetBehindState()

						-- Count how many of our 3 lanes still have standing barracks (avoid leaving last lane to mega creeps)
						local unrazedAlliedLanes = 0
						for _, lnCheck in ipairs({ LANE_TOP, LANE_MID, LANE_BOT }) do
							local rSlots = common.LANE_RAX_SLOTS[lnCheck]
							local b1 = GetBarracks(myTeamDef, rSlots[1])
							local b2 = GetBarracks(myTeamDef, rSlots[2])
							if (b1 ~= nil and b1:IsAlive()) or (b2 ~= nil and b2:IsAlive()) then
								unrazedAlliedLanes = unrazedAlliedLanes + 1
							end
						end

						-- Check if we have at least one distant farming Pos 1/2 carry who can safely keep farming
						local hasDistantFarmingCarry = false
						for _, r in ipairs(botResponders) do
							if r.ally.pos <= 2 and r.dist > 2800 then
								hasDistantFarmingCarry = true
								break
							end
						end

						-- Manageable-deficit 3-man High-Ground defense:
						-- ONLY when <=2 enemy split-pushers poke our T3; against 3-5 enemies sieging our base,
						-- ALWAYS commit ALL 5 defenders (`must_defend`) so our farmed Pos 1/2 never watch HG fall 3v5!
						local use3ManHG = (tier == 3)
							and (attackerCount <= 2)
							and (enemiesAtAncDef == 0)
							and behindState.manageableDeficit
							and ((#botResponders + #humanResponders) >= 4)
							and (unrazedAlliedLanes >= 2)
							and hasDistantFarmingCarry

						if use3ManHG then
							local slotsNeeded = math.max(1, 3 - (humanAlreadyThere and #humanResponders or 0))
							table.sort(botResponders, function(x, y)
								local px = x.dist + ((x.ally.pos <= 2 and x.dist > 2800) and 6500 or (x.ally.pos <= 2 and 600 or 0))
								local py = y.dist + ((y.ally.pos <= 2 and y.dist > 2800) and 6500 or (y.ally.pos <= 2 and 600 or 0))
								return px < py
							end)
							for idx = 1, math.min(slotsNeeded, #botResponders) do
								local r = botResponders[idx]
								assignedIds[r.pid] = true
								State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
							end
							-- Never exclude a core who is ALREADY standing right next to the threatened T3 (<=2400u)!
							for _, r in ipairs(botResponders) do
								if not assignedIds[r.pid] and r.dist <= 2400 then
									assignedIds[r.pid] = true
									State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
								end
							end
							State.hg3ManDefense = {
								active = true,
								lane = lane,
								assignedIds = assignedIds,
								untilTime = now + 2.0,
							}
							eval = {
								decision = "defend_hg_3man",
								attackerCount = attackerCount,
								attackerNW = attackerNW,
								totalRespondNW = totalRespondNW,
								botRespondNW = botRespondNW,
								assignedIds = assignedIds,
								undefendable = false,
								needHuman = false,
							}
						else
							-- C-02 Dual-Core HG Split-Push Exemption: during an unengaged T3 siege (Ancient safe), keep TP-ready
							-- Pos 1 & Pos 2 split-pushing the other two lanes while Pos 3/4/5 hold HG (TP home on breach/combat/defense!)
							local threatCorePids = (tier == 3 and enemiesAtAncDef == 0 and S.GetHGThreatLaneCorePids ~= nil)
								and S.GetHGThreatLaneCorePids(lane) or {}
							local hasExemptCore = false
							for _, r in ipairs(botResponders) do
								if not threatCorePids[r.pid] then
									assignedIds[r.pid] = true
									State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
								else
									hasExemptCore = true
									State.assignedDefenders[r.pid] = nil
								end
							end
							if hasExemptCore then
								State.hg3ManDefense = { active = true, lane = lane, assignedIds = assignedIds, untilTime = now + 2.0 }
							else
								State.hg3ManDefense = nil
							end
							eval = {
								decision = hasExemptCore and "defend_hg_3man" or "must_defend",
								attackerCount = attackerCount,
								attackerNW = attackerNW,
								totalRespondNW = totalRespondNW,
								botRespondNW = botRespondNW,
								assignedIds = assignedIds,
								undefendable = false,
								needHuman = needHuman,
							}
						end
					elseif effAttackerCount <= 2 then
						local behindMid = S.IsBehindMidGame()
						local carryPullPenalty = behindMid and 3600 or 2200
						table.sort(botResponders, function(x, y)
							local sx = x.dist + ((x.ally.pos <= 2 and not x.isClose) and carryPullPenalty or 0)
							local sy = y.dist + ((y.ally.pos <= 2 and not y.isClose) and carryPullPenalty or 0)
							return sx < sy
						end)

						local assignedNW = humanAlreadyThere and humanRespondNW or 0
						local assignedCount = humanAlreadyThere and #humanResponders or 0
						local behindOuterNoFarP1 = (not inLaningWindow) and (tier <= 2) and (totalLeadDef < -2500)
						local campSqDef = (tier <= 2 and State.pushCampaign ~= nil and State.pushCampaign.active and not State.pushCampaign.isCounterPush) and State.pushCampaign.pushSquad or nil
						for _, r in ipairs(botResponders) do
							local skipFarP1 = behindOuterNoFarP1 and (r.ally.pos == 1) and (r.dist > 3200) and (#botResponders >= 2)
							local skipPushCarry = campSqDef ~= nil and campSqDef[r.pid] == true and (r.ally.pos == 1 or r.ally.hasAegis) and (r.dist > 2600) and (#botResponders >= 2)
							if not skipFarP1 and not skipPushCarry and (assignedNW + towerAdvantage < effAttackerNW or assignedCount < effAttackerCount) then
								assignedIds[r.pid] = true
								assignedNW = assignedNW + r.ally.nw
								assignedCount = assignedCount + 1
								State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
							end
						end

						local waitHuman = needHuman and (not humanAlreadyThere) and (botRespondNW + towerAdvantage < attackerNW)
						eval = {
							decision = waitHuman and "wait_human" or "defend_proportional",
							attackerCount = attackerCount,
							attackerNW = attackerNW,
							totalRespondNW = totalRespondNW,
							botRespondNW = botRespondNW,
							assignedIds = assignedIds,
							undefendable = false,
							needHuman = needHuman,
						}
					elseif useBehind345Outer then
						-- Assign Pos 3/4/5 (plus any Pos 1/2 already literally on the tower <=1350u) to hold & wave-clear outer T1/T2;
						-- keep Pos 1 & Pos 2 outside 1350u free to push opposite lanes for tower trade and TP at fight onset!
						for _, r in ipairs(botResponders) do
							if (r.ally.pos or 5) >= 3 or r.dist <= 1350 then
								assignedIds[r.pid] = true
								State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
							else
								State.assignedDefenders[r.pid] = nil
							end
						end
						eval = {
							decision = "defend_behind_345",
							attackerCount = attackerCount,
							attackerNW = attackerNW,
							totalRespondNW = totalRespondNW,
							botRespondNW = botRespondNW,
							assignedIds = assignedIds,
							undefendable = false,
							needHuman = false,
						}
					else
						local waitHuman = needHuman and (not humanAlreadyThere) and (botRespondNW + towerAdvantage < attackerNW)
						if not waitHuman then
							for _, r in ipairs(botResponders) do
								assignedIds[r.pid] = true
								State.assignedDefenders[r.pid] = { lane = lane, untilTime = now + 2.0 }
							end
						end
						eval = {
							decision = waitHuman and "wait_human" or "defend_group",
							attackerCount = attackerCount,
							attackerNW = attackerNW,
							totalRespondNW = totalRespondNW,
							botRespondNW = botRespondNW,
							assignedIds = assignedIds,
							undefendable = false,
							needHuman = needHuman,
						}
					end
				end
			end

			State.lastDefendEval[lane] = { t = now, building = building, eval = eval }
		end

		local pid = bot:GetPlayerID()
		local isAssigned = eval.assignedIds ~= nil and eval.assignedIds[pid] == true
		local desire = 0
		if eval.decision == "must_defend" then
			desire = 0.96
		elseif eval.decision == "defend_hg_3man" then
			desire = isAssigned and 0.96 or 0
		elseif eval.decision == "prestage_hg" then
			desire = isAssigned and 0.92 or 0
		elseif (eval.decision == "defend_group" or eval.decision == "defend_behind_345") and isAssigned then
			desire = 0.90
		elseif eval.decision == "defend_proportional" and isAssigned then
			desire = 0.84
		elseif eval.decision == "wait_human" then
			desire = 0
		end

		-- Don't trap a near-dead bot (<28% HP, e.g. exiting Roshan at 4% HP!) in 0.96 defend oscillation
		-- when the Ancient itself isn't under direct attack: let them heal 6s at fountain first!
		local ourAncCheck = GetAncient(GetTeam())
		local ancientThreatened = ourAncCheck ~= nil and J.Utils.CountEnemyHeroesNear(ourAncCheck:GetLocation(), 1600) >= 1
		if tier <= 3 and not ancientThreatened and desire > 0 and J.GetHP(bot) < 0.28 then
			desire = desire * 0.45
		end

		return {
			decision = eval.decision,
			assigned = isAssigned,
			desire = desire,
			attackerCount = eval.attackerCount or 0,
			attackerNW = eval.attackerNW or 0,
			undefendable = eval.undefendable == true,
			preStageHG = eval.preStageHG == true,
			needHuman = eval.needHuman == true,
		}
	end

	function S.IsTowerUndefendable(tower)
		if tower == nil or tower:IsNull() then return false end
		local now = DotaTime()
		for _, entry in pairs(State.undefendable) do
			if entry ~= nil and entry.untilTime ~= nil and now <= entry.untilTime then
				if entry.tower == tower then
					return true
				end
			end
		end
		return false
	end

	-- True if `loc` sits near any outer tower currently conceded as undefendable (stops attack-rally from overriding give_up!).
	function S.IsLocationNearUndefendableTower(loc, radius)
		if loc == nil then return false end
		local now = DotaTime()
		local r = radius or 2000
		for _, entry in pairs(State.undefendable) do
			if entry ~= nil and entry.untilTime ~= nil and now <= entry.untilTime
			and entry.tower ~= nil and not entry.tower:IsNull() then
				local tLoc = entry.tower:GetLocation()
				if tLoc ~= nil and J.GetDistance(loc, tLoc) <= r then
					return true
				end
			end
		end
		return false
	end

	-- Map-symmetric High-Ground elevation guard: true when `bot` is standing on our own base High Ground plateau
	-- and `targetLoc` drops downhill onto low ground outside our T3 ramps.
	function S.IsDroppingOffOwnHighGround(bot, targetLoc)
		if bot == nil or bot:IsNull() or targetLoc == nil then return false end
		local ourAnc = GetAncient(GetTeam())
		if ourAnc == nil or ourAnc:IsNull() then return false end
		local ancLoc = ourAnc:GetLocation()
		local botLoc = bot:GetLocation()
		if ancLoc == nil or botLoc == nil then return false end
		local myAncD = J.GetDistance(botLoc, ancLoc)
		if GetHeightLevel ~= nil then
			local ancH = GetHeightLevel(ancLoc)
			if GetHeightLevel(targetLoc) >= ancH then return false end
			return myAncD <= 3200 and (GetHeightLevel(botLoc) >= ancH or (myAncD <= 3150 and J.GetDistance(targetLoc, ancLoc) > myAncD + 80))
		end
		return myAncD <= 2550 and J.GetDistance(targetLoc, ancLoc) > 2750
	end

	function S.IsAssignedDefender(bot)
		if bot == nil then return false end
		local pid = bot:GetPlayerID()
		local entry = State.assignedDefenders[pid]
		return entry ~= nil and DotaTime() <= (entry.untilTime or -1)
	end

	function S.IsHighGround3ManActive()
		return State.hg3ManDefense ~= nil
			and State.hg3ManDefense.active == true
			and DotaTime() <= (State.hg3ManDefense.untilTime or -1)
	end

	-- Count alive healthy teammates outside `minDist` of `loc` who are ACTIVELY teleporting in to `loc` (<=2400u),
	-- OR (only when `includeReadyTP == true`, i.e. an HG defender was just hit on HG plateau!) have TP off cooldown
	-- outside Fountain so defenders counter-attack on Tick 1 while split-pushing cores TP home (R12C).
	function S.CountTPReadyAlliesOutside(loc, minDist, includeReadyTP)
		if loc == nil then return 0 end
		S.UpdateTracker()
		local myTeam = GetTeam()
		local rMin = minDist or 1650
		local ftnLoc = J.GetTeamFountain()
		local incoming = {}
		for _, tp in ipairs(GetIncomingTeleports() or {}) do
			if tp ~= nil and tp.playerid ~= nil and GetTeamForPlayer(tp.playerid) == myTeam
			and tp.location ~= nil and J.GetDistance(tp.location, loc) <= 2400 then
				incoming[tp.playerid] = true
			end
		end
		local cnt = 0
		for pid, al in pairs(State.allies) do
			if al.alive and al.loc ~= nil and (al.hp or 1.0) >= 0.45 and J.GetDistance(al.loc, loc) > rMin then
				local inOwnFtn = (ftnLoc ~= nil and J.GetDistance(al.loc, ftnLoc) <= 1050)
				if incoming[pid] or (includeReadyTP == true and al.canTP and not inOwnFtn) then
					cnt = cnt + 1
				end
			end
		end
		return cnt
	end

	-- Call out outside human teammates (supports 0..5 humans!) in team chat + ping the instant combat breaks out
	-- on our High Ground or defended tower so humans know to TP home immediately while defenders counter-attack!
	function S.CallHumanToActiveFight(bot, lane, hubLoc, tier)
		if bot == nil or bot:IsNull() or hubLoc == nil then return false end
		S.UpdateTracker()
		local myTeam = GetTeam()
		local incoming = {}
		for _, tp in ipairs(GetIncomingTeleports() or {}) do
			if tp ~= nil and tp.playerid ~= nil and GetTeamForPlayer(tp.playerid) == myTeam
			and tp.location ~= nil and J.GetDistance(tp.location, hubLoc) <= 3200 then
				incoming[tp.playerid] = true
			end
		end
		local outsideHumans = {}
		for pid, al in pairs(State.allies) do
			if al.alive and al.isHuman and al.loc ~= nil and not incoming[pid]
			and J.GetDistance(al.loc, hubLoc) > 1650 then
				outsideHumans[#outsideHumans + 1] = al
			end
		end
		if #outsideHumans == 0 then return false end
		local laneName = common.GetLaneDisplayName(lane)
		local missingNames = common.FormatPositionPlayers(outsideHumans)
		local fmt = Localization.Get('say_hg_fight_need_human')
		if not fmt then return false end
		local okFmt, msg = pcall(string.format, fmt, laneName, missingNames)
		if common.SendTeamChatOnce(bot, 'hg_fight_human_' .. tostring(lane), okFmt and msg or fmt, 18) then
			pcall(bot.ActionImmediate_Ping, bot, hubLoc.x, hubLoc.y, true)
			return true
		end
		return false
	end

	-- Team-shared sticky High-Ground focus-fire target selector:
	-- Ensures all HG defenders (especially the 3-man HG squad) coordinate stuns, nukes, and attacks onto
	-- the EXACT SAME killable/exposed enemy stepping onto High Ground or hitting T3/Barracks!
	function S.GetHighGroundFocusTarget(bot, lane, hubLoc)
		if bot == nil or hubLoc == nil then return nil end
		S.UpdateTracker()
		local now = DotaTime()
		local myTeam = GetTeam()
		local ourAnc = GetAncient(myTeam)
		local ourAncLoc = ourAnc and ourAnc:GetLocation() or nil

		local function IsUnkillableImmune(u)
			return u:HasModifier('modifier_abaddon_borrowed_time')
				or u:HasModifier('modifier_necrolyte_reapers_scythe')
				or u:HasModifier('modifier_skeleton_king_reincarnation_scepter_active')
				or u:HasModifier('modifier_ursa_enrage')
				or u:HasModifier('modifier_item_aeon_disk_buff')
				or u:HasModifier('modifier_oracle_false_promise_timer')
				or u:HasModifier('modifier_dazzle_shallow_grave')
		end

		local prev = State.hgFocusTarget[lane]
		local stickyPid = nil
		if prev ~= nil and now <= (prev.lockUntil or -1) and prev.unit ~= nil and J.IsValidHero(prev.unit) and prev.unit:IsAlive() then
			if J.CanBeAttacked(prev.unit) and not prev.unit:IsInvulnerable() and not IsUnkillableImmune(prev.unit) then
				if GetUnitToLocationDistance(prev.unit, hubLoc) <= 1450 then
					stickyPid = prev.pid
				end
			end
		end

		local enemies = J.GetEnemiesNearLoc(hubLoc, 1650) or {}
		local validPool, hasNonTankTarget, hasNonReflectTarget, hasNonMagicImmTarget = {}, false, false, false
		for _, e in ipairs(enemies) do
			if J.IsValidHero(e) and not J.IsSuspiciousIllusion(e) and e:IsAlive() and J.CanBeAttacked(e) and not e:IsInvulnerable() then
				local hpP = J.GetHP(e)
				local curH = math.max(1, e:GetHealth() or 1000)
				local arm = math.max(0, (e.GetArmor and e:GetArmor()) or 0)
				local ehp = curH * (1.0 + 0.06 * arm)
				local refl = e:HasModifier('modifier_item_blade_mail_reflect')
				local mImm = e:IsMagicImmune()
				if not refl then hasNonReflectTarget = true end
				if not mImm then hasNonMagicImmTarget = true end
				if not refl and not (ehp >= 5500 and hpP >= 0.65) then hasNonTankTarget = true end
				validPool[#validPool + 1] = { u = e, hpPct = hpP, curHP = curH, ehp = ehp, refl = refl, mImm = mImm }
			end
		end
		local bestTarget = nil
		local bestScore = -999999
		for _, rec in ipairs(validPool) do
			local e, hpPct, curHP, physEHP = rec.u, rec.hpPct, rec.curHP, rec.ehp
			local dHub = GetUnitToLocationDistance(e, hubLoc)
			local score = 0

			-- Heavily prioritize enemies actually ON our High Ground elevation or inside immediate T3 reach (<=680u);
			-- penalize low-ground backliners >780u away so short-range defenders never walk down our T3 ramp 1v4!
			local ancH = (ourAncLoc ~= nil and GetHeightLevel ~= nil) and GetHeightLevel(ourAncLoc) or nil
			local eLocHG = e:GetLocation()
			local onHG = (ancH ~= nil and eLocHG ~= nil and GetHeightLevel(eLocHG) >= ancH and ourAncLoc ~= nil and GetUnitToLocationDistance(e, ourAncLoc) <= 3200)
				or (ancH == nil and ourAncLoc ~= nil and GetUnitToLocationDistance(e, ourAncLoc) <= 2800)
			if onHG or dHub <= 680 then
				score = score + 440
			elseif ancH ~= nil and eLocHG ~= nil and GetHeightLevel(eLocHG) < ancH and dHub > 780 then
				score = score - 280
			elseif dHub > 1350 then
				score = score - 340
			end

			-- Strongly prefer killable / burst-able glass cannons over full-HP raid-boss tanks
			score = score + (1 - hpPct) * 650 + (2400 / math.max(700, curHP)) * 340
			if e:IsChanneling() then score = score + 680 end

			local atkRange = (e.GetAttackRange and e:GetAttackRange()) or 150
			local atkDmg = (e.GetAttackDamage and e:GetAttackDamage()) or 60
			local eRec = State.enemies[e:GetPlayerID()]
			local eNW = (eRec ~= nil and eRec.nw) or 0
			local isRaidTank = (physEHP >= 5500 and hpPct >= 0.65)

			-- High-DPS ranged/squishy cores firing freely from backline get top priority (scaled by actual DPS + core role)
			if not rec.refl and not isRaidTank then
				local isCoreThreat = J.IsCore(e) or atkDmg >= 140
				if isCoreThreat and ((atkRange >= 400 and (eNW >= 9500 or atkDmg >= 140)) or (physEHP <= 4200 and atkDmg >= 135)) then
					score = score + 380 + math.min(260, math.max(0, atkDmg - 90) * 2.2) + (J.IsCore(e) and 140 or 0)
				elseif eNW >= 8000 and (curHP <= 2600 or hpPct < 0.72) then
					score = score + 180
				end
			end

			-- Avoid suiciding team focus into active damage-reflect, magic-immune, or full-HP raid tanks when squishy threats exist!
			if rec.refl and hasNonReflectTarget then score = score - 980 end
			if rec.mImm and hpPct > 0.30 and hasNonMagicImmTarget then score = score - 520 end
			if isRaidTank and hasNonTankTarget then score = score - 440 end

			-- Punish enemies actively hitting our T3/Barracks/Ancient (reduced when it's a reflecting/BKB raid tank baiting focus)
			local atkT = e:GetAttackTarget()
			if atkT ~= nil and not atkT:IsNull() and atkT:IsBuilding() and atkT:GetTeam() == myTeam then
				score = score + ((rec.refl or (isRaidTank and rec.mImm)) and 50 or 260)
			end

			if IsUnkillableImmune(e) then
				score = score - 1800
			end

			if stickyPid ~= nil and e:GetPlayerID() == stickyPid and not rec.refl then
				score = score + 220
			end

			if score > bestScore then
				bestScore = score
				bestTarget = e
			end
		end

		if bestTarget ~= nil then
			State.hgFocusTarget[lane] = {
				unit = bestTarget,
				pid = bestTarget:GetPlayerID(),
				lockUntil = now + 2.2,
			}
		else
			State.hgFocusTarget[lane] = nil
		end
		return bestTarget
	end
end

return M
