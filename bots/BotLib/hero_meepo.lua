local X = {}
local bot = GetBot()

local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local Minion = dofile( GetScriptDirectory()..'/FunLib/aba_minion' )
local sTalentList = J.Skill.GetTalentList( bot )
local sAbilityList = J.Skill.GetAbilityList( bot )
local sRole = J.Item.GetRoleItemsBuyList( bot )

local tTalentTreeList = {
						['t25'] = {10, 0},
						['t20'] = {0, 10},
						['t15'] = {0, 10},
						['t10'] = {10, 0},
}

local tAllAbilityBuildList = {
						{2,3,6,1,2,2,2,3,3,6,3,1,1,1,6,6},--core (pos1/2/3, ult at 3)
						{1,2,6,1,1,2,1,2,2,6,3,3,3,3,6,6},--support (pos4/5: early Earthbind + Poof, ult at 3)
}

local nAbilityBuildList = (sRole == "pos_4" or sRole == "pos_5") and tAllAbilityBuildList[2] or tAllAbilityBuildList[1]

local nTalentBuildList = J.Skill.GetTalentBuild( tTalentTreeList )

local sRoleItemsBuyList = {}

sRoleItemsBuyList['pos_1'] = {
    "item_tango",
    "item_double_branches",
    "item_quelling_blade",

    "item_wraith_band",
    "item_boots",
    "item_magic_wand",
    "item_power_treads",
    "item_dragon_lance",
    "item_diffusal_blade",
    "item_blink",
    "item_aghanims_shard",
    "item_ultimate_scepter",
    "item_skadi",--
    "item_disperser",--
    "item_travel_boots",
    "item_butterfly",--
    "item_swift_blink",--
    "item_travel_boots_2",--
    "item_ultimate_scepter_2",
    "item_moon_shard",
}

sRoleItemsBuyList['pos_2'] = {
    "item_tango",
    "item_double_branches",
    "item_quelling_blade",

    "item_wraith_band",
    "item_boots",
    "item_magic_wand",
    "item_power_treads",
    "item_dragon_lance",
    "item_diffusal_blade",
    "item_blink",
    "item_aghanims_shard",
    "item_ultimate_scepter",
    "item_skadi",--
    "item_disperser",--
    "item_travel_boots",
    "item_sheepstick",--
    "item_swift_blink",--
    "item_travel_boots_2",--
    "item_ultimate_scepter_2",
    "item_moon_shard",
}

sRoleItemsBuyList['pos_3'] = sRoleItemsBuyList['pos_2']

sRoleItemsBuyList['pos_4'] = {
    "item_tango",
    "item_blood_grenade",
    "item_double_branches",
    "item_magic_stick",

    "item_magic_wand",
    "item_tranquil_boots",
    "item_ancient_janggo",
    "item_blink",--
    "item_glimmer_cape",--
    "item_aghanims_shard",
    "item_boots_of_bearing",--
    "item_pavise",
    "item_solar_crest",--
    "item_lotus_orb",--
    "item_sheepstick",--
    "item_ultimate_scepter_2",
    "item_moon_shard",
}

sRoleItemsBuyList['pos_5'] = {
    "item_tango",
    "item_blood_grenade",
    "item_double_branches",
    "item_magic_stick",

    "item_magic_wand",
    "item_arcane_boots",
    "item_mekansm",
    "item_glimmer_cape",--
    "item_force_staff",--
    "item_aghanims_shard",
    "item_guardian_greaves",--
    "item_pavise",
    "item_solar_crest",--
    "item_lotus_orb",--
    "item_sheepstick",--
    "item_ultimate_scepter_2",
    "item_moon_shard",
}

X['sBuyList'] = sRoleItemsBuyList[sRole]

X['sSellList'] = {
    "item_blink", "item_quelling_blade",
    "item_diffusal_blade", "item_wraith_band",
    "item_skadi", "item_magic_wand",
    "item_butterfly", "item_dragon_lance",
    "item_sheepstick", "item_dragon_lance",
    "item_travel_boots", "item_power_treads",
    "item_glimmer_cape", "item_blood_grenade",
    "item_lotus_orb", "item_magic_wand",
    "item_sheepstick", "item_magic_wand",
    "item_sheepstick", "item_blood_grenade",
}

