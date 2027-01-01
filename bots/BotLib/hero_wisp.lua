--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]
local jmz = require(GetScriptDirectory().."/FunLib/jmz_func")
local ____dota = require(GetScriptDirectory().."/ts_libs/dota/index")
local BotActionDesire = ____dota.BotActionDesire
local BotMode = ____dota.BotMode
local UnitType = ____dota.UnitType
local ____aba_buff = require(GetScriptDirectory().."/FunLib/aba_buff")
local hero_is_healing = ____aba_buff.hero_is_healing
local ____utils = require(GetScriptDirectory().."/FunLib/utils")
local GetTeamFountainTpPoint = ____utils.GetTeamFountainTpPoint
local HasAnyEffect = ____utils.HasAnyEffect
local IsValidHero = ____utils.IsValidHero
local okLoc, Localization = pcall(
    require,
    GetScriptDirectory() .. "/FunLib/localization"
)
if not okLoc then
    Localization = {Get = function(_) return "Mid, please drop Bottle for Io after laning!" end}
end
local bot = GetBot()
local minion = dofile(GetScriptDirectory().."/FunLib/aba_minion")
local role = jmz.Item.GetRoleItemsBuyList(bot)
local coreAbilityBuild = {
    1,
    2,
    2,
    3,
    2,
    6,
    2,
    3,
    3,
    3,
    6,
    1,
    1,
    1,
    6
}
local defaultAbilityBuild = {
    1,
    3,
    1,
    3,
    1,
    6,
    1,
    3,
    3,
    2,
    6,
    2,
    2,
    2,
    6
}
local allAbilitiesList = jmz.Skill.GetAbilityList(bot)
local roleSkillBuildList = {
    pos_1 = coreAbilityBuild,
    pos_2 = coreAbilityBuild,
    pos_3 = coreAbilityBuild,
    pos_4 = defaultAbilityBuild,
    pos_5 = defaultAbilityBuild
}
local skillBuildList = roleSkillBuildList[role]
local allTalentsList = jmz.Skill.GetTalentList(bot)
local defaultTalentTree = {t25 = {10, 0}, t20 = {10, 0}, t15 = {0, 10}, t10 = {0, 10}}
local roleTalentBuildList = {
    pos_1 = defaultTalentTree,
    pos_2 = defaultTalentTree,
    pos_3 = defaultTalentTree,
    pos_4 = defaultTalentTree,
    pos_5 = defaultTalentTree
}
local talentBuildList = jmz.Skill.GetTalentBuild(roleTalentBuildList[role])
local coreSideBuild = {
    "item_tango",
    "item_faerie_fire",
    "item_double_branches",
    "item_gauntlets",
    "item_circlet",
    "item_bracer",
    "item_magic_wand",
    "item_power_treads",
    "item_ultimate_scepter",
    "item_black_king_bar",
    "item_sange",
    "item_heart",
    "item_sange_and_yasha",
    "item_aghanims_shard",
    "item_satanic",
    "item_travel_boots",
    "item_assault",
    "item_ultimate_scepter_2",
    "item_travel_boots_2",
    "item_moon_shard"
}
local coreMidBuild = {
    "item_tango",
    "item_faerie_fire",
    "item_double_branches",
    "item_gauntlets",
    "item_circlet",
    "item_bottle",
    "item_bracer",
    "item_magic_wand",
    "item_power_treads",
    "item_ultimate_scepter",
    "item_black_king_bar",
    "item_sange",
    "item_heart",
    "item_sange_and_yasha",
    "item_aghanims_shard",
    "item_satanic",
    "item_travel_boots",
    "item_assault",
    "item_ultimate_scepter_2",
    "item_travel_boots_2",
    "item_moon_shard"
}
local roleItemBuyList = {
    pos_1 = coreSideBuild,
    pos_2 = coreMidBuild,
    pos_3 = coreSideBuild,
    pos_4 = {
        "item_priest_outfit",
        "item_mekansm",
        "item_glimmer_cape",
        "item_guardian_greaves",
        "item_spirit_vessel",
        "item_holy_locket",
        "item_aghanims_shard",
        "item_shivas_guard",
        "item_sheepstick",
        "item_moon_shard",
        "item_ultimate_scepter_2"
    },
    pos_5 = {
        "item_blood_grenade",
        "item_mage_outfit",
        "item_ancient_janggo",
        "item_glimmer_cape",
        "item_boots_of_bearing",
        "item_pipe",
        "item_aghanims_shard",
        "item_shivas_guard",
        "item_cyclone",
        "item_sheepstick",
        "item_wind_waker",
        "item_moon_shard",
        "item_ultimate_scepter_2"
    }
}
local defaultSellList = {
    "item_gauntlets",
    "item_circlet",
    "item_black_king_bar",
    "item_bracer",
    "item_heart",
    "item_magic_wand",
    "item_pipe",
    "item_null_talisman",
    "item_shivas_guard",
    "item_magic_wand",
    "item_glimmer_cape",
    "item_urn_of_shadows"
}
local finalSkillBuildList, finalTalentBuildList, itemBuildList, sellList = jmz.SetUserHeroInit(skillBuildList, talentBuildList, roleItemBuyList[role], defaultSellList)
local fullSkillBuildList = jmz.Skill.GetSkillList(allAbilitiesList, finalSkillBuildList, allTalentsList, finalTalentBuildList)
local abilityTether = bot:GetAbilityByName(allAbilitiesList[1])
local abilitySpirits = bot:GetAbilityByName(allAbilitiesList[2])
local abilityOvercharge = bot:GetAbilityByName(allAbilitiesList[3])
local abilityRelocate = bot:GetAbilityByName(allAbilitiesList[6])
local abilityBreakTether = bot:GetAbilityByName("wisp_tether_break")
local nearbyEnemies = {}
local pendingRelocateTarget = nil
local pendingRelocateMode = nil
local pendingRelocateCastAt = -100
local pendingRelocateDelay = 3.25
local askedHumanMidForBottle = false
local function HasHealingEffect(hero)
    return HasAnyEffect(
        hero,
        "modifier_tango_heal",
        unpack(hero_is_healing)
    )
