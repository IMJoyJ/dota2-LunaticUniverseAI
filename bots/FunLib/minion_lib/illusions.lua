local J = require(GetScriptDirectory()..'/FunLib/jmz_func')
local U = require(GetScriptDirectory()..'/FunLib/minion_lib/utils')

local X = {}
local bot

local nLanes = {
    LANE_TOP,
    LANE_MID,
    LANE_BOT,
}

local AURA_PROTECT_CREEPS = {
    npc_dota_neutral_alpha_wolf = true,
    npc_dota_neutral_granite_golem = true,
}

local STOMP_INITIATOR_ABILITIES = {
    centaur_khan_war_stomp = 230,
    polar_furbolg_ursa_warrior_thunder_clap = 270,
}

local function TryEngageStompMinion(ownerBot, hMinionUnit)
    if U.CantMove(hMinionUnit) or hMinionUnit:IsIllusion() then return false end
    local stompRange = nil
    for abName, rad in pairs(STOMP_INITIATOR_ABILITIES) do
        local ab = hMinionUnit:GetAbilityByName(abName)
        if ab ~= nil and not ab:IsNull() and ab:IsFullyCastable() then
            stompRange = rad
            break
        end
    end
    if stompRange == nil then return false end
    local tgt = J.GetProperTarget(ownerBot)
    if not J.IsValidHero(tgt) or not J.CanCastOnNonMagicImmune(tgt) then
        tgt = U.GetWeakestHero(1100, hMinionUnit)
    end
    if J.IsValidHero(tgt) and J.CanCastOnNonMagicImmune(tgt) then
        local d = GetUnitToUnitDistance(hMinionUnit, tgt)
        if d > stompRange and d <= 1050 and not X.IsTargetUnderEnemyTower(hMinionUnit, tgt) then
            hMinionUnit:Action_MoveToLocation(tgt:GetLocation())
            return true
        end
    end
    return false
end

function X.Think(ownerBot, hMinionUnit)
    if not U.IsValidUnit(hMinionUnit) then return end

    bot = ownerBot
    local unitName = hMinionUnit:GetUnitName() or ''

    if hMinionUnit.isIllusion then
        if X.ConfuseEnemyWithIllusions(ownerBot, hMinionUnit) > 0 then
            return
        end
    end

    -- Aura carriers (Alpha Wolf +30% dmg, Ancient Granite Golem +15% HP) stay safely near owner/cores and retreat early (<45% HP) to keep auras alive!
    if AURA_PROTECT_CREEPS[unitName] and not hMinionUnit:IsIllusion() then
        local mHp = J.GetHP(hMinionUnit)
        if mHp < 0.45 and (hMinionUnit:WasRecentlyDamagedByAnyHero(2.5) or U.IsTargetedByTower(hMinionUnit) or mHp < 0.30) then
            local safeBack = J.VectorTowards(hMinionUnit:GetLocation(), J.GetTeamFountain(), 700)
            hMinionUnit:Action_MoveToLocation(safeBack)
            return
        end
        if bot:IsAlive() and GetUnitToUnitDistance(hMinionUnit, bot) > 620 and not J.IsPushing(bot) then
            hMinionUnit:Action_MoveToLocation(J.VectorTowards(bot:GetLocation(), J.GetTeamFountain(), 220))
            return
        end
    end

    -- Stomp-ready initiator minions (Centaur Khan / Hellbear) actively close into War Stomp range during fights!
    if (J.IsGoingOnSomeone(bot) or J.IsInTeamFight(bot, 1200)) and TryEngageStompMinion(bot, hMinionUnit) then
        return
    end

	hMinionUnit.attack_desire, hMinionUnit.attack_target = X.ConsiderAttack(hMinionUnit)
    if X.ConsiderRetreat(hMinionUnit, hMinionUnit.attack_target) then return end

    if hMinionUnit.attack_desire > 0 then
        if U.IsValidUnit(hMinionUnit.attack_target) then
            hMinionUnit:Action_AttackUnit(hMinionUnit.attack_target, false)
            return
        end
    end

    local nextMove = hMinionUnit._nextMoveTime or 0
    if DotaTime() >= nextMove then
        hMinionUnit.move_desire, hMinionUnit.move_location = X.ConsiderMove(hMinionUnit)
        if hMinionUnit.move_desire > 0 then
            if GetUnitToLocationDistance(hMinionUnit, hMinionUnit.move_location) > 400 then
                hMinionUnit:Action_MoveToLocation(hMinionUnit.move_location)
            else
                hMinionUnit:Action_AttackMove(J.GetRandomLocationWithinDist(hMinionUnit.move_location, 0, 300))
            end
            hMinionUnit._nextMoveTime = DotaTime() + 0.25
            return
        end

        -- Default
        if bot:IsAlive()
        then
            hMinionUnit:Action_MoveToLocation(J.GetRandomLocationWithinDist(bot:GetLocation(), 320, 620))
        else
            hMinionUnit:Action_MoveToLocation(J.GetClosestTeamLane(hMinionUnit))
        end
        hMinionUnit._nextMoveTime = DotaTime() + 0.25
    end
