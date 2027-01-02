--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]
-- Lua Library inline imports
local function __TS__StringIncludes(self, searchString, position)
    if not position then
        position = 1
    else
        position = position + 1
    end
    local index = string.find(self, searchString, position, true)
    return index ~= nil
end

local function __TS__ArraySome(self, callbackfn, thisArg)
    for i = 1, #self do
        if callbackfn(thisArg, self[i], i - 1, self) then
            return true
        end
    end
    return false
end

local function __TS__ArrayFilter(self, callbackfn, thisArg)
    local result = {}
    local len = 0
    for i = 1, #self do
        if callbackfn(thisArg, self[i], i - 1, self) then
            len = len + 1
            result[len] = self[i]
        end
    end
    return result
end

local function __TS__ArraySort(self, compareFn)
    if compareFn ~= nil then
        table.sort(
            self,
            function(a, b) return compareFn(nil, a, b) < 0 end
        )
    else
        table.sort(self)
    end
    return self
end
-- End of Lua Library inline imports
local ____exports = {}
local ConsiderPingedDefend, setDefendReason, getIncomingAllyTpPids, okLoc, Localization
local jmz = require(GetScriptDirectory().."/FunLib/jmz_func")
local Strategy = require(GetScriptDirectory().."/FunLib/aba_strategy")
local ____dota = require(GetScriptDirectory().."/ts_libs/dota/index")
local Barracks = ____dota.Barracks
local BotActionDesire = ____dota.BotActionDesire
local BotMode = ____dota.BotMode
local BotModeDesire = ____dota.BotModeDesire
local Lane = ____dota.Lane
local Tower = ____dota.Tower
local ____native_2Doperators = require(GetScriptDirectory().."/ts_libs/utils/native-operators")
local add = ____native_2Doperators.add
local ____cache = require(GetScriptDirectory().."/FunLib/defend/cache")
local BASE_THREAT_HOLD = ____cache.BASE_THREAT_HOLD
local BASE_THREAT_RADIUS = ____cache.BASE_THREAT_RADIUS
local getDefendState = ____cache.getDefendState
local GetHighGroundEdgeWaitPoint = ____cache.GetHighGroundEdgeWaitPoint
local IsBaseThreatActive = ____cache.IsBaseThreatActive
local IsValidBuildingTarget = ____cache.IsValidBuildingTarget
local MAX_DESIRE_CAP = ____cache.MAX_DESIRE_CAP
local nTeam = ____cache.nTeam
local PING_DELTA = ____cache.PING_DELTA
local setBaseThreatUntil = ____cache.setBaseThreatUntil
local updateDefendGameStateCache = ____cache.updateDefendGameStateCache
local updateDefendLocationStateCache = ____cache.updateDefendLocationStateCache
local updateDefendUnitStateCache = ____cache.updateDefendUnitStateCache
local ____threat_buildings = require(GetScriptDirectory().."/FunLib/defend/threat_buildings")
local GetFurthestBuildingOnLane = ____threat_buildings.GetFurthestBuildingOnLane
local GetThreatenedLane = ____threat_buildings.GetThreatenedLane
local ShouldDefend = ____threat_buildings.ShouldDefend
local WeightedEnemiesAroundLocation = ____threat_buildings.WeightedEnemiesAroundLocation
function ConsiderPingedDefend(bot, lane, desire, building, tier, nEffAllies, nEnemies)
    local gameState = updateDefendGameStateCache()
    if gameState.isLaningPhase or gameState.aliveAllyCount == 0 then
        return
    end
    if not IsValidBuildingTarget(building) then
        return
    end
    if tier < 2 or desire <= 0.5 then
        return
    end
    if not ShouldDefend(bot, building, 1600) then
        return
    end
    jmz.Utils.GameStates = jmz.Utils.GameStates or ({})
    jmz.Utils.GameStates.defendPings = jmz.Utils.GameStates.defendPings or ({pingedTime = -100})
    local defendPings = jmz.Utils.GameStates.defendPings
    if nEffAllies >= 1 and nEffAllies >= nEnemies then
        return
    end
    if GameTime() - defendPings.pingedTime <= 6 then
        return
    end
    local saferLoc = add(
        jmz.AdjustLocationWithOffsetTowardsFountain(
            building:GetLocation(),
            850
        ),
        RandomVector(50)
    )
    local retreaters = jmz.GetRetreatingAlliesNearLoc(saferLoc, 1600)
    if #retreaters == 0 then
        bot:ActionImmediate_Chat(
            Localization.Get("say_come_def"),
            false
        )
        bot:ActionImmediate_Ping(saferLoc.x, saferLoc.y, false)
        defendPings.pingedTime = GameTime()
        defendPings.lane = lane
    end
end
function setDefendReason(bot, lane, reason)
    local map = bot._defendReasons or ({})
    map[lane] = reason
    bot._defendReasons = map
    bot._defendReason = reason