if J.Role.IsPvNMode() or J.Role.IsAllShadow() then X['sBuyList'], X['sSellList'] = { 'PvN_mid' }, {} end

nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] = J.SetUserHeroInit( nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] )

X['sSkillList'] = J.Skill.GetSkillList( sAbilityList, nAbilityBuildList, sTalentList, nTalentBuildList )

X['bDeafaultAbility'] = false
X['bDeafaultItem'] = false

function X.MinionThink(hMinionUnit)
    Minion.MinionThink(hMinionUnit)
end

----------------------------------------------
-- EarthBind deduplication across clones
----------------------------------------------
local function IsEarthBindCoveredByClone(location, radius)
    local now = GameTime()
    local checkRadius = radius * 1.5

    for _, member in pairs(GetUnitList(UNIT_LIST_ALLIED_HEROES))
    do
        if member ~= bot
        and J.IsValidHero(member)
        and member:GetUnitName() == 'npc_dota_hero_meepo'
        and member.earth_bind_cast ~= nil
        and (now - member.earth_bind_cast.time) < 2.0
        then
            -- Use distance between the two cast locations
            local dx = location.x - member.earth_bind_cast.location.x
            local dy = location.y - member.earth_bind_cast.location.y
            local castDist = math.sqrt(dx * dx + dy * dy)
            if castDist < checkRadius then
                return true
            end
        end
    end

    return false
end

local function RecordEarthBindCast(location)
    bot.earth_bind_cast = {
        time = GameTime(),
        location = location,
    }
end

----------------------------------------------
-- Ability handles (re-fetched in SkillsComplement)
----------------------------------------------
local EarthBind         = bot:GetAbilityByName('meepo_earthbind')
local Poof              = bot:GetAbilityByName('meepo_poof')
local Dig               = bot:GetAbilityByName('meepo_petrify')
local MegaMeepo         = bot:GetAbilityByName('meepo_megameepo')
local MegaMeepoFling    = bot:GetAbilityByName('meepo_megameepo_fling')

local EarthBindDesire, EarthBindLocation
local PoofDesire, PoofTarget
local DigDesire
local MegaMeepoDesire
local MegaMeepoFlingDesire, MegaMeepoFlingTarget

local Meepos = {}

-- Cached per-tick variables
local botTarget
local botHP
local nAllyHeroes
local nEnemyHeroes
local bAttacking

local function CountRealAlliesNear(unit, radius)
    local allies = J.GetNearbyHeroes(unit, radius, false, BOT_MODE_NONE) or {}
    local cnt = 0
    for _, al in ipairs(allies) do
        if J.IsValidHero(al) and not J.IsMeepoClone(al) and not J.IsSuspiciousIllusion(al) then
            cnt = cnt + 1
        end
    end
    return cnt
end