end

-- 镜像迷惑对手
function X.ConfuseEnemyWithIllusions(bot, hMinionUnit)
    if J.GetHP(bot) < 0.4 and J.IsRetreating(bot) and not J.WeAreStronger(bot, 1200) then
        local retreatDirection = bot:GetFacing()
        local oppositeDirection = (retreatDirection + 180) % 360
        local confuseDistance = 800 -- distance illusions will move
        local confuseLocation = hMinionUnit:GetLocation() +
            Vector(confuseDistance * math.cos(math.rad(oppositeDirection)), confuseDistance * math.sin(math.rad(oppositeDirection))) + RandomVector(50)
        hMinionUnit:Action_MoveToLocation(confuseLocation)
        return 1
    end
    return 0
end

local function IsFragileLaningSummon(name)
    return name ~= nil and (
        string.find(name, 'eidolon') ~= nil
        or string.find(name, 'forge_spirit') ~= nil
        or string.find(name, 'beastmaster_boar') ~= nil
        or string.find(name, 'lycan_wolf') ~= nil
        or string.find(name, 'spiderling') ~= nil
        or string.find(name, 'spiderite') ~= nil
    )
end

function X.ConsiderRetreat(hMinionUnit, hTarget)
    if hMinionUnit:IsIllusion() then return nil end
    local mName = hMinionUnit:GetUnitName() or ''
    if J.IsInLaningPhase() and IsFragileLaningSummon(mName) then
        local nearEn = J.GetEnemiesNearLoc(hMinionUnit:GetLocation(), 950)
        if #nearEn >= 1 and (J.GetHP(hMinionUnit) < 0.52 or hMinionUnit:GetHealth() < 110) then
            local safePt = (bot ~= nil and not bot:IsNull() and bot:IsAlive())
                and J.VectorTowards(bot:GetLocation(), J.GetTeamFountain(), 280)
                or J.GetTeamFountain()
            hMinionUnit:Action_MoveToLocation(safePt)
            return 1
        end
    end
    if ((U.IsValidUnit(hTarget) and J.GetHP(hTarget) > 0.5 and hTarget:IsFacingLocation( hMinionUnit:GetLocation(), 20 ))
        or J.GetHP(hMinionUnit) < 0.25)
    and J.GetHP(hMinionUnit) < 0.3
    and hMinionUnit:GetHealth() < 300
     then
        hMinionUnit:Action_MoveToLocation(J.GetTeamFountain())
        return 1
    end
    return nil
end

function X.IsTargetInShouldAimToAttackRange(hMinionUnit, target, nMaxRange)
    if not U.IsValidUnit(hTarget) then return false end
    return GetUnitToUnitDistance(hMinionUnit, target) <= hMinionUnit:GetAttackRange()
        or (not U.CantMove(hMinionUnit) and GetUnitToUnitDistance(hMinionUnit, target) < math.min(hMinionUnit:GetAttackRange() * 3, nMaxRange))