end
bot.stateTetheredHero = bot.stateTetheredHero
local function GetRelocateCastDelay()
    local heroLvl = bot:GetLevel()
    if heroLvl >= 18 then
        return 3
    end
    if heroLvl >= 12 then
        return 3.25
    end
    return 3.5
end
local function ClearPendingRelocate()
    pendingRelocateTarget = nil
    pendingRelocateMode = nil
    pendingRelocateCastAt = -100
    bot._relocateBringTarget = nil
end
local function CanTetherSoon()
    if abilityTether == nil or abilityTether:IsNull() or not abilityTether:IsTrained() then
        return false
    end
    return abilityTether:GetCooldownTimeRemaining() <= 2 and bot:GetMana() >= abilityTether:GetManaCost()
end
local function MaybeRemindHumanMidForBottle()
    if askedHumanMidForBottle or role == "pos_2" then
        return
    end
    local isTurbo = GetGameMode() == 23
    if DotaTime() < (isTurbo and 5 * 60 + 15 or 10 * 60 + 15) then
        return
    end
    if bot:FindItemSlot("item_bottle") >= 0 then
        askedHumanMidForBottle = true
        return
    end
    for ____, ally in ipairs(GetUnitList(UnitType.AlliedHeroes)) do
        if IsValidHero(ally) and ally ~= bot and not ally:IsIllusion() and jmz.GetPosition(ally) == 2 then
            if not ally:IsBot() then
                bot:ActionImmediate_Chat(
                    Localization.Get("say_wisp_ask_bottle"),
                    false
                )
            end
            askedHumanMidForBottle = true
            return
        end
    end
end
local function ShouldUseOvercharge(ally)
    local isAttacking = GameTime() - ally:GetLastAttackTime() < 0.33
    local attackTarget = ally:GetAttackTarget()
    local nearbyCreeps = ally:GetNearbyCreeps(200, true)
    return jmz.IsGoingOnSomeone(ally) or attackTarget and attackTarget:GetTeam() == GetOpposingTeam() and isAttacking or nearbyCreeps and #nearbyCreeps > 2
