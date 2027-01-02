--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]
-- Lua Library inline imports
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
-- End of Lua Library inline imports
local ____exports = {}
local jmz = require(GetScriptDirectory().."/FunLib/jmz_func")
local ____dota = require(GetScriptDirectory().."/ts_libs/dota/index")
local Barracks = ____dota.Barracks
local Lane = ____dota.Lane
local Tower = ____dota.Tower
local UnitType = ____dota.UnitType
____exports.PING_DELTA = 5
____exports.SEARCH_RANGE_DEFAULT = 1600
____exports.MAX_DESIRE_CAP = 0.98
____exports.BASE_THREAT_RADIUS = 1550
____exports.BASE_LEASH_OUTBOUND = 1500
____exports.BASE_THREAT_HOLD = 6
____exports.CACHE_ENEMY_AROUND_LOC_HZ = 0.35
____exports.CACHE_LASTSEEN_WINDOW = 5
____exports.DEFEND_CACHE_TTL = 0.5
____exports.nTeam = GetTeam()
function ____exports.getDefendState(bot)
    if not bot._defend then
        bot._defend = {
            defendLoc = GetLaneFrontLocation(____exports.nTeam, Lane.Mid, 0),
            weAreStronger = false,
            nInRangeAlly = {},
            nInRangeEnemy = {},
            distanceToLane = {[Lane.Top] = 0, [Lane.Mid] = 0, [Lane.Bot] = 0}
        }
    end
    return bot._defend
end
local baseThreatUntil = -1
function ____exports.IsBaseThreatActive()
    return DotaTime() < (baseThreatUntil or -1)
end
function ____exports.setBaseThreatUntil(____until)
    baseThreatUntil = ____until
end
function ____exports.IsValidBuildingTarget(unit)
    return unit ~= nil and unit:IsAlive() and unit:IsBuilding()
end
function ____exports.GetHighGroundEdgeWaitPoint(team, lane)
    local ____temp_1
    if lane == Lane.Top then
        ____temp_1 = GetTower(team, Tower.Top3)
    else
        local ____temp_0
        if lane == Lane.Mid then
            ____temp_0 = GetTower(team, Tower.Mid3)
        else
            ____temp_0 = GetTower(team, Tower.Bot3)
        end
        ____temp_1 = ____temp_0
    end
    local t3 = ____temp_1
    local ____temp_3
    if lane == Lane.Top then
        ____temp_3 = GetBarracks(team, Barracks.TopMelee)
    else
        local ____temp_2
        if lane == Lane.Mid then
            ____temp_2 = GetBarracks(team, Barracks.MidMelee)
        else
            ____temp_2 = GetBarracks(team, Barracks.BotMelee)
        end
        ____temp_3 = ____temp_2
    end
    local raxM = ____temp_3
    local ____temp_5
    if lane == Lane.Top then
        ____temp_5 = GetBarracks(team, Barracks.TopRanged)
    else
        local ____temp_4
        if lane == Lane.Mid then
            ____temp_4 = GetBarracks(team, Barracks.MidRanged)
        else
            ____temp_4 = GetBarracks(team, Barracks.BotRanged)
        end
        ____temp_5 = ____temp_4
    end
    local raxR = ____temp_5
    local anc = GetAncient(team)
    local ____jmz_IsValidBuilding_result_8
    if jmz.IsValidBuilding(t3) then
        ____jmz_IsValidBuilding_result_8 = t3
    else
        local ____jmz_IsValidBuilding_result_7
        if jmz.IsValidBuilding(raxM) then
            ____jmz_IsValidBuilding_result_7 = raxM
        else
            local ____jmz_IsValidBuilding_result_6
            if jmz.IsValidBuilding(raxR) then
                ____jmz_IsValidBuilding_result_6 = raxR
            else
                ____jmz_IsValidBuilding_result_6 = nil
            end
            ____jmz_IsValidBuilding_result_7 = ____jmz_IsValidBuilding_result_6
        end
        ____jmz_IsValidBuilding_result_8 = ____jmz_IsValidBuilding_result_7
    end
    local anchorBuilding = ____jmz_IsValidBuilding_result_8
    if anchorBuilding and jmz.IsValidBuilding(anc) then
        local t = anchorBuilding:GetLocation()
        local a = anc:GetLocation()
        local dir = Vector(a.x - t.x, a.y - t.y, 0)
        local len = math.max(
            1,
            math.sqrt(dir.x * dir.x + dir.y * dir.y)
        )
        return Vector(t.x + dir.x / len * 250, t.y + dir.y / len * 250, 0)
    end
    if jmz.IsValidBuilding(anc) then
        return jmz.AdjustLocationWithOffsetTowardsFountain(
            anc:GetLocation(),
            350
        )
    end
    return jmz.AdjustLocationWithOffsetTowardsFountain(
        GetLaneFrontLocation(team, lane, 0),
        600
    )