end

function X.ConsiderAttack(hMinionUnit)
	if U.CantAttack(hMinionUnit)
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

	local hTarget = X.GetAttackTarget(hMinionUnit)

	if hTarget ~= nil and not U.IsNotAllowedToAttack(hTarget)
	then
		return BOT_ACTION_DESIRE_HIGH, hTarget
	end

	return BOT_ACTION_DESIRE_NONE, nil
end

function X.GetAttackTarget(hMinionUnit)
	local target = nil
    local hMinionUnitName = hMinionUnit:GetUnitName()

	if bot:HasModifier('modifier_bane_nightmare') and not bot:IsInvulnerable()
    and GetUnitToUnitDistance(bot, hMinionUnit) < 2000
    then
        target = bot
    end

    if J.IsInLaningPhase() and IsFragileLaningSummon(hMinionUnitName) then
        if U.IsTargetedByTower(hMinionUnit) then return nil end
        -- During passive laning (owner not going on someone), avoid suiciding high-bounty summons into enemy
        -- melee/AoE heroes; assist owner by denying <50% allied creeps or last-hitting low enemy creeps safely.
        if J.IsLaning(bot) and not J.IsGoingOnSomeone(bot) then
            local ownerTgt = bot:GetAttackTarget()
            if J.IsValid(ownerTgt) and ownerTgt:IsCreep() and GetUnitToUnitDistance(hMinionUnit, ownerTgt) <= 900 then
                return ownerTgt
            end
            local mDmg = math.max(20, hMinionUnit:GetAttackDamage() or 25)
            local bestCreep, bestHp = nil, 99999
            for _, c in pairs(hMinionUnit:GetNearbyLaneCreeps(900, true) or {}) do
                if J.IsValid(c) and c:IsAlive() and c:GetHealth() <= mDmg * 2.2 and c:GetHealth() < bestHp
                and not X.IsTargetUnderEnemyTower(hMinionUnit, c) then
                    bestCreep, bestHp = c, c:GetHealth()
                end
            end
            if bestCreep ~= nil then return bestCreep end
            for _, c in pairs(hMinionUnit:GetNearbyLaneCreeps(900, false) or {}) do
                if J.IsValid(c) and c:IsAlive() and J.GetHP(c) < 0.495 and c:GetHealth() < bestHp then
                    bestCreep, bestHp = c, c:GetHealth()
                end
            end
            if bestCreep ~= nil then return bestCreep end
            return nil
        end
    end

    for _, enemy in pairs(GetUnitList(UNIT_LIST_ENEMIES))
    do
        if J.IsValid(enemy)
        then
            local enemyName = enemy:GetUnitName()
            local specialUnits = J.GetSpecialUnits()

            if specialUnits[enemyName]
            and enemy:GetTeam() ~= hMinionUnit:GetTeam()
            and GetUnitToUnitDistance(hMinionUnit, enemy) <= specialUnits[enemyName] * 1600
            and RandomInt(0, 100) <= specialUnits[enemyName] * 100
            then
                return enemy
            end
        end
    end

    if GetUnitToUnitDistance(bot, hMinionUnit) < 1600
    then
        local nInRangeEnemy = J.GetEnemiesNearLoc(bot:GetLocation(), 1200)
        if J.IsPushing(bot) then
            local closeHero = U.GetWeakestHero(550, hMinionUnit)
            local pushTower = U.GetWeakestTower(1200, hMinionUnit)
            if pushTower ~= nil and closeHero == nil then
                target = pushTower
            elseif #nInRangeEnemy > 0 then
                target = bot:GetAttackTarget()
            end
        elseif #nInRangeEnemy > 0 then
            target = bot:GetAttackTarget()
        end
    end

	if target == nil
    or J.IsRetreating(bot)
    or (U.IsTargetedByHero(bot) and bot:GetAttackTarget() == nil)
	then
		target = U.GetWeakestHero(1600, hMinionUnit)
		if target == nil then target = U.GetWeakestCreep(1600, hMinionUnit) end
		if target == nil then target = U.GetWeakestTower(1600, hMinionUnit) end
	end

    if target ~= nil
    then
        if not target:IsBuilding()
        and not target:IsTower()
        and target ~= GetAncient(GetOpposingTeam())
        and X.IsTargetUnderEnemyTower(hMinionUnit, target)
        then
            if string.find(hMinionUnitName, 'warlock_golem')
            then
                local nDamage = hMinionUnit:GetAttackDamage()
                if J.IsChasingTarget(hMinionUnit, target)
                and not J.WillKillTarget(target, nDamage, DAMAGE_TYPE_PHYSICAL, 6.0)
                then
                    return bot:GetAttackTarget()
                end
            end

            if J.GetHP(target) > 0.25
            and bot:IsAlive()
            and not J.IsChasingTarget(bot, target)
            then
                return bot:GetAttackTarget()
            end
        end
    end

	return target
