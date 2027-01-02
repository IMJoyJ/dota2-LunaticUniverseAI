local X             = {}
local bot           = GetBot()

local J             = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local Minion        = dofile( GetScriptDirectory()..'/FunLib/aba_minion' )
local sTalentList   = J.Skill.GetTalentList( bot )
local sAbilityList  = J.Skill.GetAbilityList( bot )
local sRole   = J.Item.GetRoleItemsBuyList( bot )

local tTalentTreeList = {
                        {--pos4
                            ['t25'] = {0, 10},
                            ['t20'] = {10, 0},
                            ['t15'] = {0, 10},
                            ['t10'] = {0, 10},
                        },
                        {--pos5
                            ['t25'] = {0, 10},
                            ['t20'] = {10, 0},
                            ['t15'] = {0, 10},
                            ['t10'] = {0, 10},
                        }
}

local tAllAbilityBuildList = {
                        {2,1,2,1,2,6,2,3,3,3,6,3,1,1,6},--pos3,4
                        {1,2,2,3,2,6,2,1,1,1,6,3,3,3,6},--pos5
                        {1,2,1,2,1,6,1,2,2,3,6,3,3,3,6},--pos1,2
}

local nAbilityBuildList
local nTalentBuildList

if sRole == "pos_3" or sRole == "pos_4"
then
    nAbilityBuildList   = tAllAbilityBuildList[1]
    nTalentBuildList    = J.Skill.GetTalentBuild(tTalentTreeList[1])
elseif sRole == "pos_5"
then
    nAbilityBuildList   = tAllAbilityBuildList[2]
    nTalentBuildList    = J.Skill.GetTalentBuild(tTalentTreeList[2])
else
    nAbilityBuildList   = tAllAbilityBuildList[3]
    nTalentBuildList    = J.Skill.GetTalentBuild(tTalentTreeList[1])
end

local sRoleItemsBuyList = {}

-- Pos 1/2 Chen: physical + aura push core (NO Aghanim's Scepter — Scepter turns Hand of God
-- into a channeled spell, shutting down right-click carry DPS in teamfights!).
sRoleItemsBuyList['pos_1'] = {
    "item_tango",
    "item_double_branches",
    "item_faerie_fire",

    "item_magic_wand",
    "item_bracer",
    "item_power_treads",
    "item_ancient_janggo",
    "item_vladmir",--
    "item_aghanims_shard",
    "item_desolator",--
    "item_black_king_bar",--
    "item_assault",--
    "item_boots_of_bearing",--
    "item_sheepstick",--
    "item_bloodthorn",--
    "item_moon_shard",
}

sRoleItemsBuyList['pos_2'] = {
    "item_tango",
    "item_double_branches",
    "item_faerie_fire",

    "item_bottle",
    "item_magic_wand",
    "item_power_treads",
    "item_ancient_janggo",
    "item_vladmir",--
    "item_aghanims_shard",
    "item_desolator",--
    "item_black_king_bar",--
    "item_assault",--
    "item_boots_of_bearing",--
    "item_sheepstick",--
    "item_bloodthorn",--
    "item_moon_shard",
}

-- Pos 3/4/5 Chen: aura/utility support build; Aghanim's Scepter channeled Hand of God grants
-- massive team-wide debuff immunity (BKB) in mid/late teamfights!
sRoleItemsBuyList['pos_3'] = {
	"item_tango",
	"item_double_branches",
	"item_magic_stick",

	"item_magic_wand",
	"item_arcane_boots",
	"item_mekansm",
	"item_vladmir",--
	"item_aghanims_shard",
	"item_guardian_greaves",--
	"item_ultimate_scepter",--
	"item_pipe",--
	"item_lotus_orb",--
	"item_sheepstick",--
	"item_ultimate_scepter_2",
	"item_moon_shard",
}