end
function getIncomingAllyTpPids(targetLoc, radius, now)
    local inTp = {}
    local allyIds = GetTeamPlayers(nTeam) or ({})
    local isAllyPid = {}
    for ____, pid in ipairs(allyIds) do
        isAllyPid[pid] = true
    end
    for ____, tp in ipairs(GetIncomingTeleports() or ({})) do
        if tp and tp.playerid ~= nil and isAllyPid[tp.playerid] and tp.location and jmz.GetDistance(tp.location, targetLoc) <= radius then
            inTp[tp.playerid] = true
        end
    end
    do
        local i = 1
        while i <= #allyIds do
            local m = GetTeamMember(i)
            if m and not m:IsNull() and m:IsAlive() and not m:IsIllusion() then
                local issuedAt = m._tpIssuedAt
                local issuedLoc = m._tpIssuedLoc
                if issuedAt ~= nil and issuedLoc ~= nil then
                    local age = now - issuedAt
                    if age >= -0.05 and age <= 4.5 and jmz.GetDistance(issuedLoc, targetLoc) <= radius then
                        local mChan = m
                        local ____mChan_IsChanneling_0
                        if mChan.IsChanneling then
                            ____mChan_IsChanneling_0 = mChan:IsChanneling()
                        else
                            ____mChan_IsChanneling_0 = false
                        end
                        local isChan = ____mChan_IsChanneling_0
                        if age <= 0.65 or isChan or m:HasModifier("modifier_teleporting") then
                            inTp[m:GetPlayerID()] = true
                        end
                    end
                end
            end
            i = i + 1
        end
    end
    return inTp