end

function X.ConsiderMove(hMinionUnit)
	if J.CanNotUseAction(hMinionUnit) or U.CantMove(hMinionUnit) then return BOT_MODE_DESIRE_NONE, nil end

    -- Have Naga or TB farm lanes
    local hMinionUnitName = hMinionUnit:GetUnitName()
    if string.find(hMinionUnitName, 'terrorblade')
    or string.find(hMinionUnitName, 'naga_siren')
    then
        for i = 1, #nLanes
        do
            local laneFrontLoc = J.GetClosestTeamLane(hMinionUnit)
            if not X.IsMinionInLane(hMinionUnit, nLanes[i])
            then
                laneFrontLoc = GetLaneFrontLocation(GetTeam(), nLanes[i], 0)
            end

            if not J.IsInLaningPhase()
            -- and GetUnitToLocationDistance(hMinionUnit, laneFrontLoc) <= 2500
            then
                hMinionUnit.to_farm_lane = nLanes[i]
                return BOT_ACTION_DESIRE_HIGH, laneFrontLoc
            end
        end
    end

    if GetUnitToUnitDistance(bot, hMinionUnit) > 1600
    or not bot:IsAlive()
    or bot:HasModifier('modifier_teleporting')
    then
        local nTeamFightLocation = J.GetTeamFightLocation(hMinionUnit)
        if nTeamFightLocation and GetUnitToLocationDistance(hMinionUnit, nTeamFightLocation) < 2200
        then
            return BOT_ACTION_DESIRE_HIGH, nTeamFightLocation
        end

        return BOT_ACTION_DESIRE_HIGH, J.GetClosestTeamLane(hMinionUnit)
    else
        return BOT_ACTION_DESIRE_HIGH, J.GetRandomLocationWithinDist(bot:GetLocation(), 400, 800)
    end
end

function X.IsTargetUnderEnemyTower(hMinionUnit, unit)
    local nEnemyTowers = hMinionUnit:GetNearbyTowers(1600, true)
    if nEnemyTowers then
        if J.IsValidBuilding(nEnemyTowers[1])
        and U.IsValidUnit(unit)
        and J.IsInRange(unit, nEnemyTowers[1], 880)
        then
            return true
        end
    end

    return false
end

function X.IsMinionInLane(hMinionUnit, lane)
    for _, ally in pairs(GetUnitList(UNIT_LIST_ALLIES))
    do
        if J.IsValid(ally)
        and hMinionUnit ~= ally
        and ally:IsIllusion()
        and string.find(bot:GetUnitName(), ally:GetUnitName())
        then
            if ally.to_farm_lane == lane
            or GetUnitToLocationDistance(ally, GetLaneFrontLocation(GetTeam(), lane, 0)) < 1600
            then
                return true
            end
        end
    end

    return false
end


return X