function X.SkillsComplement()
    if J.CanNotUseAbility(bot) then return end

    -- Re-fetch ability handles each tick for safety
    EarthBind      = bot:GetAbilityByName('meepo_earthbind')
    Poof           = bot:GetAbilityByName('meepo_poof')
    Dig            = bot:GetAbilityByName('meepo_petrify')
    MegaMeepo      = bot:GetAbilityByName('meepo_megameepo')
    MegaMeepoFling = bot:GetAbilityByName('meepo_megameepo_fling')

    -- Cache per-tick variables
    Meepos       = J.GetMeepos()
    botTarget    = J.GetProperTarget(bot)
    botHP        = J.GetHP(bot)
    nAllyHeroes  = J.GetNearbyHeroes(bot, 1200, false, BOT_MODE_NONE)
    nEnemyHeroes = J.GetNearbyHeroes(bot, 1200, true, BOT_MODE_NONE)
    bAttacking   = J.IsAttacking(bot)

    MegaMeepoDesire = X.ConsiderMegaMeepo()
    if MegaMeepoDesire > 0
    then
        bot:ActionQueue_UseAbility(MegaMeepo)
        return
    end

    MegaMeepoFlingDesire, MegaMeepoFlingTarget = X.ConsiderMegaMeepoFling()
    if MegaMeepoFlingDesire > 0
    then
        bot:ActionQueue_UseAbilityOnEntity(MegaMeepoFling, MegaMeepoFlingTarget)
        return
    end

    DigDesire = X.ConsiderDig()
    if DigDesire > 0
    then
        bot:ActionQueue_UseAbility(Dig)
        return
    end

    PoofDesire, PoofTarget = X.ConsiderPoof()
    if PoofDesire > 0
    then
        J.SetQueuePtToINT(bot, false)
        bot:ActionQueue_UseAbilityOnEntity(Poof, PoofTarget)
        return
    end

    EarthBindDesire, EarthBindLocation = X.ConsiderEarthBind()
    if EarthBindDesire > 0
    then
        J.SetQueuePtToINT(bot, false)
        bot:ActionQueue_UseAbilityOnLocation(EarthBind, EarthBindLocation)
        RecordEarthBindCast(EarthBindLocation)
        return
    end
end

