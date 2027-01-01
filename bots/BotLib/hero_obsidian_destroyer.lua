local X = {}
local bot = GetBot()

local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local Strategy = require( GetScriptDirectory()..'/FunLib/aba_strategy' )
local Minion = dofile( GetScriptDirectory()..'/FunLib/aba_minion' )
local sTalentList = J.Skill.GetTalentList( bot )
local sAbilityList = J.Skill.GetAbilityList( bot )
local sRole = J.Item.GetRoleItemsBuyList( bot )

local tTalentTreeList = {
						['t25'] = {0, 10},
						['t20'] = {0, 10},
						['t15'] = {10, 0},
						['t10'] = {10, 0},
}

local tAllAbilityBuildList = {
						{2,1,3,1,1,6,1,3,3,3,6,2,2,2,6},--core (pos1/2/3)
						{2,3,2,1,2,6,2,3,3,3,6,1,1,1,6},--support (pos4/5: early Astral Imprisonment max)
}

local nAbilityBuildList = (sRole == "pos_4" or sRole == "pos_5") and tAllAbilityBuildList[2] or tAllAbilityBuildList[1]

local nTalentBuildList = J.Skill.GetTalentBuild( tTalentTreeList )

local sRoleItemsBuyList = {}

sRoleItemsBuyList['pos_2'] = {
    "item_tango",
    "item_double_branches",
    "item_faerie_fire",

    "item_null_talisman",
    "item_power_treads",
    "item_magic_wand",
    "item_meteor_hammer",--
    "item_blink",
    "item_witch_blade",
    "item_dragon_lance",
    "item_black_king_bar",--
    "item_force_staff",
    "item_hurricane_pike",--
    "item_devastator",--
    "item_sheepstick",--
    "item_ultimate_scepter_2",
    "item_travel_boots",
    "item_swift_blink",--
    "item_moon_shard",
    "item_travel_boots_2",--
}

sRoleItemsBuyList['pos_1'] = sRoleItemsBuyList['pos_2']

sRoleItemsBuyList['pos_3'] = sRoleItemsBuyList['pos_2']

sRoleItemsBuyList['pos_4'] = {
    "item_tango",
    "item_blood_grenade",
    "item_double_branches",
    "item_magic_stick",

    "item_magic_wand",
    "item_tranquil_boots",
    "item_meteor_hammer",--
    "item_blink",--
    "item_aether_lens",--
    "item_force_staff",--
    "item_aghanims_shard",
    "item_glimmer_cape",--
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
    "item_meteor_hammer",--
    "item_blink",--
    "item_aether_lens",--
    "item_glimmer_cape",--
    "item_force_staff",--
    "item_aghanims_shard",
    "item_guardian_greaves",--
    "item_lotus_orb",--
    "item_sheepstick",--
    "item_ultimate_scepter_2",
    "item_moon_shard",
}

X['sBuyList'] = sRoleItemsBuyList[sRole]

X['sSellList'] = {
    "item_witch_blade",
    "item_null_talisman",

    "item_dragon_lance",
    "item_magic_wand",

    "item_black_king_bar",
    "item_null_talisman",

    "item_devastator",
    "item_magic_wand",

    "item_sheepstick",
    "item_meteor_hammer",

    "item_travel_boots",
    "item_power_treads",

    "item_glimmer_cape",
    "item_blood_grenade",

    "item_lotus_orb",
    "item_magic_wand",

    "item_sheepstick",
    "item_magic_wand",

    "item_sheepstick",
    "item_blood_grenade",
}

if J.Role.IsPvNMode() or J.Role.IsAllShadow() then X['sBuyList'], X['sSellList'] = { 'PvN_mid' }, {} end

nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] = J.SetUserHeroInit( nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] )

X['sSkillList'] = J.Skill.GetSkillList( sAbilityList, nAbilityBuildList, sTalentList, nTalentBuildList )

X['bDeafaultAbility'] = false
X['bDeafaultItem'] = false

function X.MinionThink(hMinionUnit)

	if Minion.IsValidUnit( hMinionUnit )
	then
		Minion.IllusionThink( hMinionUnit )
	end
end

local ArcaneOrb             = bot:GetAbilityByName('obsidian_destroyer_arcane_orb')
local AstralImprisonment    = bot:GetAbilityByName('obsidian_destroyer_astral_imprisonment')
local SanitysEclipse        = bot:GetAbilityByName('obsidian_destroyer_sanity_eclipse')
local Objurgation           = bot:GetAbilityByName('obsidian_destroyer_objurgation')

local ArcaneOrbDesire, ArcaneOrbTarget
local AstralImprisonmentDesire, AstralImprisonmentTarget
local SanitysEclipseDesire, SanitysEclipseLocation
local ObjurgationDesire