sRoleItemsBuyList['pos_4'] = {
    "item_blood_grenade",

	"item_priest_outfit",
	"item_mekansm",
    "item_vladmir",--
    "item_ristuls_devotion",--
	"item_glimmer_cape",--
	"item_aghanims_shard",
	"item_guardian_greaves",--
	"item_ultimate_scepter",--
	"item_spirit_vessel",--
	"item_pipe",--
	"item_sheepstick",--
    "item_ultimate_scepter_2",
	"item_moon_shard",
}

sRoleItemsBuyList['pos_5'] = {
	"item_blood_grenade",

	"item_priest_outfit",
	"item_mekansm",
	"item_vladmir",--
	"item_glimmer_cape",--
	"item_guardian_greaves",--
	"item_aghanims_shard",
	"item_ultimate_scepter",--
	"item_solar_crest",--
	"item_pipe",--
	"item_spirit_vessel",--
	"item_ultimate_scepter_2",
	"item_moon_shard",
}

X['sBuyList'] = sRoleItemsBuyList[sRole]

X['sSellList'] = {
	"item_pipe",
	"item_magic_wand",

	"item_desolator",
	"item_bottle",

	"item_desolator",
	"item_bracer",

	"item_black_king_bar",
	"item_bottle",

	"item_black_king_bar",
	"item_magic_wand",

	"item_boots_of_bearing",
	"item_power_treads",

	"item_assault",
	"item_magic_wand",

	"item_shivas_guard",
	"item_magic_wand",

	"item_sheepstick",
	"item_magic_wand",

	"item_gungir",
	"item_null_talisman",

	"item_travel_boots",
	"item_power_treads",
}


if J.Role.IsPvNMode() or J.Role.IsAllShadow() then X['sBuyList'], X['sSellList'] = { 'PvN_antimage' }, {} end

nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] = J.SetUserHeroInit( nAbilityBuildList, nTalentBuildList, X['sBuyList'], X['sSellList'] )

X['sSkillList'] = J.Skill.GetSkillList( sAbilityList, nAbilityBuildList, sTalentList, nTalentBuildList )

X['bDeafaultAbility'] = false
X['bDeafaultItem'] = false

function X.MinionThink(hMinionUnit)
	Minion.MinionThink(hMinionUnit)
end

local Penitence         = bot:GetAbilityByName('chen_penitence')
local HolyPersuasion    = bot:GetAbilityByName('chen_holy_persuasion')
local DivineFavor       = bot:GetAbilityByName('chen_divine_favor')
local Zealot            = bot:GetAbilityByName('chen_zealot')
local HandOfGod         = bot:GetAbilityByName('chen_hand_of_god')

local PenitenceDesire, PenitenceTarget
local HolyPersuasionDesire, HolyPersuasionTarget
local DivineFavorDesire, DivineFavorTarget
local ZealotDesire
local HandOfGodDesire

local nChenCreeps = {}

local botTarget

function X.SkillsComplement()
	if J.CanNotUseAbility(bot) then return end

	Penitence = bot:GetAbilityByName('chen_penitence')
	HolyPersuasion = bot:GetAbilityByName('chen_holy_persuasion')
	DivineFavor = bot:GetAbilityByName('chen_divine_favor')
	Zealot = bot:GetAbilityByName('chen_zealot')
	HandOfGod = bot:GetAbilityByName('chen_hand_of_god')

    botTarget = J.GetProperTarget(bot)

    HandOfGodDesire = X.ConsiderHandOfGod()
    if HandOfGodDesire > 0
    then
        bot:Action_UseAbility(HandOfGod)
        return
    end

    PenitenceDesire, PenitenceTarget = X.ConsiderPenitence()
    if PenitenceDesire > 0
    then
        bot:Action_UseAbilityOnEntity(Penitence, PenitenceTarget)
        return
    end

    ZealotDesire = X.ConsiderZealot()
    if ZealotDesire > 0
    then
        bot:Action_UseAbility(Zealot)
        return
    end

    HolyPersuasionDesire, HolyPersuasionTarget = X.ConsiderHolyPersuasion()
    if HolyPersuasionDesire > 0
    then
        bot:Action_UseAbilityOnEntity(HolyPersuasion, HolyPersuasionTarget)
        return
    end

    DivineFavorDesire, DivineFavorTarget = X.ConsiderDivineFavor()
    if DivineFavorDesire > 0
    then
        bot:Action_UseAbilityOnEntity(DivineFavor, DivineFavorTarget)
        return
    end