end
local function considerTether()
    if not bot:HasModifier("modifier_wisp_tether") then
        bot.stateTetheredHero = nil
    end
    if pendingRelocateTarget ~= nil then
        local rem = pendingRelocateCastAt + pendingRelocateDelay - DotaTime()
        if rem <= -0.45 or not IsValidHero(pendingRelocateTarget) or not pendingRelocateTarget:IsAlive() then
            ClearPendingRelocate()
        elseif not bot:HasModifier("modifier_wisp_tether") then
            local castRangeNow = abilityTether ~= nil and not abilityTether:IsNull() and math.min(
                abilityTether:GetCastRange(),
                1600
            ) or 1600
            local dTarget = GetUnitToUnitDistance(bot, pendingRelocateTarget)
            local urgentRescueSnap = pendingRelocateMode == "rescue" and jmz.GetHP(pendingRelocateTarget) <= 0.22
            if rem <= 1.25 or urgentRescueSnap then
                if jmz.CanCastAbility(abilityTether) and dTarget <= castRangeNow then
                    return BotActionDesire.Absolute, pendingRelocateTarget
                end
            else
                return BotActionDesire.None, nil
            end
        end
    end
    if not jmz.CanCastAbility(abilityTether) or abilityBreakTether ~= nil and not abilityBreakTether:IsNull() and not abilityBreakTether:IsHidden() then
        return BotActionDesire.None, nil
    end
    local castRange = math.min(
        abilityTether:GetCastRange(),
        1600
    )
    local allies = bot:GetNearbyHeroes(castRange, false, BotMode.None)
    local bestAlly = nil
    local bestScore = -1
    for ____, ally in ipairs(allies) do
        do
            local __continue29
            repeat
                local canTargetAlly = ally ~= bot and ally:IsAlive() and not ally:IsIllusion()
                if not canTargetAlly then
                    __continue29 = true
                    break
                end
                if jmz.IsRetreating(bot) or jmz.GetHP(bot) < 0.25 then
                    if jmz.IsRetreating(ally) then
                        return BotActionDesire.High, ally
                    end
                    __continue29 = true
                    break
                end
                local allyNeedsHeal = jmz.GetHP(ally) < 0.78 or jmz.GetMP(ally) < 0.55
                if allyNeedsHeal or jmz.GetMP(bot) > 0.8 or HasHealingEffect(bot) or ShouldUseOvercharge(ally) then
                    local p = jmz.GetPosition(ally)
                    local sc = (6 - p) * 20 + (1 - jmz.GetHP(ally)) * 40 + (ShouldUseOvercharge(ally) and 15 or 0)
                    if sc > bestScore then
                        bestScore = sc
                        bestAlly = ally
                    end
                end
                __continue29 = true
            until true
            if not __continue29 then
                break
            end
        end
    end
    if bestAlly ~= nil then
        return BotActionDesire.High, bestAlly
    end
    return BotActionDesire.None, nil
end
local function considerOvercharge()
    if not jmz.CanCastAbility(abilityOvercharge) then
        return BotActionDesire.None
    end
    if bot:HasModifier("modifier_wisp_tether") then
        if bot.stateTetheredHero ~= nil and IsValidHero(bot.stateTetheredHero) and bot.stateTetheredHero:IsAlive() then
            if ShouldUseOvercharge(bot.stateTetheredHero) then
                return BotActionDesire.High
            end
        else
            bot.stateTetheredHero = nil
        end
    end
    if ShouldUseOvercharge(bot) or jmz.GetHP(bot) < 0.6 then
        return BotActionDesire.High
    end
    local bCore = jmz.IsCore(bot)
    local bFarmingMode = jmz.IsFarming(bot)
    if (bFarmingMode or jmz.IsPushing(bot)) and jmz.GetMP(bot) > ((bCore or bFarmingMode) and 0.25 or 0.4) then
        local neutralCreeps = bot:GetNearbyNeutralCreeps(650)
        if neutralCreeps and #neutralCreeps >= 1 then
            return BotActionDesire.Moderate
        end
        local laneCreeps = bot:GetNearbyLaneCreeps(650, true)
        if laneCreeps and #laneCreeps >= 2 then
            return BotActionDesire.Moderate
        end
    end
    if jmz.IsLaning(bot) and bCore and jmz.GetMP(bot) > 0.35 then
        local laneCreeps = bot:GetNearbyLaneCreeps(650, true)
        if laneCreeps and #laneCreeps >= 2 then
            return BotActionDesire.Moderate
        end
    end
    return BotActionDesire.None