end
local defendGameStateCache = nil
local defendLocationStateCache = nil
local defendUnitStateCache = nil
--- Update defend game state cache if needed
function ____exports.updateDefendGameStateCache()
    local now = DotaTime()
    if defendGameStateCache and now - defendGameStateCache.lastUpdate < ____exports.DEFEND_CACHE_TTL then
        return defendGameStateCache
    end
    local team = GetTeam()
    local enemyTeam = GetOpposingTeam()
    local currentTime = DotaTime()
    local gameMode = GetGameMode()
    local adjustedTime = gameMode == 23 and currentTime * 1.65 or currentTime
    defendGameStateCache = {
        lastUpdate = now,
        currentTime = adjustedTime,
        gameMode = gameMode,
        team = team,
        enemyTeam = enemyTeam,
        ourAncient = GetAncient(team),
        enemyAncient = GetAncient(enemyTeam),
        aliveAllyCount = jmz.GetNumOfAliveHeroes(false),
        aliveEnemyCount = jmz.GetNumOfAliveHeroes(true),
        isLaningPhase = jmz.IsInLaningPhase(),
        isEarlyGame = jmz.IsEarlyGame(),
        isMidGame = jmz.IsMidGame(),
        isLateGame = jmz.IsLateGame(),
        teamFountain = jmz.GetTeamFountain(),
        teamFountainTpPoint = jmz.Utils.GetTeamFountainTpPoint()
    }
    return defendGameStateCache
end
--- Update defend location state cache if needed
function ____exports.updateDefendLocationStateCache()
    local now = DotaTime()
    if defendLocationStateCache and now - defendLocationStateCache.lastUpdate < ____exports.DEFEND_CACHE_TTL then
        return defendLocationStateCache
    end
    local team = GetTeam()
    local enemyTeam = GetOpposingTeam()
    defendLocationStateCache = {
        lastUpdate = now,
        laneFronts = {
            [Lane.Top] = GetLaneFrontLocation(team, Lane.Top, 0),
            [Lane.Mid] = GetLaneFrontLocation(team, Lane.Mid, 0),
            [Lane.Bot] = GetLaneFrontLocation(team, Lane.Bot, 0)
        },
        enemyLaneFronts = {
            [Lane.Top] = GetLaneFrontLocation(enemyTeam, Lane.Top, 0),
            [Lane.Mid] = GetLaneFrontLocation(enemyTeam, Lane.Mid, 0),
            [Lane.Bot] = GetLaneFrontLocation(enemyTeam, Lane.Bot, 0)
        },
        highGroundEdgeWaitPoints = {
            [Lane.Top] = ____exports.GetHighGroundEdgeWaitPoint(team, Lane.Top),
            [Lane.Mid] = ____exports.GetHighGroundEdgeWaitPoint(team, Lane.Mid),
            [Lane.Bot] = ____exports.GetHighGroundEdgeWaitPoint(team, Lane.Bot)
        }
    }
    return defendLocationStateCache