end

function X.ConsiderPenitence()
    if not J.CanCastAbility(Penitence)
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    local nCastRange = J.GetProperCastRange(false, bot, Penitence:GetCastRange())
    local nAttackRange = bot:GetAttackRange()
    local nDamage = Penitence:GetSpecialValueInt('damage')
    local nCastPoint = Penitence:GetCastPoint()
    local nManaCost = Penitence:GetManaCost()
    local nMP = J.GetMP(bot)
    local bCore = J.IsCore(bot)

    local nEnemyHeroes = J.GetNearbyHeroes(bot, nCastRange, true, BOT_MODE_NONE)
    for _, enemyHero in pairs(nEnemyHeroes)
    do
        if J.IsValidHero(enemyHero)
        and J.CanCastOnNonMagicImmune(enemyHero)
        and J.CanKillTarget(enemyHero, nDamage, DAMAGE_TYPE_PURE)
        and not enemyHero:HasModifier('modifier_abaddon_borrowed_time')
        and not enemyHero:HasModifier('modifier_dazzle_shallow_grave')
        and not enemyHero:HasModifier('modifier_necrolyte_reapers_scythe')
        and not enemyHero:HasModifier('modifier_oracle_false_promise_timer')
        and not enemyHero:HasModifier('modifier_templar_assassin_refraction_absorb')
        then
            return BOT_ACTION_DESIRE_HIGH, enemyHero
        end
    end

    local nAllyHeroes = J.GetNearbyHeroes(bot,nCastRange, false, BOT_MODE_NONE)
    for _, allyHero in pairs(nAllyHeroes)
    do
        local nAllyInRangeEnemy = J.GetNearbyHeroes(allyHero, 1200, true, BOT_MODE_NONE)

        if J.IsValidHero(allyHero)
        and J.IsRetreating(allyHero)
        and allyHero:WasRecentlyDamagedByAnyHero(1.5)
        and not allyHero:IsIllusion()
        then
            if nAllyInRangeEnemy ~= nil and #nAllyInRangeEnemy >= 1
            and J.IsValidHero(nAllyInRangeEnemy[1])
            and J.CanCastOnNonMagicImmune(nAllyInRangeEnemy[1])
            and J.IsInRange(bot, nAllyInRangeEnemy[1], nCastRange)
            and J.IsChasingTarget(nAllyInRangeEnemy[1], allyHero)
            and allyHero:GetCurrentMovementSpeed() < nAllyInRangeEnemy[1]:GetCurrentMovementSpeed()
            and not J.IsDisabled(nAllyInRangeEnemy[1])
            and not J.IsTaunted(nAllyInRangeEnemy[1])
            and not J.IsSuspiciousIllusion(nAllyInRangeEnemy[1])
            and not nAllyInRangeEnemy[1]:HasModifier('modifier_necrolyte_reapers_scythe')
            then
                return BOT_ACTION_DESIRE_HIGH, nAllyInRangeEnemy[1]
            end
        end
    end

    if J.IsGoingOnSomeone(bot)
	then
		if J.IsValidTarget(botTarget)
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, nCastRange)
        and not J.IsSuspiciousIllusion(botTarget)
        and not botTarget:HasModifier('modifier_abaddon_borrowed_time')
        and not botTarget:HasModifier('modifier_necrolyte_reapers_scythe')
		then
            if J.IsChasingTarget(bot, botTarget)
            or J.IsInRange(bot, botTarget, nAttackRange + 150)
            or J.IsAttacking(bot)
            or X.IsThereChenCreepAlive()
            then
                return BOT_ACTION_DESIRE_HIGH, botTarget
            end
		end
	end

	if J.IsRetreating(bot)
	then
        local nInRangeEnemy = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
        for _, enemyHero in pairs(nInRangeEnemy)
        do
            if J.IsValidHero(enemyHero)
            and J.CanCastOnNonMagicImmune(enemyHero)
            and J.IsChasingTarget(enemyHero, bot)
            and not J.IsSuspiciousIllusion(enemyHero)
            and not J.IsDisabled(enemyHero)
            then
                local nInRangeAlly = J.GetNearbyHeroes(enemyHero, 1200, true, BOT_MODE_NONE)
                local nTargetInRangeAlly = J.GetNearbyHeroes(enemyHero, 1200, false, BOT_MODE_NONE)

                if nInRangeAlly ~= nil and nTargetInRangeAlly ~= nil
                and ((#nTargetInRangeAlly > #nInRangeAlly)
                    or bot:WasRecentlyDamagedByAnyHero(1.5))
                and bot:GetCurrentMovementSpeed() < enemyHero:GetCurrentMovementSpeed()
                then
                    return BOT_ACTION_DESIRE_HIGH, enemyHero
                end
            end
        end
	end

	if J.IsLaning(bot)
	then
		-- Lane harass: Penitence pure nuke + attack speed steroid for Chen & persuaded creeps
		if (bCore and nMP > 0.38) or (not bCore and nMP > 0.55)
		then
			for _, enemyHero in pairs(nEnemyHeroes)
			do
				if J.IsValidHero(enemyHero)
				and J.CanCastOnNonMagicImmune(enemyHero)
				and not J.IsSuspiciousIllusion(enemyHero)
				and (J.IsInRange(bot, enemyHero, nAttackRange + 150) or X.IsThereChenCreepAlive())
				then
					return BOT_ACTION_DESIRE_MODERATE, enemyHero
				end
			end
		end

		-- Lane CS: secure ranged/siege creeps; pos 4/5 yield when allied core is nearby
		local bSupYieldLane = not bCore and J.IsThereNonSelfCoreNearby(1200)
		if not bSupYieldLane
		and ((bCore and nMP > 0.28) or (not bCore and nMP > 0.45))
		then
			local nLaneCreeps = bot:GetNearbyLaneCreeps(nCastRange, true)
			for _, creep in pairs(nLaneCreeps)
			do
				if J.IsValid(creep)
				and J.CanBeAttacked(creep)
				and not creep:HasModifier('modifier_fountain_glyph')
				and (J.IsKeyWordUnit('ranged', creep) or J.IsKeyWordUnit('siege', creep))
				and J.WillKillTarget(creep, nDamage, DAMAGE_TYPE_PURE, nCastPoint)
				then
					return BOT_ACTION_DESIRE_HIGH, creep
				end
			end
		end
	end

	-- Farming / Pushing / Defending: trust Desire layer in J.IsFarming(bot) for pos 1-5
	if (J.IsFarming(bot) or J.IsPushing(bot) or J.IsDefending(bot))
	and nMP > 0.30
	and J.IsAllowedToSpam(bot, nManaCost * 0.4)
	then
		local nNeutralCreeps = bot:GetNearbyNeutralCreeps(nCastRange)
		local bestNeutral = J.GetMostHpUnit(nNeutralCreeps)
		if J.IsValid(bestNeutral)
		and J.CanBeAttacked(bestNeutral)
		and not J.IsRoshan(bestNeutral)
		and bestNeutral:GetHealth() > bot:GetAttackDamage() * 2.5
		and (J.IsAttacking(bot) or X.IsThereChenCreepAlive())
		then
			return BOT_ACTION_DESIRE_HIGH, bestNeutral
		end

		if J.IsFarming(bot) or bCore or not J.IsThereNonSelfCoreNearby(1200)
		then
			local nLaneCreeps = bot:GetNearbyLaneCreeps(nCastRange, true)
			for _, creep in pairs(nLaneCreeps)
			do
				if J.IsValid(creep)
				and J.CanBeAttacked(creep)
				and not creep:HasModifier('modifier_fountain_glyph')
				and (J.IsKeyWordUnit('ranged', creep) or J.IsKeyWordUnit('siege', creep))
				and (J.WillKillTarget(creep, nDamage, DAMAGE_TYPE_PURE, nCastPoint)
					or (J.IsKeyWordUnit('siege', creep) and J.IsAttacking(bot)))
				then
					return BOT_ACTION_DESIRE_HIGH, creep
				end
			end
		end
	end

	if J.IsDoingRoshan(bot) or J.IsDoingTormentor(bot)
	then
        local nInRangeAlly = J.GetAlliesNearLoc(bot:GetLocation(), 800)

		if (J.IsRoshan(botTarget) or J.IsTormentor(botTarget))
        and J.CanCastOnNonMagicImmune(botTarget)
        and J.IsInRange(bot, botTarget, nCastRange)
        and J.IsAttacking(bot)
        and nInRangeAlly ~= nil and #nInRangeAlly >= 1
        and J.GetHeroCountAttackingTarget(nInRangeAlly, botTarget) >= 2
		then
			return BOT_ACTION_DESIRE_HIGH, botTarget
		end
	end

    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderHolyPersuasion()
	if not J.CanCastAbility(HolyPersuasion)
    then
		return BOT_ACTION_DESIRE_NONE, nil
	end

    local nCastRange = HolyPersuasion:GetCastRange()
    local nMaxUnit = HolyPersuasion:GetSpecialValueInt('max_units')
    local nMaxLevel = HolyPersuasion:GetSpecialValueInt('level_req')
	local nNeutralCreeps = bot:GetNearbyNeutralCreeps(nCastRange)

    local unitTable = {}
    for _, unit in pairs(GetUnitList(UNIT_LIST_ALLIES))
    do
        if J.IsValid(unit)
        and string.find(unit:GetUnitName(), 'neutral')
        and unit:HasModifier('modifier_chen_holy_persuasion')
        then
            table.insert(unitTable, unit)
        end
    end

    nChenCreeps = unitTable

    -- Recall straggling creeps when pushing or entering a teamfight so the aura + stun army stays grouped!
    if (J.IsInTeamFight(bot, 1200) or J.IsPushing(bot))
    and not bot:WasRecentlyDamagedByAnyHero(1.0)
    then
        local farCreeps = 0
        for _, creep in pairs(nChenCreeps)
        do
            if J.IsValid(creep) and GetUnitToUnitDistance(bot, creep) > 1350 then
                farCreeps = farCreeps + 1
            end
        end
        if farCreeps >= 1 then
            return BOT_ACTION_DESIRE_HIGH, bot
        end
    end

    -- Mid/late-game ideal Chen army composition:
    --   * Exactly 1 Alpha Wolf (+30% damage aura — non-stacking)
    --   * Exactly 1 Ancient Granite Golem (+15% max HP aura once Shard unlocked — non-stacking)
    --   * Multiple Centaur Khans (chain AoE War Stomp control!) + Dark Troll Warlord / Hellbear / Wildkin / Black Dragon
    local hasShard = J.HasAghanimsShard(bot)
    local wolfCount, graniteCount, centaurCount, lowTierCount = 0, 0, 0, 0
    local ELITE_CREEPS = {
        npc_dota_neutral_alpha_wolf = true,
        npc_dota_neutral_centaur_khan = true,
        npc_dota_neutral_granite_golem = true,
        npc_dota_neutral_black_dragon = true,
        npc_dota_neutral_big_thunder_lizard = true,
        npc_dota_neutral_polar_furbolg_ursa_warrior = true,
        npc_dota_neutral_dark_troll_warlord = true,
        npc_dota_neutral_satyr_hellcaller = true,
        npc_dota_neutral_enraged_wildkin = true,
        npc_dota_neutral_warpine_raider = true,
    }
    for _, creep in pairs(nChenCreeps) do
        local cn = creep:GetUnitName()
        if cn == "npc_dota_neutral_alpha_wolf" then wolfCount = wolfCount + 1
        elseif cn == "npc_dota_neutral_granite_golem" then graniteCount = graniteCount + 1
        elseif cn == "npc_dota_neutral_centaur_khan" then centaurCount = centaurCount + 1
        elseif not ELITE_CREEPS[cn] then lowTierCount = lowTierCount + 1 end
    end

    local underCap = (#nChenCreeps < nMaxUnit)
    local canUpgradeReplace = (not underCap) and (lowTierCount >= 1) and (not J.IsRetreating(bot))

    -- Score every eligible neutral in cast range (allows upgrading low-tier filler creeps into Wolf / Granite / Centaurs!)
    local bestCreep = nil
    local bestScore = -1
    for _, creep in pairs(nNeutralCreeps) do
        if J.IsValid(creep) and creep:GetLevel() <= nMaxLevel and (not creep:IsAncientCreep() or hasShard) then
            local cn = creep:GetUnitName()
            local sc = 0
            if cn == "npc_dota_neutral_granite_golem" and hasShard and graniteCount == 0 then
                sc = 120 -- top priority: +15% max HP team aura
            elseif cn == "npc_dota_neutral_alpha_wolf" and wolfCount == 0 then
                sc = 115 -- top priority: +30% damage team aura (1x only)
            elseif cn == "npc_dota_neutral_centaur_khan" then
                sc = (centaurCount < 2) and 105 or 95 -- stack multiple Centaur Khans for chain stuns!
            elseif cn == "npc_dota_neutral_black_dragon" or cn == "npc_dota_neutral_big_thunder_lizard" then
                sc = 90
            elseif cn == "npc_dota_neutral_dark_troll_warlord" or cn == "npc_dota_neutral_polar_furbolg_ursa_warrior" then
                sc = 82
            elseif cn == "npc_dota_neutral_satyr_hellcaller" or cn == "npc_dota_neutral_enraged_wildkin" or cn == "npc_dota_neutral_warpine_raider" then
                sc = 72
            elseif cn == "npc_dota_neutral_alpha_wolf" and wolfCount >= 1 then
                sc = underCap and 20 or -1 -- never waste a slot on duplicate wolf aura
            elseif cn == "npc_dota_neutral_granite_golem" and graniteCount >= 1 then
                sc = underCap and 30 or -1
            elseif underCap and not J.IsRetreating(bot) then
                sc = 10 + math.min(40, (creep:GetHealth() or 0) / 30)
            end

            -- Only replace an existing creep when we have low-tier filler and found a true Wolf/Granite/Centaur upgrade
            if (underCap and sc > 0) or (canUpgradeReplace and sc >= 95) then
                if sc > bestScore then
                    bestScore = sc
                    bestCreep = creep
                end
            end
        end
    end

    if bestCreep ~= nil then
        return BOT_ACTION_DESIRE_HIGH, bestCreep
    end

	return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderDivineFavor()
    if not J.CanCastAbility(DivineFavor)
    then
        return BOT_ACTION_DESIRE_NONE, nil
    end

    local nCastRange = J.GetProperCastRange(false, bot, DivineFavor:GetCastRange())
    local nAllyHeroes = J.GetNearbyHeroes(bot,nCastRange, false, BOT_MODE_NONE)

	for _, allyHero in pairs(nAllyHeroes)
	do
		if J.IsValidHero(allyHero)
		and J.IsInRange(bot, allyHero, nCastRange)
        and not allyHero:HasModifier('modifier_abaddon_borrowed_time')
		and not allyHero:HasModifier('modifier_legion_commander_press_the_attack')
        and not allyHero:HasModifier('modifier_necrolyte_reapers_scythe')
        and not allyHero:HasModifier('modifier_chen_penitence_attack_speed_buff')
        and not allyHero:HasModifier('modifier_chen_divine_favor_armor_buff')
        and not allyHero:IsIllusion()
		and not allyHero:IsInvulnerable()
		then
			if J.IsGoingOnSomeone(allyHero)
			then
				local allyTarget = J.GetProperTarget(allyHero)

				if J.IsValidTarget(allyTarget)
                and J.IsCore(allyHero)
				and J.IsInRange(allyHero, allyTarget, allyHero:GetCurrentVisionRange())
                and not J.IsSuspiciousIllusion(allyTarget)
				then
					return BOT_ACTION_DESIRE_HIGH, allyHero
				end
			end

            local nAllyInRangeEnemy = J.GetNearbyHeroes(allyHero, 1200, true, BOT_MODE_NONE)

            if J.IsRetreating(allyHero)
            and allyHero:WasRecentlyDamagedByAnyHero(1.5)
            then
                if nAllyInRangeEnemy ~= nil and #nAllyInRangeEnemy >= 1
                and J.IsValidHero(nAllyInRangeEnemy[1])
                and J.IsInRange(bot, nAllyInRangeEnemy[1], nCastRange)
                and J.IsChasingTarget(nAllyInRangeEnemy[1], allyHero)
                and not J.IsDisabled(nAllyInRangeEnemy[1])
                and not J.IsTaunted(nAllyInRangeEnemy[1])
                and not J.IsSuspiciousIllusion(nAllyInRangeEnemy[1])
                and not nAllyInRangeEnemy[1]:HasModifier('modifier_necrolyte_reapers_scythe')
                then
                    return BOT_ACTION_DESIRE_HIGH, allyHero
                end
            end
		end
	end

    if J.IsDoingRoshan(bot) or J.IsDoingTormentor(bot)
	then
		if (J.IsRoshan(botTarget) or J.IsTormentor(botTarget))
        and J.IsInRange(bot, botTarget, nCastRange)
        and J.IsAttacking(bot)
		then
            local target = J.GetAttackableWeakestUnit(bot, nCastRange, true, false)

            if target ~= nil
            then
                return BOT_ACTION_DESIRE_HIGH, target
            end
        end
	end

    if J.IsInTeamFight(bot, 1200)
    and not bot:HasModifier('modifier_chen_divine_favor_armor_buff')
    then
        return BOT_ACTION_DESIRE_HIGH, bot
    end

    if J.IsRetreating(bot)
    and not bot:HasModifier('modifier_chen_divine_favor_armor_buff')
	then
        local nInRangeEnemy = J.GetNearbyHeroes(bot,nCastRange, true, BOT_MODE_NONE)
        for _, enemyHero in pairs(nInRangeEnemy)
        do
            if J.IsValidHero(enemyHero)
            and J.IsChasingTarget(enemyHero, bot)
            and not J.IsSuspiciousIllusion(enemyHero)
            and not J.IsDisabled(enemyHero)
            then
                local nInRangeAlly = J.GetNearbyHeroes(enemyHero, 1200, true, BOT_MODE_NONE)
                local nTargetInRangeAlly = J.GetNearbyHeroes(enemyHero, 1200, false, BOT_MODE_NONE)

                if nInRangeAlly ~= nil and nTargetInRangeAlly ~= nil
                and ((#nTargetInRangeAlly > #nInRangeAlly and #nInRangeAlly <= 1)
                    or bot:WasRecentlyDamagedByAnyHero(2))
                then
                    return BOT_ACTION_DESIRE_HIGH, bot
                end
            end
        end
	end

    return BOT_ACTION_DESIRE_NONE, nil
end

function X.ConsiderZealot()
    if not J.CanCastAbility(Zealot)
    then
        return BOT_ACTION_DESIRE_NONE
    end

    if not J.IsRetreating(bot)
    then
        return BOT_ACTION_DESIRE_HIGH
    end

    return BOT_ACTION_DESIRE_NONE
end

function X.ConsiderHandOfGod()
	if not J.CanCastAbility(HandOfGod)
    then
		return BOT_ACTION_DESIRE_NONE
	end

    local bHasScepter = bot:HasScepter()
    local bSupportScepter = bHasScepter and (sRole == "pos_3" or sRole == "pos_4" or sRole == "pos_5")
    local nTeamFightLocation = J.GetTeamFightLocation(bot)

    if nTeamFightLocation ~= nil
    then
        local nAllyList = J.GetAlliesNearLoc(nTeamFightLocation, 1600)
        local nThreatenedCores = 0
        local nFightingAllies = 0

        for _, allyHero in pairs(nAllyList)
        do
            if J.IsValidHero(allyHero)
            and not allyHero:IsIllusion()
            and not allyHero:IsAttackImmune()
			and not allyHero:IsInvulnerable()
            and not allyHero:HasModifier('modifier_necrolyte_reapers_scythe')
            and not allyHero:HasModifier('modifier_oracle_false_promise_timer')
            then
                local hp = J.GetHP(allyHero)
                if allyHero:WasRecentlyDamagedByAnyHero(2.5) then
                    nFightingAllies = nFightingAllies + 1
                end
                if J.IsCore(allyHero) and hp < (bSupportScepter and 0.68 or 0.50) then
                    nThreatenedCores = nThreatenedCores + 1
                end
                if (J.IsCore(allyHero) and hp < 0.50)
                or (bSupportScepter and hp < 0.55 and allyHero:WasRecentlyDamagedByAnyHero(2.0))
                then
                    return BOT_ACTION_DESIRE_HIGH
                end
            end
        end

        -- Pos 3/4/5 Aghanim's Scepter: channel Hand of God proactively for team-wide BKB!
        if bSupportScepter and (nFightingAllies >= 2 or nThreatenedCores >= 1) then
            return BOT_ACTION_DESIRE_HIGH
        end
    end

    for _, allyHero in pairs(GetUnitList(UNIT_LIST_ALLIED_HEROES))
    do
        local nAllyInRangeEnemy = J.GetNearbyHeroes(allyHero, 1200, true, BOT_MODE_NONE)

        if J.IsValidHero(allyHero)
        and J.IsRetreating(allyHero) and allyHero:GetActiveModeDesire() >= 0.65
        and J.IsCore(allyHero)
        and J.GetHP(allyHero) < 0.5
        and allyHero:WasRecentlyDamagedByAnyHero(1)
        and not allyHero:IsIllusion()
        and not allyHero:IsAttackImmune()
		and not allyHero:IsInvulnerable()
        and not allyHero:HasModifier('modifier_necrolyte_reapers_scythe')
        and not allyHero:HasModifier('modifier_oracle_false_promise_timer')
        then
            if nAllyInRangeEnemy ~= nil and #nAllyInRangeEnemy >= 1
            and J.IsValidHero(nAllyInRangeEnemy[1])
            and J.IsChasingTarget(nAllyInRangeEnemy[1], allyHero)
            and not J.IsSuspiciousIllusion(nAllyInRangeEnemy[1])
            then
                return BOT_ACTION_DESIRE_HIGH
            end
        end
    end

	return BOT_ACTION_DESIRE_NONE
end

function X.IsThereChenCreepAlive()
    for _, unit in pairs(GetUnitList(UNIT_LIST_ALLIES))
    do
        if string.find(unit:GetUnitName(), 'neutral')
        and unit:HasModifier('modifier_chen_holy_persuasion')
        then
            return true
        end
    end

    return false
end

return X