end
local function considerSpirits()
    if not jmz.CanCastAbility(abilitySpirits) then
        return BotActionDesire.None
    end
    local spiritsEnemies = bot:GetNearbyHeroes(650, true, BotMode.None)
    if spiritsEnemies and #spiritsEnemies >= 1 then
        return BotActionDesire.High
    end
    local bCore = jmz.IsCore(bot)
    local bFarmingMode = jmz.IsFarming(bot)
    if jmz.IsLaning(bot) then
        local bSupYieldLane = not bCore and jmz.IsThereNonSelfCoreNearby(1200)
        if not bSupYieldLane and (bCore and jmz.GetMP(bot) > 0.35 or not bCore and jmz.GetMP(bot) > 0.5) then
            local laneCreeps = bot:GetNearbyLaneCreeps(700, true)
            if laneCreeps and #laneCreeps >= 3 then
                return BotActionDesire.High
            end
        end
    end
    if (bFarmingMode or jmz.IsPushing(bot) or jmz.IsDefending(bot)) and jmz.GetMP(bot) > ((bCore or bFarmingMode) and 0.28 or 0.45) then
        local neutralCreeps = bot:GetNearbyNeutralCreeps(700)
        if neutralCreeps and #neutralCreeps >= 2 then
            return BotActionDesire.High
        end
        local laneCreeps = bot:GetNearbyLaneCreeps(700, true)
        if laneCreeps and #laneCreeps >= 3 then
            return BotActionDesire.High
        end
    end
    return BotActionDesire.None