local function GetSpellManaReserve()
    local nReserve = 0
    if AstralImprisonment ~= nil and not AstralImprisonment:IsNull() and AstralImprisonment:IsTrained()
    and AstralImprisonment:GetCooldownTimeRemaining() <= 3
    then
        nReserve = math.max(nReserve, (AstralImprisonment ~= nil and not AstralImprisonment:IsNull() and AstralImprisonment:GetManaCost() or 0) or 0)
    end
    if Objurgation ~= nil and not Objurgation:IsNull() and Objurgation:IsTrained()
    and Objurgation:GetCooldownTimeRemaining() <= 3
    then
        nReserve = math.max(nReserve, (Objurgation ~= nil and not Objurgation:IsNull() and Objurgation:GetManaCost() or 0) or 0)
    end
    if SanitysEclipse ~= nil and not SanitysEclipse:IsNull() and SanitysEclipse:IsTrained()
    and SanitysEclipse:GetCooldownTimeRemaining() <= 5
    then
        nReserve = math.max(nReserve, (SanitysEclipse ~= nil and not SanitysEclipse:IsNull() and SanitysEclipse:GetManaCost() or 0) or 0)
    end
    return nReserve
end

function X.SkillsComplement()
    if J.CanNotUseAbility(bot) then return end

    ArcaneOrb = bot:GetAbilityByName('obsidian_destroyer_arcane_orb')
    AstralImprisonment = bot:GetAbilityByName('obsidian_destroyer_astral_imprisonment')
    SanitysEclipse = bot:GetAbilityByName('obsidian_destroyer_sanity_eclipse')
    Objurgation = bot:GetAbilityByName('obsidian_destroyer_objurgation')

    -- Priority 0: Timed (BKB ->) Meteor Hammer follow-up on ANY Astral-Imprisoned enemy hero (Pos 1-5)
    if X.ConsiderAstralMeteorFollowup() then
        return
    end

    -- Priority 1: Blink -> Astral Imprisonment initiation (pairs directly into timed BKB + Meteor Hammer!)
    if X.ConsiderBlinkAstralCombo() then
        return
    end

	if ArcaneOrb ~= nil and not ArcaneOrb:IsNull() and ArcaneOrb:IsTrained()
	then
		local nManaReserve = GetSpellManaReserve()
		local nCurMana = bot:GetMana()
		local nMP = J.GetMP(bot)

		if (ArcaneOrb ~= nil and not ArcaneOrb:IsNull() and ArcaneOrb:GetAutoCastState())
		then
			if nCurMana < nManaReserve or nMP < 0.20
			then
				ArcaneOrb:ToggleAutoCast()
			end
		elseif ((bot:GetLevel() >= 7 and nMP > 0.25) or (bot:GetLevel() >= 5 and ArcaneOrb:GetLevel() >= 2 and nMP > 0.36))
		and nCurMana >= nManaReserve + 90
		then
			ArcaneOrb:ToggleAutoCast()
		end
	end

    ObjurgationDesire = X.ConsiderObjurgation()
    if ObjurgationDesire > 0
    then
        bot:Action_UseAbility(Objurgation)
        return
    end

    SanitysEclipseDesire, SanitysEclipseLocation = X.ConsiderSanitysEclipse()
    if SanitysEclipseDesire > 0
    then
        bot:Action_UseAbilityOnLocation(SanitysEclipse, SanitysEclipseLocation)
        return
    end

    AstralImprisonmentDesire, AstralImprisonmentTarget = X.ConsiderAstralImprisonment()
    if AstralImprisonmentDesire > 0
    then
        bot:Action_UseAbilityOnEntity(AstralImprisonment, AstralImprisonmentTarget)
        return
    end

    ArcaneOrbDesire, ArcaneOrbTarget = X.ConsiderArcaneOrb()
    if ArcaneOrbDesire > 0 and J.IsValid(ArcaneOrbTarget) and not ArcaneOrbTarget:IsAttackImmune()
    then
        bot:Action_UseAbilityOnEntity(ArcaneOrb, ArcaneOrbTarget)
        return
    end
end