function X.ConsiderEarthBind()
    if not J.CanCastAbility(EarthBind)
    then
        return BOT_ACTION_DESIRE_NONE, 0
    end

	local nCastRange = J.GetProperCastRange(false, bot, EarthBind:GetCastRange())
    local nCastPoint = EarthBind:GetCastPoint()
	local nRadius = EarthBind:GetSpecialValueInt('radius')
	local nSpeed = EarthBind:GetSpecialValueInt('speed')
    local nModeDesire = bot:GetActiveModeDesire()

    local nEnemyHeroesInRange = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
    for _, enemyHero in pairs(nEnemyHeroesInRange)
    do
        if J.IsValidHero(enemyHero)
        and J.CanCastOnNonMagicImmune(enemyHero)
        and J.IsInRange(bot, enemyHero, nCastRange)
        and (enemyHero:IsChanneling() or J.IsCastingUltimateAbility(enemyHero))
        and not J.IsSuspiciousIllusion(enemyHero)
        then
            local loc = enemyHero:GetLocation()
            if not IsEarthBindCoveredByClone(loc, nRadius) then
                return BOT_ACTION_DESIRE_HIGH, loc
            end
        end
    end

    if J.IsInTeamFight(bot, 1200)
    then
        local nLocationAoE = bot:FindAoELocation(true, true, bot:GetLocation(), nCastRange, nRadius, nCastPoint, 0)
        if nLocationAoE.count >= 2
        then
            if not IsEarthBindCoveredByClone(nLocationAoE.targetloc, nRadius) then
                return BOT_ACTION_DESIRE_HIGH, nLocationAoE.targetloc
            end
        end
    end

    if J.IsGoingOnSomeone(bot)
	then
        local nInRangeAlly = J.GetNearbyHeroes(bot,1000, false, BOT_MODE_NONE)
        local nInRangeEnemy = J.GetNearbyHeroes(bot,800, true, BOT_MODE_NONE)

        if J.IsValidTarget(botTarget)
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, nCastRange)
        and not J.IsSuspiciousIllusion(botTarget)
        and not J.IsDisabled(botTarget)
        and not J.IsTaunted(botTarget)
        and not botTarget:HasModifier('modifier_enigma_black_hole_pull')
        and not botTarget:HasModifier('modifier_faceless_void_chronosphere_freeze')
        and not botTarget:HasModifier('modifier_meepo_earthbind')
        and nInRangeAlly ~= nil and nInRangeEnemy
        and #nInRangeAlly >= #nInRangeEnemy
        then
            local nDelay = (GetUnitToUnitDistance(bot, botTarget) / nSpeed) + nCastPoint
            local loc = botTarget:GetExtrapolatedLocation(nDelay)
            if not IsEarthBindCoveredByClone(loc, nRadius) then
                return BOT_ACTION_DESIRE_HIGH, loc
            end
        end
	end

    if J.IsRetreating(bot)
    and nModeDesire > BOT_ACTION_DESIRE_HIGH
    then
        local nInRangeAlly = J.GetNearbyHeroes(bot,800, false, BOT_MODE_NONE)
        local nInRangeEnemy = J.GetNearbyHeroes(bot,800, true, BOT_MODE_NONE)

        if nInRangeAlly ~= nil and nInRangeEnemy
        and ((#nInRangeEnemy > #nInRangeAlly)
            or (botHP < 0.62 and bot:WasRecentlyDamagedByAnyHero(2)))
        and J.IsValidHero(nInRangeEnemy[1])
        and J.CanCastOnNonMagicImmune(nInRangeEnemy[1])
        and J.IsInRange(bot, nInRangeEnemy[1], nCastRange)
        and not J.IsSuspiciousIllusion(nInRangeEnemy[1])
        and not J.IsDisabled(nInRangeEnemy[1])
        and not nInRangeEnemy[1]:HasModifier('modifier_meepo_earthbind')
        then
            local nDelay = (GetUnitToUnitDistance(bot, nInRangeEnemy[1]) / nSpeed) + nCastPoint
            local loc = nInRangeEnemy[1]:GetExtrapolatedLocation(nDelay)
            if not IsEarthBindCoveredByClone(loc, nRadius) then
                return BOT_ACTION_DESIRE_HIGH, loc
            end
        end
    end

    local nAllyHeroesInRange = J.GetNearbyHeroes(bot,nCastRange, false, BOT_MODE_NONE)
    for _, allyHero in pairs(nAllyHeroesInRange)
    do
        if J.IsValidHero(allyHero)
        and allyHero ~= bot
        then
            local nAllyInRangeEnemy = J.GetNearbyHeroes(allyHero, nCastRange, true, BOT_MODE_NONE)

            if J.IsRetreating(allyHero)
            and allyHero:WasRecentlyDamagedByAnyHero(2.1)
            and not allyHero:IsIllusion()
            and J.GetMP(bot) > 0.48
            then
                if nAllyInRangeEnemy ~= nil and #nAllyInRangeEnemy >= 1
                and J.IsValidHero(nAllyInRangeEnemy[1])
                and J.CanCastOnNonMagicImmune(nAllyInRangeEnemy[1])
                and J.IsInRange(allyHero, nAllyInRangeEnemy[1], 400)
                and J.IsInRange(bot, nAllyInRangeEnemy[1], nCastRange)
                and J.IsRunning(allyHero)
                and nAllyInRangeEnemy[1]:IsFacingLocation(allyHero:GetLocation(), 30)
                and not J.IsDisabled(nAllyInRangeEnemy[1])
                and not J.IsTaunted(nAllyInRangeEnemy[1])
                and not J.IsSuspiciousIllusion(nAllyInRangeEnemy[1])
                and not nAllyInRangeEnemy[1]:HasModifier('modifier_enigma_black_hole_pull')
                and not nAllyInRangeEnemy[1]:HasModifier('modifier_faceless_void_chronosphere_freeze')
                and not nAllyInRangeEnemy[1]:HasModifier('modifier_meepo_earthbind')
                then
                    local nDelay = (GetUnitToUnitDistance(bot, nAllyInRangeEnemy[1]) / nSpeed) + nCastPoint
                    local loc = nAllyInRangeEnemy[1]:GetExtrapolatedLocation(nDelay)
                    if not IsEarthBindCoveredByClone(loc, nRadius) then
                        return BOT_ACTION_DESIRE_HIGH, loc
                    end
                end
            end
        end
    end

    return BOT_ACTION_DESIRE_NONE, 0
end

function X.ConsiderPoof()
    if not J.CanCastAbility(Poof)
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    local nRadius = Poof:GetSpecialValueInt('radius')
    local nDamage = Poof:GetSpecialValueInt('poof_damage')

    ----------------------------------------------------------------
    -- Poof-to-clone: Fountain escape
    -- If HP < 0.5, not stunned, and a clone is near fountain, poof to it
    ----------------------------------------------------------------
    if botHP < 0.5
    and J.IsRetreating(bot)
    then
        for _, meepo in pairs(Meepos)
        do
            if meepo ~= bot
            and meepo:DistanceFromFountain() < 800
            and not J.IsStunProjectileIncoming(bot, 400)
            then
                return BOT_ACTION_DESIRE_ABSOLUTE, meepo
            end
        end
    end

    ----------------------------------------------------------------
    -- Poof-to-clone: Push/Defend lane front
    -- If a clone is near lane front and bot is far (>3200), poof there
    ----------------------------------------------------------------
    if (J.IsPushing(bot) or J.IsDefending(bot))
    and not J.IsRetreating(bot)
    then
        local laneFrontLoc = GetLaneFrontLocation(GetTeam(), bot:GetAssignedLane(), 0)

        for _, meepo in pairs(Meepos)
        do
            if meepo ~= bot
            and GetUnitToLocationDistance(meepo, laneFrontLoc) < 1200
            and GetUnitToLocationDistance(bot, laneFrontLoc) > 3200
            and botHP > 0.6
            then
                return BOT_ACTION_DESIRE_HIGH, meepo
            end
        end
    end

    ----------------------------------------------------------------
    -- Poof-to-clone: Rescue retreating clone
    -- If a clone is being chased, bot has good HP and allies >= enemies, poof to help
    ----------------------------------------------------------------
    if botHP > 0.5
    and not J.IsRetreating(bot)
    then
        for _, meepo in pairs(Meepos)
        do
            if meepo ~= bot
            and J.IsRetreating(meepo)
            and meepo:WasRecentlyDamagedByAnyHero(2.0)
            and J.GetHP(meepo) < 0.5
            and GetUnitToUnitDistance(bot, meepo) > 1200
            then
                local realAllies = CountRealAlliesNear(meepo, 1200)
                local cloneEnemy = J.GetNearbyHeroes(meepo, 1200, true, BOT_MODE_NONE)

                if cloneEnemy ~= nil
                and #cloneEnemy >= 1
                and (realAllies >= #cloneEnemy or (#cloneEnemy == 1 and botHP >= 0.72 and J.GetHP(meepo) >= 0.25))
                then
                    return BOT_ACTION_DESIRE_HIGH, meepo
                end
            end
        end
    end

    ----------------------------------------------------------------
    -- Existing logic: Poof to clone that is going on someone
    ----------------------------------------------------------------
    for _, meepo in pairs(Meepos)
    do
        local mTarget = meepo:GetAttackTarget()

        if J.IsGoingOnSomeone(meepo)
        then
            local realAllies = CountRealAlliesNear(meepo, 1100)
            local nInRangeEnemy = J.GetNearbyHeroes(meepo, 900, true, BOT_MODE_NONE)

            if J.IsValidTarget(mTarget)
            and J.IsInRange(meepo, mTarget, 800)
            and not J.IsRetreating(bot)
            and not J.IsSuspiciousIllusion(mTarget)
            and nInRangeEnemy ~= nil
            and (realAllies >= #nInRangeEnemy or (#nInRangeEnemy <= 1 and botHP >= 0.60))
            and GetUnitToUnitDistance(bot, meepo) > 1600
            then
                return BOT_ACTION_DESIRE_HIGH, meepo
            end
        end

        if J.IsLaning(bot)
        and J.IsLaning(meepo)
        and meepo ~= bot
        then
            local laneFrontLoc = GetLaneFrontLocation(GetTeam(), bot:GetAssignedLane(), 0)

            if GetUnitToLocationDistance(bot, laneFrontLoc) > 1600
            and GetUnitToLocationDistance(meepo, laneFrontLoc) < 600
            then
                return BOT_ACTION_DESIRE_HIGH, meepo
            end
        end

        if J.IsDoingRoshan(meepo)
        then
            local nInRangeEnemy = J.GetNearbyHeroes(meepo, 800, true, BOT_MODE_NONE)

            if J.IsRoshan(mTarget)
            and J.IsInRange(meepo, mTarget, 400)
            and J.GetHP(mTarget) > 0.33
            and nInRangeEnemy ~= nil and #nInRangeEnemy == 0
            then
                return BOT_ACTION_DESIRE_HIGH, meepo
            end
        end

        if J.IsDoingTormentor(meepo)
        then
            local nInRangeEnemy = J.GetNearbyHeroes(meepo, 800, true, BOT_MODE_NONE)

            if J.IsTormentor(mTarget)
            and J.IsInRange(meepo, mTarget, 400)
            and nInRangeEnemy ~= nil and #nInRangeEnemy == 0
            then
                return BOT_ACTION_DESIRE_HIGH, meepo
            end
        end

        if botHP < 0.3
        and J.IsRetreating(bot)
        and meepo ~= bot
        and meepo:DistanceFromFountain() < 500
        then
            return BOT_ACTION_DESIRE_HIGH, meepo
        end
    end

	if J.IsRetreating(bot)
	then
        local nRealAlly = CountRealAlliesNear(bot, 900)
        local nInRangeEnemy = J.GetNearbyHeroes(bot, 900, true, BOT_MODE_NONE)

        if nInRangeEnemy ~= nil and #nInRangeEnemy >= 1
        and ((#nInRangeEnemy > nRealAlly)
            or (botHP < 0.65 and bot:WasRecentlyDamagedByAnyHero(1.8)))
        and J.IsValidHero(nInRangeEnemy[1])
        and J.IsInRange(bot, nInRangeEnemy[1], 1000)
        and not J.IsSuspiciousIllusion(nInRangeEnemy[1])
        then
            local targetMeepo = nil
            local bestFtnDist = bot:DistanceFromFountain() - 400

            for _, meepo in pairs(Meepos)
            do
                if meepo ~= bot and J.IsValidHero(meepo) and meepo:IsAlive() then
                    local mFtnDist = meepo:DistanceFromFountain()
                    local mEnemies = J.GetNearbyHeroes(meepo, 1000, true, BOT_MODE_NONE)
                    if (mEnemies == nil or #mEnemies == 0) and mFtnDist < bestFtnDist then
                        targetMeepo = meepo
                        bestFtnDist = mFtnDist
                    end
                end
            end

            if targetMeepo ~= nil
            then
                return BOT_ACTION_DESIRE_HIGH, targetMeepo
            end
        end
	end

    if (J.IsGoingOnSomeone(bot) or J.IsInTeamFight(bot, 1000)) and botHP > 0.35 then
        if J.IsValidHero(botTarget)
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, nRadius)
        and not J.IsSuspiciousIllusion(botTarget)
        and (J.IsDisabled(botTarget)
            or botTarget:HasModifier('modifier_meepo_earthbind')
            or J.CanKillTarget(botTarget, nDamage, DAMAGE_TYPE_MAGICAL)
            or (J.IsInRange(bot, botTarget, math.max(220, nRadius - 60)) and botHP > 0.45))
        then
            return BOT_ACTION_DESIRE_HIGH, bot
        end
    end

    if J.IsFarming(bot)
    then
        local nEnemyLanecreeps = bot:GetNearbyLaneCreeps(nRadius, true)
        if nEnemyLanecreeps ~= nil and #nEnemyLanecreeps >= 2
        and J.GetMP(bot) > 0.25
        and (bAttacking or #nEnemyLanecreeps >= 3)
        then
            return BOT_ACTION_DESIRE_HIGH, bot
        end

        local nNeutralCreeps = bot:GetNearbyNeutralCreeps(nRadius)
        if nNeutralCreeps ~= nil and #nNeutralCreeps >= 2
        and J.GetMP(bot) > 0.22
        then
            return BOT_ACTION_DESIRE_HIGH, bot
        end
    end

    if J.IsLaning(bot)
    and J.GetMP(bot) > 0.29
	then
        local bCanLaneCS = J.IsCore(bot) or not J.IsThereNonSelfCoreNearby(1200)
		local nEnemyLaneCreeps = bot:GetNearbyLaneCreeps(nRadius, true)
        local canKillCreepsCount = 0

        if bCanLaneCS then
		    for _, creep in pairs(nEnemyLaneCreeps)
		    do
			    if J.IsValid(creep)
			    and J.CanKillTarget(creep, nDamage, DAMAGE_TYPE_MAGICAL)
			    then
                    canKillCreepsCount = canKillCreepsCount + 1
			    end
		    end

            if canKillCreepsCount >= 2
            then
                return BOT_ACTION_DESIRE_HIGH, bot
            end
        end

        local nInRangeEnemy = J.GetNearbyHeroes(bot,nRadius / 2.1, true, BOT_MODE_NONE)
        for _, enemyHero in pairs(nInRangeEnemy)
        do
            if J.IsValidHero(enemyHero)
            and J.CanCastOnNonMagicImmune(enemyHero)
            and not J.IsSuspiciousIllusion(enemyHero)
            and not enemyHero:HasModifier('modifier_abaddon_borrowed_time')
            and not enemyHero:HasModifier('modifier_dazzle_shallow_grave')
            and not enemyHero:HasModifier('modifier_oracle_false_promise_timer')
            and not enemyHero:HasModifier('modifier_templar_assassin_refraction_absorb')
            and J.GetMP(bot) > 0.76
            then
                return BOT_ACTION_DESIRE_HIGH, bot
            end
        end

        if bCanLaneCS then
		    for _, creep in pairs(nEnemyLaneCreeps)
		    do
			    if J.IsValid(creep)
			    and (J.IsKeyWordUnit('ranged', creep) or J.IsKeyWordUnit('siege', creep) or J.IsKeyWordUnit('flagbearer', creep))
			    and J.CanKillTarget(creep, nDamage, DAMAGE_TYPE_MAGICAL)
			    then
				    nInRangeEnemy = J.GetNearbyHeroes(bot,1600, true, BOT_MODE_NONE)

				    if nInRangeEnemy ~= nil and #nInRangeEnemy >= 1
				    and GetUnitToUnitDistance(creep, nInRangeEnemy[1]) <= 500
                    and botHP > 0.5 and not bot:WasRecentlyDamagedByAnyHero(2.7)
				    then
					    return BOT_ACTION_DESIRE_HIGH, bot
				    end
			    end
		    end
        end
	end

	if (J.IsDefending(bot) or J.IsPushing(bot))
	then
		local nEnemyLanecreeps = bot:GetNearbyLaneCreeps(nRadius, true)
		if nEnemyLanecreeps ~= nil and #nEnemyLanecreeps >= 3 and J.GetMP(bot) > 0.25
		then
			return BOT_ACTION_DESIRE_HIGH, bot
		end
	end

	-- Only poof healthy clones to assist another Meepo when REAL allies >= nearby enemies (NEVER use #Meepos >= #enemies!)
	if botHP > 0.55
    and not J.IsRetreating(bot)
    then
		for _, meepo in pairs(Meepos)
        do
            if meepo ~= bot and J.IsValidHero(meepo) and meepo:IsAlive() and not J.IsRetreating(meepo) then
                local realAllies = CountRealAlliesNear(meepo, 1100)
                local nInRangeEnemy = J.GetNearbyHeroes(meepo, 1100, true, BOT_MODE_NONE)

                if nInRangeEnemy ~= nil and #nInRangeEnemy >= 1
                and (realAllies >= #nInRangeEnemy or (#nInRangeEnemy == 1 and J.GetHP(meepo) >= 0.40))
                and GetUnitToUnitDistance(bot, meepo) > 1400
                and meepo:WasRecentlyDamagedByAnyHero(1.4)
                then
                    return BOT_ACTION_DESIRE_HIGH, meepo
                end
            end
		end
	end

    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderMegaMeepo()
    if J.IsMeepoClone(bot)
    or MegaMeepo == nil or MegaMeepo:IsNull() or not MegaMeepo:IsTrained() or MegaMeepo:IsHidden()
    or not J.CanCastAbility(MegaMeepo) then
        return BOT_ACTION_DESIRE_NONE
    end
    if nEnemyHeroes == nil or #nEnemyHeroes == 0 then
        return BOT_ACTION_DESIRE_NONE
    end
    local nRadius = MegaMeepo:GetSpecialValueInt('radius')
    if nRadius == nil or nRadius <= 0 then nRadius = 600 end
    local nearClones = 0
    local anyCloneDanger = false
    for _, m in pairs(Meepos) do
        if m ~= bot and J.IsValidHero(m) and m:IsAlive() and GetUnitToUnitDistance(bot, m) <= nRadius then
            nearClones = nearClones + 1
            if J.GetHP(m) < 0.55 and m:WasRecentlyDamagedByAnyHero(2.5) then
                anyCloneDanger = true
            end
        end
    end
    if nearClones < 1 then return BOT_ACTION_DESIRE_NONE end
    if anyCloneDanger or (botHP < 0.55 and bot:WasRecentlyDamagedByAnyHero(2.5)) then
        return BOT_ACTION_DESIRE_ABSOLUTE
    end
    if (#nEnemyHeroes >= 2 or J.IsInTeamFight(bot, 1200)) and nearClones >= 2
    and (J.IsGoingOnSomeone(bot) or J.IsDefending(bot) or bot:WasRecentlyDamagedByAnyHero(2.0)) then
        return BOT_ACTION_DESIRE_HIGH
    end
    return BOT_ACTION_DESIRE_NONE
end

function X.ConsiderMegaMeepoFling()
    if J.IsMeepoClone(bot)
    or MegaMeepoFling == nil or MegaMeepoFling:IsNull() or not MegaMeepoFling:IsTrained() or MegaMeepoFling:IsHidden()
    or not J.CanCastAbility(MegaMeepoFling) then
        return BOT_ACTION_DESIRE_NONE, nil
    end
    local nCastRange = MegaMeepoFling:GetCastRange()
    if nCastRange == nil or nCastRange <= 0 then nCastRange = 900 end
    if J.IsValidHero(botTarget) and J.IsInRange(bot, botTarget, nCastRange)
    and J.CanCastOnNonMagicImmune(botTarget) and not J.IsSuspiciousIllusion(botTarget) then
        return BOT_ACTION_DESIRE_HIGH, botTarget
    end
    for _, e in pairs(nEnemyHeroes or {}) do
        if J.IsValidHero(e) and J.IsInRange(bot, e, nCastRange)
        and J.CanCastOnNonMagicImmune(e) and not J.IsSuspiciousIllusion(e) then
            return BOT_ACTION_DESIRE_HIGH, e
        end
    end
    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderDig()
    if (Dig == nil or Dig:IsNull() or not Dig:IsTrained())
    or not J.CanCastAbility(Dig)
    then
        return BOT_ACTION_DESIRE_NONE
    end

    -- Modifier awareness: skip Dig when it won't help or interferes
    if bot:HasModifier('modifier_doom_bringer_doom') then
        return BOT_ACTION_DESIRE_NONE
    end

    if bot:HasModifier('modifier_oracle_false_promise_timer') then
        return BOT_ACTION_DESIRE_NONE
    end

    if bot:HasModifier('modifier_ice_blast') then
        if not bot:WasRecentlyDamagedByAnyHero(1.5) then
            return BOT_ACTION_DESIRE_NONE
        end
    end

    if botHP < 0.49 and ((nEnemyHeroes ~= nil and #nEnemyHeroes >= 1) or bot:WasRecentlyDamagedByAnyHero(2.5))
    then
        return BOT_ACTION_DESIRE_HIGH
    end

    return BOT_ACTION_DESIRE_NONE
end

return X