end
local function considerRelocate()
    if not jmz.CanCastAbility(abilityRelocate) then
        return BotActionDesire.None, nil
    end
    local fountainLoc = GetTeamFountainTpPoint()
    local distFromFountain = GetUnitToLocationDistance(bot, fountainLoc)
    if bot:HasModifier("modifier_wisp_tether") then
        if bot.stateTetheredHero ~= nil and IsValidHero(bot.stateTetheredHero) and bot.stateTetheredHero:IsAlive() then
            local allyNearbyEnemies = bot.stateTetheredHero:GetNearbyHeroes(1200, true, BotMode.None)
            local allyEnemyCnt = allyNearbyEnemies ~= nil and #allyNearbyEnemies or 0
            local allyHp = jmz.GetHP(bot.stateTetheredHero)
            local allyEndangered = allyEnemyCnt >= 2 and allyHp <= 0.45 or allyEnemyCnt >= 1 and allyHp <= 0.28 and allyHp < jmz.GetHP(allyNearbyEnemies[1])
            local selfEndangered = #nearbyEnemies >= 1 and jmz.GetHP(bot) <= 0.22 and jmz.GetHP(bot) < jmz.GetHP(nearbyEnemies[1])
            if distFromFountain > 3000 and (allyEndangered or selfEndangered) then
                pendingRelocateTarget = bot.stateTetheredHero
                pendingRelocateMode = "rescue"
                pendingRelocateCastAt = DotaTime()
                pendingRelocateDelay = GetRelocateCastDelay()
                bot._relocateBringTarget = bot.stateTetheredHero
                return BotActionDesire.High, fountainLoc
            end
        else
            bot.stateTetheredHero = nil
        end
    end
    if not bot:HasModifier("modifier_wisp_tether") and distFromFountain > 3200 and CanTetherSoon() then
        local nearbyAllies = bot:GetNearbyHeroes(1550, false, BotMode.None)
        local bestRescueCore = nil
        local bestRescueScore = -1
        for ____, ally in ipairs(nearbyAllies) do
            if IsValidHero(ally) and ally ~= bot and not ally:IsIllusion() and ally:IsAlive() then
                local pos = jmz.GetPosition(ally)
                if pos <= 3 then
                    local enAround = ally:GetNearbyHeroes(1100, true, BotMode.None)
                    local enCnt = enAround ~= nil and #enAround or 0
                    local hp = jmz.GetHP(ally)
                    local inLethalDanger = enCnt >= 2 and hp <= 0.48 or enCnt >= 1 and hp <= 0.32 and ally:WasRecentlyDamagedByAnyHero(2.5) and hp < jmz.GetHP(enAround[1])
                    if inLethalDanger then
                        local sc = (4 - pos) * 30 + enCnt * 15 + (1 - hp) * 40
                        if sc > bestRescueScore then
                            bestRescueScore = sc
                            bestRescueCore = ally
                        end
                    end
                end
            end
        end
        if bestRescueCore ~= nil then
            pendingRelocateTarget = bestRescueCore
            pendingRelocateMode = "rescue"
            pendingRelocateCastAt = DotaTime()
            pendingRelocateDelay = GetRelocateCastDelay()
            bot._relocateBringTarget = bestRescueCore
            return BotActionDesire.High, fountainLoc
        end
    end
    if not bot:HasModifier("modifier_wisp_tether") and distFromFountain > 3000 then
        if #nearbyEnemies >= 1 and jmz.GetHP(bot) <= 0.25 and jmz.IsRetreating(bot) and bot:WasRecentlyDamagedByAnyHero(2) and jmz.GetHP(bot) < jmz.GetHP(nearbyEnemies[1]) then
            return BotActionDesire.High, fountainLoc
        end
    end
    if jmz.GetHP(bot) >= 0.62 and jmz.GetMP(bot) >= 0.35 and (bot:HasModifier("modifier_wisp_tether") or CanTetherSoon()) then
        local bringCore = nil
        if bot:HasModifier("modifier_wisp_tether") and bot.stateTetheredHero ~= nil and IsValidHero(bot.stateTetheredHero) and bot.stateTetheredHero:IsAlive() then
            if jmz.GetPosition(bot.stateTetheredHero) <= 2 and jmz.GetHP(bot.stateTetheredHero) >= 0.68 and not jmz.IsRetreating(bot.stateTetheredHero) then
                bringCore = bot.stateTetheredHero
            end
        else
            for ____, al in ipairs(bot:GetNearbyHeroes(1450, false, BotMode.None)) do
                if IsValidHero(al) and al ~= bot and not al:IsIllusion() and al:IsAlive() and jmz.GetPosition(al) <= 2 and jmz.GetHP(al) >= 0.68 and not jmz.IsRetreating(al) then
                    if bringCore == nil or jmz.GetPosition(al) < jmz.GetPosition(bringCore) then
                        bringCore = al
                    end
                end
            end
        end
        local enAnc = GetAncient(GetOpposingTeam())
        for ____, ally in ipairs(GetUnitList(UnitType.AlliedHeroes)) do
            if IsValidHero(ally) and ally ~= bot and ally ~= bringCore and not ally:IsIllusion() and ally:IsAlive() and GetUnitToUnitDistance(bot, ally) > 2600 and (jmz.IsInTeamFight(ally, 1200) or ally:WasRecentlyDamagedByAnyHero(2.5)) then
                local allyLoc = ally:GetLocation()
                local enNearFight = jmz.GetEnemiesNearLoc(allyLoc, 1300)
                local alNearFight = jmz.GetAlliesNearLoc(allyLoc, 1500)
                local farFromEnemyBase = enAnc == nil or GetUnitToLocationDistance(
                    ally,
                    enAnc:GetLocation()
                ) > 3200
                local arrivalAllies = #alNearFight + (bringCore ~= nil and 2 or 1)
                if farFromEnemyBase and #enNearFight >= 1 and #enNearFight <= 3 and arrivalAllies >= #enNearFight + (bringCore ~= nil and 1 or 0) then
                    local dropLoc = jmz.AdjustLocationWithOffsetTowardsFountain(allyLoc, 320)
                    if bringCore ~= nil then
                        pendingRelocateTarget = bringCore
                        pendingRelocateMode = "gank"
                        pendingRelocateCastAt = DotaTime()
                        pendingRelocateDelay = GetRelocateCastDelay()
                        bot._relocateBringTarget = bringCore
                    end
                    return BotActionDesire.High, dropLoc
                end
            end
        end
    end
    return BotActionDesire.None, nil