end
function ____exports.GetDefendDesireHelper(bot, lane)
    if bot.laneToDefend == nil then
        bot.laneToDefend = lane
    end
    if bot.DefendLaneDesire == nil then
        bot.DefendLaneDesire = {0, 0, 0}
    end
    local gameState = updateDefendGameStateCache()
    local locationState = updateDefendLocationStateCache()
    local unitState = updateDefendUnitStateCache()
    local team = gameState.team
    local ancient = gameState.ourAncient
    local ds = getDefendState(bot)
    ds.defendLoc = locationState.laneFronts[lane]
    local distanceToDefendLoc = GetUnitToLocationDistance(bot, ds.defendLoc)
    local botLevel = bot:GetLevel()
    if bot:GetAssignedLane() ~= lane and distanceToDefendLoc > 3000 and (jmz.GetPosition(bot) == 1 and botLevel < 6 or jmz.GetPosition(bot) == 2 and botLevel < 6 or jmz.GetPosition(bot) == 3 and botLevel < 5 or jmz.GetPosition(bot) == 4 and botLevel < 4 or jmz.GetPosition(bot) == 5 and botLevel < 4) then
        return BotModeDesire.None
    end
    if botLevel < 3 then
        return BotModeDesire.None
    end
    if Strategy.GetTormentorLockLevel() == "hard" then
        setDefendReason(bot, lane, "yield_tormentor_hard")
        return BotModeDesire.None
    end
    local furthestBuilding, urgentMul, buildingTier = unpack(GetFurthestBuildingOnLane(lane))
    if not IsValidBuildingTarget(furthestBuilding) then
        return BotModeDesire.None
    end
    local defenseEval = Strategy.EvaluateTowerDefense(bot, lane, furthestBuilding, buildingTier)
    if defenseEval.decision == "give_up" or defenseEval.decision == "wait_human" or defenseEval.decision == "yield_tormentor" or defenseEval.decision == "yield_roshan" or defenseEval.decision == "skip_push_priority" then
        setDefendReason(bot, lane, defenseEval.decision)
        return BotModeDesire.None
    end
    if (defenseEval.decision == "defend_proportional" or defenseEval.decision == "defend_behind_345" or defenseEval.decision == "prestage_hg" or defenseEval.decision == "defend_hg_3man") and not defenseEval.assigned then
        setDefendReason(bot, lane, "skip_unassigned_farm")
        return BotModeDesire.None
    end
    local isPrestageHG = defenseEval.decision == "prestage_hg" and defenseEval.assigned
    local recentlyHit = bot:WasRecentlyDamagedByAnyHero(5) or bot:WasRecentlyDamagedByTower(5)
    local threatenedLane = GetThreatenedLane()
    local panic = {active = false, floor = 0}
    local enemiesAtAncient = ancient ~= nil and jmz.Utils.CountEnemyHeroesNear(
        ancient:GetLocation(),
        BASE_THREAT_RADIUS
    ) or 0
    local enemiesOnHG = jmz.Utils.CountEnemyHeroesOnHighGround(gameState.team)
    local allowHGPanic = enemiesAtAncient >= 1 or buildingTier >= 4 or defenseEval.decision ~= "defend_hg_3man" or defenseEval.assigned
    local t4aEarly = GetTower(nTeam, Tower.Base1)
    local t4bEarly = GetTower(nTeam, Tower.Base2)
    local aliveT4Count = (IsValidBuildingTarget(t4aEarly) and 1 or 0) + (IsValidBuildingTarget(t4bEarly) and 1 or 0)
    local ourRazedLanes = 0
    local raxPairs = {{Barracks.TopMelee, Barracks.TopRanged}, {Barracks.MidMelee, Barracks.MidRanged}, {Barracks.BotMelee, Barracks.BotRanged}}
    for ____, ____value in ipairs(raxPairs) do
        local mSlot = ____value[1]
        local rSlot = ____value[2]
        if not IsValidBuildingTarget(GetBarracks(nTeam, mSlot)) and not IsValidBuildingTarget(GetBarracks(nTeam, rSlot)) then
            ourRazedLanes = ourRazedLanes + 1
        end
    end
    local creepsNearAncient = 0
    local creepsInsideBase = 0
    if ancient ~= nil then
        for ____, u in ipairs(unitState.enemyCreeps) do
            if jmz.IsValid(u) then
                local dAnc = GetUnitToUnitDistance(ancient, u)
                if dAnc <= 1550 then
                    creepsNearAncient = creepsNearAncient + 1
                end
                if dAnc <= 2450 then
                    creepsInsideBase = creepsInsideBase + 1
                end
            end
        end
    end
    local ancientHpNow = ancient ~= nil and jmz.GetHP(ancient) or 1
    local ancientHitByCreep = false
    if ancient ~= nil then
        local curAncHpAbs = ancient:GetHealth()
        local prevAncHpAbs = ancient._prevHpCheck
        local nowDef = DotaTime()
        if prevAncHpAbs ~= nil and prevAncHpAbs - curAncHpAbs > 10 then
            ancient._lastHpDropAt = nowDef
        end
        ancient._prevHpCheck = curAncHpAbs
        local lastDropAt = ancient._lastHpDropAt or -100
        ancientHitByCreep = nowDef - lastDropAt <= 4 and creepsNearAncient >= 1
    end
    local bareMegaGuardNeeded = ancient ~= nil and aliveT4Count == 0 and creepsInsideBase >= 2 and (ourRazedLanes >= 2 or ancientHpNow < 0.55)
    local ancientCreepEmergency = ancient ~= nil and enemiesAtAncient == 0 and (bareMegaGuardNeeded or aliveT4Count == 0 and (creepsNearAncient >= 2 or ancientHitByCreep) or aliveT4Count <= 1 and (creepsNearAncient >= 4 or ancientHitByCreep and ancientHpNow < 0.92))
    local laneCanTakeHGPanic = enemiesAtAncient >= 1 or buildingTier >= 3 or defenseEval.attackerCount >= 1
    if allowHGPanic and laneCanTakeHGPanic and (enemiesOnHG >= 1 or enemiesAtAncient >= 1 or buildingTier >= 3 and defenseEval.attackerCount >= 1) then
        if lane ~= threatenedLane and not (buildingTier >= 3 and defenseEval.attackerCount >= 1) then
            return BotModeDesire.VeryLow
        end
        if enemiesAtAncient >= 1 or buildingTier >= 4 then
            setBaseThreatUntil(DotaTime() + BASE_THREAT_HOLD)
        end
        local targetAnchor = enemiesAtAncient >= 1 and ancient ~= nil and jmz.AdjustLocationWithOffsetTowardsFountain(
            ancient:GetLocation(),
            250
        ) or GetHighGroundEdgeWaitPoint(nTeam, lane)
        panic = {active = true, floor = 0.96, forceLoc = targetAnchor}
        bot.laneToDefend = lane
        if enemiesAtAncient >= 1 or buildingTier >= 4 then
            local enemyTeamIds = GetTeamPlayers(gameState.enemyTeam)
            local incoming = __TS__ArrayFilter(
                GetIncomingTeleports(),
                function(____, tp)
                    if not tp then
                        return false
                    end
                    local isEnemy = __TS__ArraySome(
                        enemyTeamIds,
                        function(____, id) return id == tp.playerid end
                    )
                    local tpLaneLoc = threatenedLane == Lane.Top and GetLaneFrontLocation(nTeam, Lane.Top, 0) or (threatenedLane == Lane.Bot and GetLaneFrontLocation(nTeam, Lane.Bot, 0) or GetLaneFrontLocation(nTeam, Lane.Mid, 0))
                    return not isEnemy and jmz.GetDistance(tp.location, tpLaneLoc) <= 3000
                end
            )
            if #incoming >= 1 then
                setBaseThreatUntil(DotaTime() + BASE_THREAT_HOLD + 4)
            end
        end
    elseif ancientCreepEmergency and ancient ~= nil and (lane == threatenedLane or buildingTier >= 4 and lane == Lane.Mid) then
        local aliveEnemiesDef = jmz.GetNumOfAliveHeroes(true)
        local needCreepDefenders = aliveEnemiesDef <= 2 and ancientHpNow >= 0.3 and 1 or ((ancientHpNow < 0.42 and creepsNearAncient >= 4 or creepsNearAncient >= 10) and 3 or ((ancientHpNow < 0.6 or creepsNearAncient >= 6) and 2 or 1))
        local ancLoc = ancient:GetLocation()
        local inTpAnc = getIncomingAllyTpPids(
            ancLoc,
            2800,
            DotaTime()
        )
        local candidates = {}
        do
            local i = 1
            while i <= #GetTeamPlayers(nTeam) do
                local m = GetTeamMember(i)
                if m and not m:IsNull() and m:IsAlive() and not m:IsIllusion() then
                    local pid = m:GetPlayerID()
                    local d = GetUnitToLocationDistance(m, ancLoc)
                    local tp = jmz.GetItem2(m, "item_tpscroll")
                    local p = jmz.GetPosition(m)
                    local isInTp = inTpAnc[pid] == true
                    local hasAegis = ancientHpNow >= 0.45 and m:FindItemSlot("item_aegis") >= 0
                    local rolePrio = needCreepDefenders >= 2 and (p == 3 and 0 or (p >= 4 and 1 or 2)) or (p >= 4 and 0 or (p == 3 and 1 or 2))
                    candidates[#candidates + 1] = {
                        pid = pid,
                        inTp = isInTp,
                        hasAegis = hasAegis,
                        nearBase = d <= 2600,
                        canTp = d <= 2600 or isInTp or jmz.CanCastAbility(tp),
                        rolePrio = rolePrio,
                        dist = d
                    }
                end
                i = i + 1
            end
        end
        __TS__ArraySort(
            candidates,
            function(____, a, b)
                if a.inTp ~= b.inTp then
                    return a.inTp and -1 or 1
                end
                if a.hasAegis ~= b.hasAegis then
                    return a.hasAegis and 1 or -1
                end
                if a.nearBase ~= b.nearBase then
                    return a.nearBase and -1 or 1
                end
                if a.canTp ~= b.canTp then
                    return a.canTp and -1 or 1
                end
                if a.rolePrio ~= b.rolePrio then
                    return a.rolePrio - b.rolePrio
                end
                if a.dist ~= b.dist then
                    return a.dist - b.dist
                end
                return a.pid - b.pid
            end
        )
        local assignedCreepDef = false
        local myPid = bot:GetPlayerID()
        do
            local idx = 0
            while idx < math.min(needCreepDefenders, #candidates) do
                if candidates[idx + 1].pid == myPid then
                    assignedCreepDef = true
                    break
                end
                idx = idx + 1
            end
        end
        if assignedCreepDef then
            setBaseThreatUntil(DotaTime() + 2.5)
            panic = {
                active = true,
                floor = 0.98,
                forceLoc = jmz.AdjustLocationWithOffsetTowardsFountain(ancLoc, 220)
            }
            bot.laneToDefend = lane
        elseif #candidates >= needCreepDefenders then
            setDefendReason(bot, lane, "skip_unassigned_ancient_creep")
            return BotModeDesire.None
        end
    elseif enemiesAtAncient == 0 and enemiesOnHG == 0 and buildingTier >= 3 and furthestBuilding ~= ancient then
        local enemyAncRef = GetAncient(gameState.enemyTeam)
        local enemyAncFinishing = enemyAncRef ~= nil and IsValidBuildingTarget(enemyAncRef) and jmz.GetHP(enemyAncRef) < 0.45 and #jmz.GetAlliesNearLoc(
            enemyAncRef:GetLocation(),
            2400
        ) >= 3
        if not enemyAncFinishing then
            local creepsNearBaseBld = 0
            for ____, u in ipairs(unitState.enemyCreeps) do
                if jmz.IsValid(u) and GetUnitToUnitDistance(furthestBuilding, u) <= 1350 then
                    creepsNearBaseBld = creepsNearBaseBld + 1
                end
            end
            local curBldHp = furthestBuilding:GetHealth()
            local prevBldHp = furthestBuilding._prevCreepHpCheck
            local nowBldDef = DotaTime()
            if prevBldHp ~= nil and prevBldHp - curBldHp > 10 then
                furthestBuilding._lastCreepHpDropAt = nowBldDef
            end
            furthestBuilding._prevCreepHpCheck = curBldHp
            local baseBldHitByCreep = nowBldDef - (furthestBuilding._lastCreepHpDropAt or -100) <= 4 and creepsNearBaseBld >= 1
            if creepsNearBaseBld >= 1 or baseBldHitByCreep then
                local needBldDef = creepsNearBaseBld >= 10 and 2 or 1
                local bldLoc = furthestBuilding:GetLocation()
                local inTpBld = getIncomingAllyTpPids(bldLoc, 2800, nowBldDef)
                local bldCands = {}
                local bldHpFrac = furthestBuilding:GetMaxHealth() > 0 and curBldHp / furthestBuilding:GetMaxHealth() or 1
                do
                    local i = 1
                    while i <= #GetTeamPlayers(nTeam) do
                        local m = GetTeamMember(i)
                        if m and not m:IsNull() and m:IsAlive() and not m:IsIllusion() then
                            local pid = m:GetPlayerID()
                            local d = GetUnitToLocationDistance(m, bldLoc)
                            local tp = jmz.GetItem2(m, "item_tpscroll")
                            local p = jmz.GetPosition(m)
                            local isInTp = inTpBld[pid] == true
                            local hasAegis = m:FindItemSlot("item_aegis") >= 0
                            local inPushCore = bldHpFrac > 0.35 and p <= 2 and Strategy.ShouldJoinPushCampaign ~= nil and Strategy.ShouldJoinPushCampaign(m)
                            local rolePrio = creepsNearBaseBld >= 7 and (p == 3 and 0 or (p >= 4 and 1 or 2)) or (p >= 4 and 0 or (p == 3 and 1 or 2))
                            bldCands[#bldCands + 1] = {
                                pid = pid,
                                inTp = isInTp,
                                hasAegis = hasAegis,
                                inPushCore = inPushCore,
                                nearBld = d <= 2200,
                                canTp = d <= 2200 or isInTp or jmz.CanCastAbility(tp),
                                rolePrio = rolePrio,
                                dist = d
                            }
                        end
                        i = i + 1
                    end
                end
                __TS__ArraySort(
                    bldCands,
                    function(____, a, b)
                        if a.inTp ~= b.inTp then
                            return a.inTp and -1 or 1
                        end
                        if a.hasAegis ~= b.hasAegis then
                            return a.hasAegis and 1 or -1
                        end
                        if a.inPushCore ~= b.inPushCore then
                            return a.inPushCore and 1 or -1
                        end
                        if a.nearBld ~= b.nearBld then
                            return a.nearBld and -1 or 1
                        end
                        if a.canTp ~= b.canTp then
                            return a.canTp and -1 or 1
                        end
                        if a.rolePrio ~= b.rolePrio then
                            return a.rolePrio - b.rolePrio
                        end
                        if a.dist ~= b.dist then
                            return a.dist - b.dist
                        end
                        return a.pid - b.pid
                    end
                )
                local myPidBld = bot:GetPlayerID()
                local assignedBldDef = false
                do
                    local idx = 0
                    while idx < math.min(needBldDef, #bldCands) do
                        if bldCands[idx + 1].pid == myPidBld then
                            assignedBldDef = true
                            break
                        end
                        idx = idx + 1
                    end
                end
                if assignedBldDef then
                    local bldDefFloor = buildingTier >= 4 and 0.975 or ((creepsNearBaseBld >= 3 or baseBldHitByCreep) and 0.94 or 0.88)
                    panic = {
                        active = true,
                        floor = bldDefFloor,
                        forceLoc = jmz.AdjustLocationWithOffsetTowardsFountain(bldLoc, 200)
                    }
                    bot.laneToDefend = lane
                elseif #bldCands >= needBldDef then
                    setDefendReason(bot, lane, "skip_unassigned_base_creep")
                    return BotModeDesire.None
                end
            end
        end
    end
    if not panic.active and buildingTier <= 2 and defenseEval.attackerCount == 0 then
        if Strategy.ShouldJoinPushCampaign ~= nil and Strategy.ShouldJoinPushCampaign(bot) then
            setDefendReason(bot, lane, "skip_push_campaign_pure_creep")
            return BotModeDesire.None
        end
        local teamIsPushing = false
        do
            local i = 1
            while i <= #GetTeamPlayers(nTeam) do
                local member = GetTeamMember(i)
                if member and member ~= bot and member:IsAlive() then
                    local mode = member:GetActiveMode()
                    if mode == BotMode.PushTowerTop or mode == BotMode.PushTowerMid or mode == BotMode.PushTowerBot then
                        local alliesNear = jmz.GetAlliesNearLoc(
                            member:GetLocation(),
                            1600
                        )
                        if #alliesNear >= 3 then
                            teamIsPushing = true
                            break
                        end
                    end
                end
                i = i + 1
            end
        end
        if teamIsPushing then
            return BotModeDesire.None
        end
    end
    local isBaseThreatActive = IsBaseThreatActive()
    if ancient then
        local heroesNearAncient = jmz.Utils.CountEnemyHeroesNear(
            ancient:GetLocation(),
            BASE_THREAT_RADIUS
        )
        if heroesNearAncient >= 1 then
            setBaseThreatUntil(DotaTime() + BASE_THREAT_HOLD)
        elseif isBaseThreatActive then
            local creepWeight = WeightedEnemiesAroundLocation(
                ancient:GetLocation(),
                BASE_THREAT_RADIUS
            )
            if creepWeight >= 2 then
                setBaseThreatUntil(DotaTime() + 1.5)
            end
        end
    end
    if panic.active and panic.forceLoc then
        ds.defendLoc = panic.forceLoc
    elseif isPrestageHG then
        ds.defendLoc = GetHighGroundEdgeWaitPoint(nTeam, lane)
    elseif isBaseThreatActive and ancient then
        ds.defendLoc = jmz.AdjustLocationWithOffsetTowardsFountain(
            ancient:GetLocation(),
            300
        )
    end
    if isBaseThreatActive then
        if lane ~= threatenedLane and not (panic.active and ancientCreepEmergency and buildingTier >= 4 and lane == Lane.Mid) then
            return BotModeDesire.None
        end
    elseif not panic.active and buildingTier <= 2 then
        if jmz.Utils.GetLocationToLocationDistance(gameState.teamFountainTpPoint, ds.defendLoc) < 3000 then
            local enemyLaneFront = locationState.enemyLaneFronts[lane]
            local stratAny = Strategy
            local czFront = stratAny.GetLocationControlInfo and stratAny.GetLocationControlInfo(enemyLaneFront)
            local eNear = jmz.GetLastSeenEnemiesNearLoc(enemyLaneFront, 1600)
            local aNear = jmz.GetAlliesNearLoc(enemyLaneFront, 1600)
            if (not czFront or not czFront.isEnemySide) and GetUnitToLocationDistance(bot, enemyLaneFront) > bot:GetAttackRange() and #eNear <= #aNear + 1 then
                ds.defendLoc = enemyLaneFront
            end
        end
    end
    ds.distanceToLane[lane] = GetUnitToLocationDistance(bot, ds.defendLoc)
    ds.nInRangeAlly = jmz.GetNearbyHeroes(bot, 1600, false, BotMode.None)
    ds.nInRangeEnemy = jmz.GetLastSeenEnemiesNearLoc(
        bot:GetLocation(),
        1600
    )
    ds.weAreStronger = jmz.WeAreStronger(bot, 2500)
    local pos = jmz.GetPosition(bot)
    local bMyLane = bot:GetAssignedLane() == lane
    if not panic.active and not defenseEval.assigned and (not bMyLane and pos == 1 and gameState.isLaningPhase or jmz.IsDoingRoshan(bot) and #jmz.GetAlliesNearLoc(
        jmz.GetCurrentRoshanLocation(),
        2800
    ) >= 3 or jmz.IsDoingTormentor(bot) and (#jmz.GetAlliesNearLoc(
        jmz.GetTormentorLocation(team),
        1600
    ) >= 2 or #jmz.GetAlliesNearLoc(
        jmz.GetTormentorWaitingLocation(team),
        2500
    ) >= 2) and enemiesAtAncient == 0) then
        return BotModeDesire.VeryLow
    end
    local pingFloor = 0
    local human, humanPing = jmz.GetHumanPing()
    if human and humanPing and not humanPing.normal_ping and DotaTime() > 0 then
        local isPinged, pingedLane = jmz.IsPingCloseToValidTower(gameState.team, humanPing, 800, 5)
        if isPinged and lane == pingedLane and GameTime() < humanPing.time + PING_DELTA then
            bot.laneToDefend = lane
            pingFloor = 0.95
        end
    end
    local shouldDef = ShouldDefend(bot, furthestBuilding, 1600)
    local isBaseBuilding = buildingTier >= 3
    local creepsNearBuilding = __TS__ArraySome(
        unitState.enemyCreeps,
        function(____, u) return jmz.IsValid(u) and GetUnitToUnitDistance(furthestBuilding, u) <= (isBaseBuilding and 1200 or 900) end
    )
    if not shouldDef and not isPrestageHG then
        local dist = ds.distanceToLane[lane]
        local tp = jmz.GetItem2(bot, "item_tpscroll")
        local nearEnemiesAtBuilding = jmz.GetLastSeenEnemiesNearLoc(
            furthestBuilding:GetLocation(),
            1200
        )
        if not jmz.CanCastAbility(tp) and dist and dist > 4000 and #nearEnemiesAtBuilding == 0 and not creepsNearBuilding or #nearEnemiesAtBuilding == 0 and not creepsNearBuilding and #jmz.GetAlliesNearLoc(
            furthestBuilding:GetLocation(),
            1600
        ) >= 1 then
            return BotModeDesire.None
        end
    end
    local nDefendDesire = GetDefendLaneDesire(lane)
    local hub = IsValidBuildingTarget(furthestBuilding) and furthestBuilding:GetLocation() or GetLaneFrontLocation(nTeam, lane, 0)
    local lEnemies = jmz.GetLastSeenEnemiesNearLoc(hub, 2500)
    local nDefendAllies = jmz.GetAlliesNearLoc(hub, 2500)
    local nEffAllies = #nDefendAllies + #jmz.Utils.GetAllyIdsInTpToLocation(hub, 2500)
    if #lEnemies == 0 and not creepsNearBuilding and not panic.active and not defenseEval.assigned then
        return BotModeDesire.None
    end
    if #lEnemies == 0 and creepsNearBuilding and not panic.active and not defenseEval.assigned and (nEffAllies >= 1 or buildingTier >= 3 and bot:FindItemSlot("item_aegis") >= 0) then
        setDefendReason(bot, lane, "skip_covered_or_aegis_pure_creep")
        return BotModeDesire.None
    end
    if #lEnemies == 1 and not creepsNearBuilding and (nEffAllies > #lEnemies or #jmz.GetAlliesNearLoc(hub, 1600) >= 2 and jmz.GetAverageLevel(false) >= jmz.GetAverageLevel(true)) then
        return BotModeDesire.None
    end
    local capBoost = shouldDef and buildingTier >= 3 and 0.1 or 0
    local maxDesire = (buildingTier >= 3 and (nEffAllies >= #lEnemies and 1 or MAX_DESIRE_CAP) or 0.9) + capBoost
    maxDesire = math.min(maxDesire, buildingTier >= 3 and 1 or 0.9)
    local baseFloor = shouldDef and BotActionDesire.Low or BotActionDesire.VeryLow
    nDefendDesire = RemapValClamped(
        jmz.GetHP(bot),
        0.75,
        0.2,
        RemapValClamped(
            nDefendDesire * urgentMul,
            0,
            1,
            baseFloor,
            maxDesire
        ),
        BotActionDesire.Low
    )
    do
        local dist = ds.distanceToLane[lane]
        if dist and dist < 1600 and #ds.nInRangeEnemy > #ds.nInRangeAlly and not ds.weAreStronger then
            nDefendDesire = RemapValClamped(
                nDefendDesire,
                0,
                1,
                BotActionDesire.VeryLow,
                BotActionDesire.High
            )
        end
    end
    local botTarget = jmz.GetProperTarget(bot)
    if jmz.IsValidHero(botTarget) and jmz.GetHP(botTarget) < 0.6 and jmz.GetHP(bot) > jmz.GetHP(botTarget) and GetUnitToUnitDistance(bot, botTarget) < 1500 then
        nDefendDesire = nDefendDesire * 0.4
    end
    do
        local tp = jmz.GetItem2(bot, "item_tpscroll")
        local dist = ds.distanceToLane[lane]
        if not jmz.CanCastAbility(tp) and dist and dist > 4000 then
            local nearEnemies = jmz.GetLastSeenEnemiesNearLoc(
                furthestBuilding:GetLocation(),
                1200
            )
            if #nearEnemies == 0 or bot:WasRecentlyDamagedByAnyHero(2) then
                nDefendDesire = nDefendDesire * 0.5
            end
            nDefendDesire = RemapValClamped(
                dist / 4000,
                0,
                2,
                nDefendDesire,
                BotActionDesire.VeryLow
            )
        end
    end
    if IsValidBuildingTarget(furthestBuilding) and furthestBuilding ~= ancient and not isPrestageHG then
        local hp = jmz.GetHP(furthestBuilding)
        if buildingTier == 1 and hp <= 0.15 or buildingTier == 2 and hp <= 0.1 then
            return BotModeDesire.None
        end
    end
    if defenseEval.assigned and defenseEval.desire > 0 then
        nDefendDesire = math.max(nDefendDesire, defenseEval.desire)
        setDefendReason(bot, lane, defenseEval.decision)
    end
    local t4aDes = GetTower(nTeam, Tower.Base1)
    local t4bDes = GetTower(nTeam, Tower.Base2)
    local ancientExposedDesire = ancient ~= nil and (not (IsValidBuildingTarget(t4aDes) or IsValidBuildingTarget(t4bDes)) or jmz.GetHP(ancient) < 0.85)
    if panic.active then
        local criticalLowHG = jmz.GetHP(bot) < 0.28 and not ancientExposedDesire
        local effectivePanicFloor = criticalLowHG and 0.55 or panic.floor
        nDefendDesire = math.max(nDefendDesire, effectivePanicFloor)
        if not isPrestageHG then
            setDefendReason(bot, lane, criticalLowHG and "panic_hg_low_hp_yield" or "panic_hg_ancient")
        end
    end
    if pingFloor > 0 then
        nDefendDesire = math.max(nDefendDesire, pingFloor)
    end
    if buildingTier <= 2 and not panic.active and not isPrestageHG and pingFloor == 0 and nDefendDesire > 0.9 then
        nDefendDesire = 0.9
    end
    ConsiderPingedDefend(
        bot,
        lane,
        nDefendDesire,
        furthestBuilding,
        buildingTier,
        nEffAllies,
        #lEnemies
    )
    if recentlyHit and not panic.active then
        if #ds.nInRangeEnemy > #ds.nInRangeAlly and not ds.weAreStronger then
            nDefendDesire = math.min(nDefendDesire * 0.65, 0.55)
        end
    end
    local distToHubNow = GetUnitToLocationDistance(bot, hub)
    local isT2OrHG = buildingTier >= 2
    local baseEnemies2600 = buildingTier >= 3 and ancient ~= nil and jmz.GetEnemiesNearLoc(
        ancient:GetLocation(),
        2600
    ) or ({})
    local effEnemyCountHub = math.max(#lEnemies, #baseEnemies2600)
    local enemiesOnTower = isT2OrHG and jmz.GetEnemiesNearLoc(hub, buildingTier >= 3 and 1020 or 1400) or ({})
    local defFtnLoc = jmz.GetTeamFountain()
    local useAncRadiusForAllies = buildingTier >= 4 or ancientExposedDesire or enemiesAtAncient > 0
    local alliesAtTower = isT2OrHG and (useAncRadiusForAllies and ancient ~= nil and jmz.GetAlliesNearLoc(
        ancient:GetLocation(),
        2200
    ) or jmz.GetAlliesNearLoc(hub, buildingTier >= 3 and 1550 or 1650)) or ({})
    local healthyAlliesAtTower = 0
    local hgAllyAttacked = false
    for ____, al in ipairs(alliesAtTower) do
        local inFountainDeep = defFtnLoc ~= nil and GetUnitToLocationDistance(al, defFtnLoc) <= 950 and GetUnitToLocationDistance(al, hub) > 1250
        local retreatingOut = al.GetActiveMode and al:GetActiveMode() == BotMode.Retreat and jmz.GetHP(al) < 0.7
        if jmz.IsValidHero(al) and jmz.GetHP(al) >= 0.42 and not inFountainDeep and not retreatingOut then
            healthyAlliesAtTower = healthyAlliesAtTower + 1
        end
        if buildingTier >= 3 and jmz.IsValidHero(al) and al:WasRecentlyDamagedByAnyHero(3) then
            hgAllyAttacked = true
        end
    end
    local ancHeightDes = ancient ~= nil and GetHeightLevel and GetHeightLevel(ancient:GetLocation()) or nil
    local enemiesPhysicallyOnHG = 0
    if buildingTier == 3 then
        for ____, en in ipairs(enemiesOnTower) do
            if jmz.IsValidHero(en) and (ancHeightDes == nil or GetHeightLevel(en:GetLocation()) >= ancHeightDes) then
                enemiesPhysicallyOnHG = enemiesPhysicallyOnHG + 1
            end
        end
    end
    local tpReinforceAtTower = buildingTier >= 3 and Strategy.CountTPReadyAlliesOutside and Strategy.CountTPReadyAlliesOutside(
        useAncRadiusForAllies and ancient ~= nil and ancient:GetLocation() or hub,
        1550,
        hgAllyAttacked and (buildingTier >= 4 or enemiesPhysicallyOnHG >= 1)
    ) or 0
    local effHealthyAtTower = healthyAlliesAtTower + tpReinforceAtTower
    local aliveAlliesDes = jmz.GetNumOfAliveHeroes(false)
    local deadCoreSoonDes = 0
    local deadTopCoreDes = false
    if buildingTier >= 3 then
        do
            local i = 1
            while i <= 5 do
                local m = GetTeamMember(i)
                if m and not m:IsNull() and not m:IsAlive() then
                    local mPos = jmz.GetPosition(m)
                    if mPos <= 2 then
                        deadTopCoreDes = true
                    end
                    if mPos <= 3 then
                        local mResp = m
                        local rt = mResp.GetRespawnTime and mResp:GetRespawnTime() or 99
                        if rt > 0 and rt <= 22 then
                            deadCoreSoonDes = deadCoreSoonDes + 1
                        end
                    end
                end
                i = i + 1
            end
        end
    end
    local baseFightDes = buildingTier >= 3 and ancient ~= nil and Strategy.EvaluateAreaFight(
        useAncRadiusForAllies and ancient:GetLocation() or hub,
        1800,
        bot
    ) or nil
    local enemyAegisDes = Strategy.DoesEnemyTeamHaveAegis and Strategy.DoesEnemyTeamHaveAegis()
    local needTowerDefenders = effEnemyCountHub >= 4 and 4 or math.min(
        3,
        math.max(2, effEnemyCountHub)
    )
    local isT4DefenseDes = buildingTier >= 4 or furthestBuilding ~= nil and (furthestBuilding == t4aDes or furthestBuilding == t4bDes)
    local t4BothHealthyDes = IsValidBuildingTarget(t4aDes) and IsValidBuildingTarget(t4bDes) and jmz.GetHP(t4aDes) >= 0.5 and jmz.GetHP(t4bDes) >= 0.5
    local severelyStaggeredHG = buildingTier >= 3 and not ancientExposedDesire and (effHealthyAtTower <= 2 and effEnemyCountHub >= effHealthyAtTower + 2 and (not isT4DefenseDes or t4BothHealthyDes) or not isT4DefenseDes and (effHealthyAtTower <= 3 and effEnemyCountHub >= 4 and (effEnemyCountHub >= effHealthyAtTower + 2 or aliveAlliesDes > effHealthyAtTower or baseFightDes ~= nil and baseFightDes.suicide or deadCoreSoonDes >= 1 and (baseFightDes == nil or baseFightDes.ratio < 0.98)) or effHealthyAtTower <= 4 and effEnemyCountHub >= 5 and deadTopCoreDes and (enemyAegisDes or baseFightDes ~= nil and (baseFightDes.suicide or baseFightDes.ratio < 0.72))))
    local holdRampUntilEnemyClimbsHG = buildingTier == 3 and not ancientExposedDesire and enemiesPhysicallyOnHG == 0 and (effEnemyCountHub >= 2 or enemyAegisDes or Strategy.IsTeamBehind())
    local towerReadyToBrawl = not severelyStaggeredHG and not holdRampUntilEnemyClimbsHG and (#enemiesOnTower >= 1 or #baseEnemies2600 >= 1) and (effHealthyAtTower >= needTowerDefenders or effHealthyAtTower >= effEnemyCountHub)
    local keepDefendTowerControl = isT2OrHG and not ancientExposedDesire and not towerReadyToBrawl and (effEnemyCountHub >= (buildingTier >= 3 and 2 or 3) or effHealthyAtTower < effEnemyCountHub)
    if not isPrestageHG and not keepDefendTowerControl and distToHubNow <= 1350 and #jmz.GetEnemiesNearLoc(hub, 1500) >= 1 then
        local fightCap = panic.active and 0.91 or 0.9
        if nDefendDesire > fightCap then
            nDefendDesire = fightCap
        end
    end
    if nDefendDesire > 0.7 then
        jmz.Utils.GameStates = jmz.Utils.GameStates or ({})
        jmz.Utils.GameStates.recentDefendTime = DotaTime()
        bot.laneToDefend = lane
    end
    return nDefendDesire
end
okLoc, Localization = pcall(
    require,
    GetScriptDirectory() .. "/FunLib/localization"
)
if not okLoc then
    Localization = {Get = function(_) return "Defend here!" end}
end
function ____exports.GetDefendDesire(bot, lane)
    if bot:IsInvulnerable() or not bot:IsHero() or not bot:IsAlive() or not __TS__StringIncludes(
        bot:GetUnitName(),
        "hero"
    ) or bot:IsIllusion() then
        return BotModeDesire.None
    end
    local res = ____exports.GetDefendDesireHelper(bot, lane)
    bot.defendDesire = res
    return res
end
return ____exports