function X.ConsiderArcaneOrb()
    if ArcaneOrb == nil or not J.CanCastAbility(ArcaneOrb)
    or ArcaneOrb:GetAutoCastState()
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    if bot:GetMana() < GetSpellManaReserve() or J.GetMP(bot) < 0.20
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    local nMul = ArcaneOrb:GetSpecialValueInt('mana_pool_damage_pct') / 100
    local nDamage = bot:GetAttackDamage() + bot:GetMana() * nMul
    local nAttackRange = bot:GetAttackRange()
    local botTarget = J.GetProperTarget(bot)

    if J.IsGoingOnSomeone(bot)
	then
        local weakestTarget = J.GetVulnerableWeakestUnit(bot, true, true, nAttackRange)
        local nInRangeAlly = J.GetNearbyHeroes(bot,800, false, BOT_MODE_NONE)

		if J.IsValidTarget(weakestTarget)
        and J.CanCastOnNonMagicImmune(weakestTarget)
        and not J.IsSuspiciousIllusion(weakestTarget)
        and not weakestTarget:HasModifier('modifier_abaddon_borrowed_time')
        and not weakestTarget:HasModifier('modifier_dazzle_shallow_grave')
        and not weakestTarget:HasModifier('modifier_necrolyte_reapers_scythe')
        and not weakestTarget:HasModifier('modifier_templar_assassin_refraction_absorb')
		then
            local nTargetInRangeAlly = J.GetNearbyHeroes(weakestTarget, 800, false, BOT_MODE_NONE)

            if nInRangeAlly ~= nil and nTargetInRangeAlly ~= nil
            and #nInRangeAlly >= #nTargetInRangeAlly
            then
                return BOT_ACTION_DESIRE_HIGH, weakestTarget
            end
		end
	end

    if J.IsLaning(bot)
    and (J.IsCore(bot) or not J.IsThereNonSelfCoreNearby(1200))
    and J.GetMP(bot) > 0.45
	then
		local nEnemyLaneCreeps = bot:GetNearbyLaneCreeps(nAttackRange + 150, true)
		local nRawAtk = bot:GetAttackDamage() or 50

		for _, creep in pairs(nEnemyLaneCreeps)
		do
			if J.IsValid(creep)
			and J.CanKillTarget(creep, nDamage, DAMAGE_TYPE_PURE)
			then
				local isPriorityCreep = J.IsKeyWordUnit('ranged', creep) or J.IsKeyWordUnit('siege', creep)
				local nCreepInRangeHero = J.GetEnemiesNearLoc(creep:GetLocation(), 600)
				if isPriorityCreep and nCreepInRangeHero ~= nil and #nCreepInRangeHero >= 1
				then
					return BOT_ACTION_DESIRE_HIGH, creep
				end
				-- Secure melee CS too when base right-click alone cannot finish it (e.g. under attack-damage reduction aura!)
				if J.GetMP(bot) > 0.52 and creep:GetHealth() > nRawAtk * 0.92
				then
					return BOT_ACTION_DESIRE_HIGH, creep
				end
			end
		end
	end

    if (J.IsFarming(bot) or J.IsPushing(bot))
    and J.GetMP(bot) > 0.40
    and J.IsValid(botTarget)
    and botTarget:IsCreep()
    and not botTarget:IsMagicImmune()
    and botTarget:GetHealth() >= 180
    and J.IsInRange(bot, botTarget, nAttackRange + 80)
    then
        return BOT_ACTION_DESIRE_HIGH, botTarget
    end

    if J.IsDoingRoshan(bot)
    then
        if J.IsRoshan(botTarget)
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, 500)
        and J.IsAttacking(bot)
        then
            return BOT_ACTION_DESIRE_HIGH, botTarget
        end
    end

    if J.IsDoingTormentor(bot)
    then
        if J.IsTormentor(botTarget)
        and J.IsInRange(bot, botTarget, 400)
        and J.IsAttacking(bot)
        then
            return BOT_ACTION_DESIRE_HIGH, botTarget
        end
    end

    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderAstralImprisonment()
    if AstralImprisonment == nil or not J.CanCastAbility(AstralImprisonment)
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    local nCastRange = AstralImprisonment:GetCastRange()
	local nDamage = AstralImprisonment:GetSpecialValueInt('damage')
    local nDuration = AstralImprisonment:GetSpecialValueInt('prison_duration')
    local botTarget = J.GetProperTarget(bot)

    local nEnemyHeroes = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
    for _, enemyHero in pairs(nEnemyHeroes)
    do
        if J.IsValidHero(enemyHero)
        and J.CanCastOnNonMagicImmune(enemyHero)
        and not J.IsSuspiciousIllusion(enemyHero)
        then
            if enemyHero:IsChanneling() or J.IsCastingUltimateAbility(enemyHero)
            then
                return BOT_ACTION_DESIRE_HIGH, enemyHero
            end

            local nInRangeAlly = J.GetNearbyHeroes(bot,1000, false, BOT_MODE_NONE)

            if J.CanKillTarget(enemyHero, nDamage, DAMAGE_TYPE_MAGICAL)
            and not enemyHero:HasModifier('modifier_abaddon_borrowed_time')
            and not enemyHero:HasModifier('modifier_dazzle_shallow_grave')
            and not enemyHero:HasModifier('modifier_oracle_false_promise_timer')
            and not enemyHero:HasModifier('modifier_templar_assassin_refraction_absorb')
            and nInRangeAlly ~= nil and #nInRangeAlly <= 1
            then
                return BOT_ACTION_DESIRE_HIGH, enemyHero
            end
        end
    end

    -- Proactive ally save (any fight or skirmish; higher threshold for pos_4/pos_5 support OD)
    local nSaveHPThreshold = J.IsCore(bot) and 0.33 or 0.42
    local nSaveAllyList = J.GetNearbyHeroes(bot, nCastRange, false, BOT_MODE_NONE)
    for _, allyHero in pairs(nSaveAllyList)
    do
        if J.IsValidHero(allyHero)
        and not allyHero:IsIllusion()
        and not allyHero:HasModifier('modifier_abaddon_borrowed_time')
        and not allyHero:HasModifier('modifier_dazzle_shallow_grave')
        and not allyHero:HasModifier('modifier_oracle_false_promise_timer')
        then
            if allyHero:HasModifier('modifier_enigma_black_hole_pull')
            or allyHero:HasModifier('modifier_faceless_void_chronosphere_freeze')
            or allyHero:HasModifier('modifier_legion_commander_duel')
            or allyHero:HasModifier('modifier_necrolyte_reapers_scythe')
            or allyHero:HasModifier('modifier_batrider_flaming_lasso')
            or allyHero:HasModifier('modifier_pudge_dismember')
            or (allyHero:WasRecentlyDamagedByAnyHero(2.0) and J.GetHP(allyHero) < nSaveHPThreshold and not allyHero:IsChanneling())
            then
                return BOT_ACTION_DESIRE_HIGH, allyHero
            end
        end
    end

	if J.IsInTeamFight(bot, 1200)
	then
        local strongestTarget = J.GetStrongestUnit(nCastRange + 150, bot, true, false, nDuration)
        if strongestTarget == nil
        then
            strongestTarget = J.GetStrongestUnit(nCastRange + 250, bot, true, true, nDuration)
        end
        if J.IsValidTarget(strongestTarget) then
            local nTargetInRangeAlly = J.GetNearbyHeroes(strongestTarget, 800, false, BOT_MODE_NONE)
            if #nTargetInRangeAlly >= 2 then
                if J.IsInRange(bot, strongestTarget, nCastRange)
                and not J.IsSuspiciousIllusion(strongestTarget)
                and not J.IsDisabled(strongestTarget)
                and not J.IsTaunted(strongestTarget)
                and not strongestTarget:HasModifier('modifier_abaddon_borrowed_time')
                and not strongestTarget:HasModifier('modifier_dazzle_shallow_grave')
                and not strongestTarget:HasModifier('modifier_enigma_black_hole_pull')
                and not strongestTarget:HasModifier('modifier_faceless_void_chronosphere_freeze')
                and not strongestTarget:HasModifier('modifier_necrolyte_reapers_scythe')
                and not strongestTarget:HasModifier('modifier_templar_assassin_refraction_absorb')
                then
                    return BOT_ACTION_DESIRE_HIGH, strongestTarget
                end
            end
        end
	end

    if J.IsGoingOnSomeone(bot)
	then
		if J.IsValidTarget(botTarget)
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, nCastRange)
        and not J.IsSuspiciousIllusion(botTarget)
        and not J.IsDisabled(botTarget)
        and not J.IsTaunted(botTarget)
        and not botTarget:HasModifier('modifier_abaddon_borrowed_time')
        and not botTarget:HasModifier('modifier_dazzle_shallow_grave')
        and not botTarget:HasModifier('modifier_enigma_black_hole_pull')
        and not botTarget:HasModifier('modifier_faceless_void_chronosphere_freeze')
        and not botTarget:HasModifier('modifier_necrolyte_reapers_scythe')
        and not botTarget:HasModifier('modifier_templar_assassin_refraction_absorb')
		then
            local nInRangeAlly = J.GetNearbyHeroes(bot, 1000, false, BOT_MODE_NONE)
            -- 1v1
            local nTargetInRangeAlly = J.GetNearbyHeroes(botTarget, 1000, false, BOT_MODE_NONE)
            if #nInRangeAlly <= 1 and #nTargetInRangeAlly <= 1 then return BOT_ACTION_DESIRE_HIGH, botTarget end

            -- has more then 1 enemy and target has high hp
            if #nTargetInRangeAlly >= 2 and J.GetHP(botTarget) > 0.8 then return BOT_ACTION_DESIRE_HIGH, botTarget end

            local isChasing = J.IsChasingTarget(bot, botTarget)
            -- more ally v less enemy but target not running
            if #nInRangeAlly >= 2 and #nTargetInRangeAlly <= 1 and not isChasing then return BOT_ACTION_DESIRE_NONE, nil end
            if #nInRangeAlly > 2 and #nInRangeAlly > #nTargetInRangeAlly and not isChasing then return BOT_ACTION_DESIRE_NONE, nil end

            -- more ally v less enemy and target running
            if #nInRangeAlly >= #nTargetInRangeAlly and isChasing then return BOT_ACTION_DESIRE_HIGH, botTarget end
            local nInLongRangeAlly = J.GetNearbyHeroes(bot, 1600, false, BOT_MODE_NONE)
            if #nInLongRangeAlly > #nInRangeAlly
            and #nInLongRangeAlly > #nTargetInRangeAlly
            and J.IsRunning(botTarget)
            then
                return BOT_ACTION_DESIRE_HIGH, botTarget
            end
		end
	end

    if J.IsRetreating(bot)
    then
        local nInRangeAlly = J.GetNearbyHeroes(bot,800, false, BOT_MODE_NONE)
        local nInRangeEnemy = J.GetNearbyHeroes(bot,800, true, BOT_MODE_NONE)

        if nInRangeAlly ~= nil and nInRangeEnemy
        and J.IsValidHero(nInRangeEnemy[1])
        and J.CanCastOnNonMagicImmune(nInRangeEnemy[1])
        and J.IsInRange(bot, nInRangeEnemy[1], nCastRange)
        and J.IsRunning(nInRangeEnemy[1])
        and nInRangeEnemy[1]:IsFacingLocation(bot:GetLocation(), 30)
        and not J.IsSuspiciousIllusion(nInRangeEnemy[1])
        and not J.IsDisabled(nInRangeEnemy[1])
        and not nInRangeEnemy[1]:HasModifier('modifier_enigma_black_hole_pull')
        and not nInRangeEnemy[1]:HasModifier('modifier_faceless_void_chronosphere_freeze')
        and not nInRangeEnemy[1]:HasModifier('modifier_necrolyte_reapers_scythe')
        then
            local nTargetInRangeAlly = J.GetNearbyHeroes(nInRangeEnemy[1], 800, false, BOT_MODE_NONE)

            if nTargetInRangeAlly ~= nil
            and ((#nTargetInRangeAlly > #nInRangeAlly)
                or (J.GetHP(bot) < 0.72 and bot:WasRecentlyDamagedByAnyHero(1.9)))
            then
                return BOT_ACTION_DESIRE_HIGH, nInRangeEnemy[1]
            end
        end
    end

    if J.IsLaning(bot)
    and J.IsInLaningPhase()
	then
		if J.GetMP(bot) > 0.65
        then
            local nInRangeEnemy = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
            for _, enemyHero in pairs(nInRangeEnemy)
            do
                if J.IsValidHero(enemyHero)
                and J.CanCastOnNonMagicImmune(enemyHero)
                and J.IsAttacking(enemyHero)
                and not J.IsSuspiciousIllusion(enemyHero)
                and not J.IsDisabled(enemyHero)
                and not enemyHero:IsDisarmed()
                then
                    return BOT_ACTION_DESIRE_HIGH, enemyHero
                end
            end
        end
	end

    if J.IsDoingTormentor(bot)
    then
        if J.IsTormentor(botTarget)
        and J.IsInRange(bot, botTarget, 400)
        then
            if J.GetHP(bot) < 0.2
            then
                return BOT_ACTION_DESIRE_HIGH, bot
            end

            local nInRangeAlly = J.GetNearbyHeroes(bot,nCastRange, false, BOT_MODE_NONE)
            for _, allyHero in pairs(nInRangeAlly)
            do
                if J.IsValidHero(allyHero)
                and J.GetHP(allyHero) < 0.3
                and not allyHero:IsIllusion()
                and not allyHero:HasModifier('modifier_abaddon_borrowed_time')
                and not allyHero:HasModifier('modifier_dazzle_shallow_grave')
                and not allyHero:HasModifier('modifier_templar_assassin_refraction_absorb')
                then
                    return BOT_ACTION_DESIRE_HIGH, allyHero
                end
            end
        end
    end

    local nAllyHeroes = J.GetNearbyHeroes(bot,nCastRange, false, BOT_MODE_NONE)
    for _, allyHero in pairs(nAllyHeroes)
    do
        local nAllyInRangeEnemy = J.GetNearbyHeroes(allyHero, nCastRange, true, BOT_MODE_NONE)

        if J.IsRetreating(allyHero)
        and allyHero:WasRecentlyDamagedByAnyHero(1.6)
        and not allyHero:IsChanneling()
        and not allyHero:IsIllusion()
        and J.GetMP(bot) > 0.31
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
            and not nAllyInRangeEnemy[1]:HasModifier('modifier_legion_commander_duel')
            and not nAllyInRangeEnemy[1]:HasModifier('modifier_enigma_black_hole_pull')
            and not nAllyInRangeEnemy[1]:HasModifier('modifier_faceless_void_chronosphere_freeze')
            and not nAllyInRangeEnemy[1]:HasModifier('modifier_necrolyte_reapers_scythe')
            then
                return BOT_ACTION_DESIRE_HIGH, nAllyInRangeEnemy[1]
            end
        end
    end

    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderSanitysEclipse()
    if SanitysEclipse == nil or not J.CanCastAbility(SanitysEclipse)
    then
        return BOT_ACTION_DESIRE_NONE, 0
    end

	local nCastRange = SanitysEclipse:GetCastRange()
	local nMultiplier = SanitysEclipse:GetSpecialValueFloat('damage_multiplier')
	if nMultiplier == nil or nMultiplier <= 0 then nMultiplier = 0.35 end
    local nBaseDamage = SanitysEclipse:GetSpecialValueFloat('base_damage')
    if nBaseDamage == nil or nBaseDamage <= 0 then nBaseDamage = 180 end
    local nRadius = SanitysEclipse:GetSpecialValueInt('radius')
    if nRadius == nil or nRadius <= 0 then nRadius = 500 end

    if J.IsInTeamFight(bot, 1200)
    then
        local nLocationAoE = bot:FindAoELocation(true, true, bot:GetLocation(), nCastRange, nRadius, 0, 0)
        if nLocationAoE ~= nil and nLocationAoE.count >= 2 and nLocationAoE.targetloc ~= nil
        then
            local nInRangeEnemy = J.GetEnemiesNearLoc(nLocationAoE.targetloc, nRadius)
            local nValidCount = 0
            local nKillCount = 0
            local nTotalDamage = 0
            for _, enemyHero in pairs(nInRangeEnemy)
            do
                if J.IsValidTarget(enemyHero)
                and J.CanCastOnNonMagicImmune(enemyHero)
                and not J.IsSuspiciousIllusion(enemyHero)
                and not enemyHero:HasModifier('modifier_abaddon_borrowed_time')
                and not enemyHero:HasModifier('modifier_dazzle_shallow_grave')
                and not enemyHero:HasModifier('modifier_oracle_false_promise_timer')
                then
                    nValidCount = nValidCount + 1
                    local nManaDiff = math.max(0, bot:GetMaxMana() - enemyHero:GetMaxMana())
                    local nTargetDamage = nBaseDamage + nManaDiff * nMultiplier
                    nTotalDamage = nTotalDamage + nTargetDamage
                    if J.CanKillTarget(enemyHero, nTargetDamage, DAMAGE_TYPE_MAGICAL)
                    then
                        nKillCount = nKillCount + 1
                    end
                end
            end

            if nValidCount >= 2
            and (nKillCount >= 1 or nTotalDamage >= 900)
            then
                return BOT_ACTION_DESIRE_HIGH, nLocationAoE.targetloc
            end
        end
    end

    if J.IsGoingOnSomeone(bot)
	then
        local nInRangeAlly = J.GetNearbyHeroes(bot,1200, false, BOT_MODE_NONE)

        local nInRangeEnemy = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
        for _, enemyHero in pairs(nInRangeEnemy)
        do
            if J.IsValidTarget(enemyHero)
            and J.CanCastOnNonMagicImmune(enemyHero)
            and not J.IsSuspiciousIllusion(enemyHero)
            and not enemyHero:HasModifier('modifier_abaddon_borrowed_time')
            and not enemyHero:HasModifier('modifier_dazzle_shallow_grave')
            and not enemyHero:HasModifier('modifier_enigma_black_hole_pull')
            and not enemyHero:HasModifier('modifier_faceless_void_chronosphere_freeze')
            and not enemyHero:HasModifier('modifier_legion_commander_duel')
            and not enemyHero:HasModifier('modifier_necrolyte_reapers_scythe')
            and not enemyHero:HasModifier('modifier_oracle_false_promise_timer')
            then
                local nTargetInRangeAlly = J.GetNearbyHeroes(enemyHero, 1200, false, BOT_MODE_NONE)
                local nManaDiff = math.max(0, bot:GetMaxMana() - enemyHero:GetMaxMana())
                local nDamage = nManaDiff * nMultiplier

                if nInRangeAlly ~= nil and nTargetInRangeAlly ~= nil
                and #nInRangeAlly >= #nTargetInRangeAlly
                and J.CanKillTarget(enemyHero, nBaseDamage + nDamage, DAMAGE_TYPE_MAGICAL)
                then
                    return BOT_ACTION_DESIRE_HIGH, enemyHero:GetLocation()
                end
            end
        end
	end

    return BOT_ACTION_DESIRE_NONE, 0
end

function X.ConsiderObjurgation()
    if Objurgation == nil or not J.CanCastAbility(Objurgation)
    then
        return BOT_ACTION_DESIRE_NONE
    end

    if J.IsInTeamFight(bot, 1200)
    then
        if J.GetHP(bot) < 0.75
        and bot:WasRecentlyDamagedByAnyHero(2)
        then
            return BOT_ACTION_DESIRE_HIGH
        end

        local nInRangeEnemy = J.GetNearbyHeroes(bot, 800, true, BOT_MODE_NONE)
        if nInRangeEnemy ~= nil and #nInRangeEnemy >= 2
        and J.GetHP(bot) < 0.85
        and bot:WasRecentlyDamagedByAnyHero(2)
        then
            return BOT_ACTION_DESIRE_HIGH
        end
    end

    if J.IsGoingOnSomeone(bot)
    then
        local botTarget = J.GetProperTarget(bot)
        local nInRangeEnemy = J.GetNearbyHeroes(bot, 800, true, BOT_MODE_NONE)

        if J.IsValidTarget(botTarget)
        and nInRangeEnemy ~= nil and #nInRangeEnemy >= 1
        and J.IsInRange(bot, botTarget, bot:GetAttackRange() + 200)
        and J.GetHP(bot) < 0.75
        and bot:WasRecentlyDamagedByAnyHero(2)
        then
            return BOT_ACTION_DESIRE_HIGH
        end
    end

    if J.IsRetreating(bot)
    then
        if J.GetHP(bot) < 0.5
        and bot:WasRecentlyDamagedByAnyHero(2)
        then
            return BOT_ACTION_DESIRE_HIGH
        end
    end

    return BOT_ACTION_DESIRE_NONE
end

local function GetAvailableBlinkItem()
    for _, nm in ipairs({ 'item_blink', 'item_swift_blink', 'item_arcane_blink', 'item_overwhelming_blink' }) do
        local it = J.IsItemAvailable(nm)
        if it ~= nil and not it:IsNull() and it:IsFullyCastable() then
            return it
        end
    end
    return nil
end

-- Universal Pos 1-5 OD Meteor Hammer timing follow-up:
-- Scans UNIT_LIST_ENEMY_HEROES directly because Astral-imprisoned enemies are IsInvulnerable() & IsOutOfGame()!
-- Meteor Hammer takes 2.0s channel + 0.5s land = 2.50s total; starts channel cleanly in the [0.55s, 2.58s] window
-- and pops BKB first whenever nearby enemy interrupts/threats exist so the channel finishes uninterrupted.
function X.ConsiderAstralMeteorFollowup()
    if J.IsRetreating(bot) then
        bot._odMeteorWaitUntil = nil
        return false
    end

    local meteor = J.IsItemAvailable('item_meteor_hammer')
    if meteor == nil or meteor:IsNull() or not meteor:IsFullyCastable() then
        bot._odMeteorWaitUntil = nil
        return false
    end
    if bot:GetMana() < (meteor:GetManaCost() or 100) then
        return false
    end

    local aether = J.IsItemAvailable('item_aether_lens')
    local meteorRange = 600 + ((aether ~= nil and not aether:IsNull()) and 225 or 0)
    local bLoc = bot:GetLocation()

    local bestEnemy, bestRem, bestLoc = nil, 99, nil
    for _, enemy in ipairs(GetUnitList(UNIT_LIST_ENEMY_HEROES) or {}) do
        if enemy ~= nil and not enemy:IsNull() and enemy:IsAlive()
        and not J.IsSuspiciousIllusion(enemy)
        and enemy:HasModifier('modifier_obsidian_destroyer_astral_imprisonment_prison') then
            local eLoc = enemy:GetLocation()
            if eLoc ~= nil and J.GetDistance(bLoc, eLoc) <= meteorRange + 360 then
                local rem = J.GetModifierTime(enemy, 'modifier_obsidian_destroyer_astral_imprisonment_prison') or 0
                if rem > 0.35 and rem < bestRem then
                    bestEnemy, bestRem, bestLoc = enemy, rem, eLoc
                end
            end
        end
    end

    if bestEnemy == nil or bestLoc == nil then
        bot._odMeteorWaitUntil = nil
        return false
    end

    local dist = J.GetDistance(bLoc, bestLoc)
    -- Target still has >2.58s left in Astral (e.g. Lv4 4.0s): step into cast range and hold position cleanly
    if bestRem > 2.58 then
        bot._odMeteorWaitUntil = DotaTime() + 0.35
        bot._odMeteorTargetLoc = bestLoc
        if dist > meteorRange - 45 then
            bot:Action_MoveToLocation(bestLoc)
        end
        return true
    end

    -- Golden impact window [0.55s .. 2.58s]: walk in if slightly out of range, else pop BKB (if needed) + Meteor Hammer!
    if bestRem >= 0.55 then
        if dist > meteorRange - 15 then
            bot._odMeteorWaitUntil = DotaTime() + 0.25
            bot._odMeteorTargetLoc = bestLoc
            bot:Action_MoveToLocation(bestLoc)
            return true
        end

        local bkb = J.IsItemAvailable('item_black_king_bar')
        local bNeedBkb = false
        if bkb ~= nil and not bkb:IsNull() and bkb:IsFullyCastable() and not bot:IsMagicImmune() then
            local otherEnemies = J.GetNearbyHeroes(bot, 1150, true, BOT_MODE_NONE) or {}
            local enemyTowers = bot:GetNearbyTowers(900, true) or {}
            if #otherEnemies >= 1 or #enemyTowers >= 1 or bot:WasRecentlyDamagedByAnyHero(2.5) or J.IsInTeamFight(bot, 1200) then
                bNeedBkb = true
            end
        end

        bot._odMeteorWaitUntil = nil
        bot._odMeteorTargetLoc = nil
        if bNeedBkb then
            bot:Action_ClearActions(false)
            bot:ActionQueue_UseAbility(bkb)
            bot:ActionQueue_UseAbilityOnLocation(meteor, bestLoc)
        else
            bot:Action_UseAbilityOnLocation(meteor, bestLoc)
        end
        return true
    end

    bot._odMeteorWaitUntil = nil
    return false
end

-- Universal Pos 1-5 Blink -> Astral Imprisonment initiation combo (leads straight into BKB -> Meteor Hammer)
function X.ConsiderBlinkAstralCombo()
    if AstralImprisonment == nil or not J.CanCastAbility(AstralImprisonment) then return false end
    if J.IsRetreating(bot) or J.GetHP(bot) < 0.55 then return false end
    if not (J.IsGoingOnSomeone(bot) or J.IsInTeamFight(bot, 1400)) then return false end

    local blink = GetAvailableBlinkItem()
    if blink == nil then return false end

    local meteor = J.IsItemAvailable('item_meteor_hammer')
    local hasMeteorReady = (meteor ~= nil and not meteor:IsNull() and meteor:IsFullyCastable()
        and bot:GetMana() >= (AstralImprisonment:GetManaCost() or 120) + (meteor:GetManaCost() or 100))
    local bkb = J.IsItemAvailable('item_black_king_bar')
    local hasBkbReady = (bkb ~= nil and not bkb:IsNull() and bkb:IsFullyCastable()) or bot:IsMagicImmune()

    local astralRange = AstralImprisonment:GetCastRange() or 600
    local blinkRange = 1150
    local bLoc = bot:GetLocation()

    local bestTarget, bestScore = nil, -1
    local enemies = J.GetNearbyHeroes(bot, 1600, true, BOT_MODE_NONE) or {}
    for _, eh in ipairs(enemies) do
        if J.IsValidHero(eh)
        and J.CanCastOnNonMagicImmune(eh)
        and not J.IsSuspiciousIllusion(eh)
        and not J.IsDisabled(eh)
        and not eh:IsInvulnerable()
        and not eh:HasModifier('modifier_abaddon_borrowed_time')
        and not eh:HasModifier('modifier_dazzle_shallow_grave') then
            local eLoc = eh:GetLocation()
            local d = J.GetDistance(bLoc, eLoc)
            if d > astralRange + 60 and d <= blinkRange + astralRange - 120 then
                local jumpLoc = J.VectorTowards(eLoc, bLoc, 260)
                local pastRax = Strategy.IsPastEnemyBarracksLine ~= nil and Strategy.IsPastEnemyBarracksLine(jumpLoc, nil, true) or false
                if not pastRax then
                    local enAround = #(J.GetEnemiesNearLoc(eLoc, 1000) or {})
                    local alAround = #(J.GetAlliesNearLoc(eLoc, 1300) or {})
                    -- Only Blink-Astral initiate when safe (1v1/1v2 pickoff with Meteor, OR BKB ready, OR >=2 allies backing up)
                    local safeCommit = (enAround <= 2 and (hasMeteorReady or alAround >= 2))
                        or (hasBkbReady and alAround >= enAround - 1)
                        or (alAround >= enAround + 1)
                    if safeCommit and (hasMeteorReady or alAround >= 2) then
                        local sc = (eh:GetNetWorth() or 2000) * 0.05 + (1.0 - J.GetHP(eh)) * 500 + (eh:IsChanneling() and 800 or 0) - d * 0.25
                        if sc > bestScore then
                            bestScore = sc
                            bestTarget = eh
                        end
                    end
                end
            end
        end
    end

    if bestTarget == nil then return false end

    local eLoc = bestTarget:GetLocation()
    local jumpLoc = J.VectorTowards(eLoc, bLoc, 260)
    if J.GetDistance(bLoc, jumpLoc) > blinkRange then
        jumpLoc = J.VectorTowards(bLoc, eLoc, blinkRange - 20)
    end
    if J.GetDistance(jumpLoc, eLoc) > astralRange - 20 then return false end

    J.SetCombatTarget(bot, bestTarget)
    bot._odMeteorWaitUntil = hasMeteorReady and (DotaTime() + 0.55) or nil
    bot._odMeteorTargetLoc = eLoc
    bot:Action_ClearActions(false)
    bot:ActionQueue_UseAbilityOnLocation(blink, jumpLoc)
    bot:ActionQueue_UseAbilityOnEntity(AstralImprisonment, bestTarget)
    return true
end

return X