end
local function SkillsComplement()
    abilityTether = bot:GetAbilityByName(allAbilitiesList[1])
    abilitySpirits = bot:GetAbilityByName(allAbilitiesList[2])
    abilityOvercharge = bot:GetAbilityByName(allAbilitiesList[3])
    abilityRelocate = bot:GetAbilityByName(allAbilitiesList[6])
    abilityBreakTether = bot:GetAbilityByName("wisp_tether_break")
    MaybeRemindHumanMidForBottle()
    if jmz.CanNotUseAbility(bot) or bot:IsInvisible() then
        return
    end
    nearbyEnemies = bot:GetNearbyHeroes(1600, true, BotMode.None)
    local tetherDesire, tetherTarget = considerTether()
    if tetherDesire > 0 and tetherTarget then
        bot:Action_UseAbilityOnEntity(abilityTether, tetherTarget)
        bot.stateTetheredHero = tetherTarget
        return
    end
    local overchargeDesire = considerOvercharge()
    if overchargeDesire > 0 then
        bot:Action_UseAbility(abilityOvercharge)
        return
    end
    local spiritsDesire = considerSpirits()
    if spiritsDesire > 0 then
        bot:Action_UseAbility(abilitySpirits)
        return
    end
    local abilitySpiritsIn = bot:GetAbilityByName("wisp_spirits_in")
    if abilitySpiritsIn ~= nil and jmz.CanCastAbility(abilitySpiritsIn) and abilitySpiritsIn.GetToggleState ~= nil then
        local isInward = abilitySpiritsIn:GetToggleState() == true
        local closeEn = bot:GetNearbyHeroes(460, true, BotMode.None)
        local farEn = bot:GetNearbyHeroes(780, true, BotMode.None)
        local ____temp_6 = closeEn ~= nil and #closeEn > 0
        if not ____temp_6 then
            local ____temp_5 = (farEn == nil or #farEn == 0) and (jmz.IsFarming(bot) or jmz.IsPushing(bot))
            if ____temp_5 then
                local ____opt_0 = bot:GetNearbyNeutralCreeps(460)
                local ____temp_4 = (____opt_0 and #____opt_0 or 0) > 0
                if not ____temp_4 then
                    local ____opt_2 = bot:GetNearbyLaneCreeps(460, true)
                    ____temp_4 = (____opt_2 and #____opt_2 or 0) > 0
                end
                ____temp_5 = ____temp_4
            end
            ____temp_6 = ____temp_5
        end
        local wantIn = ____temp_6
        local ____temp_14 = not wantIn
        if ____temp_14 then
            local ____temp_13 = farEn ~= nil and #farEn > 0
            if not ____temp_13 then
                local ____temp_12 = jmz.IsFarming(bot) or jmz.IsPushing(bot)
                if ____temp_12 then
                    local ____opt_7 = bot:GetNearbyNeutralCreeps(760)
                    local ____temp_11 = (____opt_7 and #____opt_7 or 0) > 0
                    if not ____temp_11 then
                        local ____opt_9 = bot:GetNearbyLaneCreeps(760, true)
                        ____temp_11 = (____opt_9 and #____opt_9 or 0) > 0
                    end
                    ____temp_12 = ____temp_11
                end
                ____temp_13 = ____temp_12
            end
            ____temp_14 = ____temp_13
        end
        local wantOut = ____temp_14
        if wantIn and not isInward or wantOut and isInward then
            bot:Action_UseAbility(abilitySpiritsIn)
            return
        end
    end
    local relocateDesire, relocateTarget = considerRelocate()
    if relocateDesire > BotActionDesire.None and relocateTarget ~= nil then
        bot:Action_UseAbilityOnLocation(abilityRelocate, relocateTarget)
    end
end
local function MinionThink(hMinionUnit)
    if minion.IsValidUnit(hMinionUnit) then
        minion.IllusionThink(hMinionUnit)
    end
end
local ____exports = {
    SkillsComplement = SkillsComplement,
    MinionThink = MinionThink,
    sSellList = sellList,
    sBuyList = itemBuildList,
    sSkillList = fullSkillBuildList
}
return ____exports