end
--- Update defend unit state cache if needed
function ____exports.updateDefendUnitStateCache()
    local now = DotaTime()
    if defendUnitStateCache and now - defendUnitStateCache.lastUpdate < ____exports.DEFEND_CACHE_TTL then
        return defendUnitStateCache
    end
    local teamMembers = {}
    do
        local i = 1
        while i <= #GetTeamPlayers(GetTeam()) do
            local member = GetTeamMember(i)
            if member ~= nil then
                teamMembers[#teamMembers + 1] = member
            end
            i = i + 1
        end
    end
    defendUnitStateCache = {
        lastUpdate = now,
        enemyBuildings = GetUnitList(UnitType.EnemyBuildings),
        alliedHeroes = GetUnitList(UnitType.AlliedHeroes),
        enemyHeroes = __TS__ArrayFilter(
            GetUnitList(UnitType.Enemies),
            function(____, u) return jmz.IsValidHero(u) end
        ),
        alliedCreeps = GetUnitList(UnitType.AlliedCreeps),
        enemyCreeps = __TS__ArrayFilter(
            GetUnitList(UnitType.Enemies),
            function(____, u) return u:IsCreep() or u:IsAncientCreep() end
        ),
        teamMembers = teamMembers,
        enemies = GetUnitList(UnitType.Enemies)
    }
    return defendUnitStateCache
end
--- Role-aware geometric anti-clump formation for tower/high-ground defense.
-- Fans defenders across lateral flanks perpendicular to the lane axis so a single AoE stun
-- or line disable never chains 4-5 stacked heroes at once.
function ____exports.ComputeDefendFormationLoc(bot, anchor, ftn, scale)
    if not anchor or not ftn then
        return anchor
    end
    local dx = ftn.x - anchor.x
    local dy = ftn.y - anchor.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1 then
        return anchor
    end
    local bx = dx / len
    local by = dy / len
    local px = -by
    local py = bx
    local pos = jmz.GetPosition(bot)
    local atkRange = bot:GetAttackRange()
    local pid = bot:GetPlayerID() or 0
    local side = 0
    local depth = 140
    if pos == 3 or atkRange <= 350 then
        depth = 130
        side = pos == 3 and 0 or (pid % 2 == 0 and -170 or 170)
    elseif pos == 1 then
        side = -420
        depth = 270
    elseif pos == 2 then
        side = 420
        depth = 310
    elseif pos == 4 then
        side = -520
        depth = 440
    else
        side = 520
        depth = 520
    end
    local s = side * scale
    local d = depth * scale
    local ancForForm = GetAncient(____exports.nTeam)
    local ancLocForm = ancForForm and not ancForForm:IsNull() and ancForForm:GetLocation() or nil
    local ancHForm = ancLocForm and GetHeightLevel and GetHeightLevel(ancLocForm) or nil
    local keepOnHG = ancHForm ~= nil and ancLocForm ~= nil and GetHeightLevel(anchor) >= ancHForm and jmz.GetDistance(anchor, ancLocForm) <= 3250
    local function isValidSlot(pt)
        if not IsLocationPassable(pt) then
            return false
        end
        if keepOnHG and ancHForm ~= nil and ancLocForm ~= nil then
            if GetHeightLevel(pt) < ancHForm or jmz.GetDistance(pt, ancLocForm) > 3250 then
                return false
            end
        end
        return true
    end
    local fullCand = Vector(anchor.x + bx * d + px * s, anchor.y + by * d + py * s, anchor.z)
    if isValidSlot(fullCand) then
        return fullCand
    end
    local halfCand = Vector(anchor.x + bx * d + px * (s * 0.5), anchor.y + by * d + py * (s * 0.5), anchor.z)
    if isValidSlot(halfCand) then
        return halfCand
    end
    local tightCand = Vector(anchor.x + bx * d + px * (s * 0.25), anchor.y + by * d + py * (s * 0.25), anchor.z)
    if isValidSlot(tightCand) then
        return tightCand
    end
    local backCand = Vector(anchor.x + bx * d, anchor.y + by * d, anchor.z)
    return isValidSlot(backCand) and backCand or anchor
end
function ____exports.ShouldSpreadBeforeAttacking(bot, focusTarget, formSlot, attackRange)
    if attackRange <= 350 then
        return false
    end
    local distToSlot = GetUnitToLocationDistance(bot, formSlot)
    if distToSlot <= 240 then
        return false
    end
    local distToEnemy = GetUnitToUnitDistance(bot, focusTarget)
    if distToEnemy <= math.max(420, attackRange * 0.72) then
        return false
    end
    local nearAllies = jmz.GetAlliesNearLoc(
        bot:GetLocation(),
        300
    ) or ({})
    local otherAllies = 0
    for ____, al in ipairs(nearAllies) do
        if al ~= bot and jmz.IsValidHero(al) and not al:IsIllusion() then
            otherAllies = otherAllies + 1
        end
    end
    return otherAllies >= 2
end
--- Prevent outside-base defenders returning to a threatened T3 High Ground from walking straight
-- through >=2 sieging enemies standing at the ramp outside (or cutting straight through Mid river
-- into a 5-man enemy siege at our Mid T2!). Reroutes safely via sidelane HG gates or a wide lateral flank.
function ____exports.GetSafeHighGroundApproachLoc(bot, dest, teamFtn, ancient)
    if not dest or not teamFtn or not ancient then
        return dest
    end
    local botLoc = bot:GetLocation()
    local ancLoc = ancient:GetLocation()
    local distToAnc = GetUnitToLocationDistance(bot, ancLoc)
    local ancH = GetHeightLevel and GetHeightLevel(ancLoc) or nil
    local ____temp_9
    if ancH ~= nil then
        ____temp_9 = GetHeightLevel(botLoc) >= ancH and distToAnc <= 3200
    else
        ____temp_9 = distToAnc <= 2200
    end
    local onBasePlateau = ____temp_9
    if onBasePlateau then
        return dest
    end
    local dx = dest.x - botLoc.x
    local dy = dest.y - botLoc.y
    local segLenSq = dx * dx + dy * dy
    if segLenSq < 1200 * 1200 then
        return dest
    end
    local enTeam = GetOpposingTeam()
    local enIds = GetTeamPlayers(enTeam) or ({})
    local blockers = 0
    local bxSum = 0
    local bySum = 0
    for ____, pid in ipairs(enIds) do
        if IsHeroAlive(pid) then
            local info = GetHeroLastSeenInfo(pid)
            if info and info[1] and info[1].location and info[1].time_since_seen <= 10 then
                local el = info[1].location
                local t = ((el.x - botLoc.x) * dx + (el.y - botLoc.y) * dy) / segLenSq
                if t > 0.06 and t < 0.94 then
                    local px = botLoc.x + t * dx
                    local py = botLoc.y + t * dy
                    local perpDist = math.sqrt((el.x - px) * (el.x - px) + (el.y - py) * (el.y - py))
                    if perpDist <= 1650 then
                        blockers = blockers + 1
                        bxSum = bxSum + el.x
                        bySum = bySum + el.y
                    end
                end
            end
        end
    end
    if blockers < 2 then
        return dest
    end
    local blockCenter = Vector(bxSum / blockers, bySum / blockers, 128)
    local cands = {teamFtn}
    for ____, sl in ipairs({Tower.Top3, Tower.Bot3}) do
        local tw = GetTower(____exports.nTeam, sl)
        if tw and not tw:IsNull() then
            cands[#cands + 1] = jmz.AdjustLocationWithOffsetTowardsFountain(
                tw:GetLocation(),
                350
            )
        end
    end
    local bestGate = teamFtn
    local bestScore = -999999
    for ____, g in ipairs(cands) do
        local distFromBlockers = jmz.GetDistance(g, blockCenter)
        local distFromBot = jmz.GetDistance(botLoc, g)
        local sc = distFromBlockers * 1.6 - distFromBot * 0.45
        if distFromBlockers >= 2000 and sc > bestScore then
            bestScore = sc
            bestGate = g
        end
    end
    local gdx = bestGate.x - botLoc.x
    local gdy = bestGate.y - botLoc.y
    local gLenSq = gdx * gdx + gdy * gdy
    if gLenSq >= 1400 * 1400 then
        local gt = ((blockCenter.x - botLoc.x) * gdx + (blockCenter.y - botLoc.y) * gdy) / gLenSq
        if gt > 0.08 and gt < 0.92 then
            local gpx = botLoc.x + gt * gdx
            local gpy = botLoc.y + gt * gdy
            local gPerp = math.sqrt((blockCenter.x - gpx) * (blockCenter.x - gpx) + (blockCenter.y - gpy) * (blockCenter.y - gpy))
            if gPerp < 1550 then
                local gLen = math.sqrt(gLenSq)
                local nx = -gdy / gLen
                local ny = gdx / gLen
                local function clamp(v)
                    return math.max(
                        -6700,
                        math.min(6700, v)
                    )
                end
                local flankA = Vector(
                    clamp(blockCenter.x + nx * 2400),
                    clamp(blockCenter.y + ny * 2400),
                    128
                )
                local flankB = Vector(
                    clamp(blockCenter.x - nx * 2400),
                    clamp(blockCenter.y - ny * 2400),
                    128
                )
                local scA = jmz.GetDistance(flankA, blockCenter) * 1.4 - jmz.GetDistance(botLoc, flankA) * 0.5 - jmz.GetDistance(flankA, bestGate) * 0.3
                local scB = jmz.GetDistance(flankB, blockCenter) * 1.4 - jmz.GetDistance(botLoc, flankB) * 0.5 - jmz.GetDistance(flankB, bestGate) * 0.3
                return scA >= scB and flankA or flankB
            end
        end
    end
    return bestGate
end
return ____exports
