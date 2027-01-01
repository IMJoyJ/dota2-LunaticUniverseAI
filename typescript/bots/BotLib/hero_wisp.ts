declare function GetScriptDirectory(): string;

import * as jmz from "bots/FunLib/jmz_func";
import { BotSetup, BotRole, ItemBuilds, SkillBuilds, TalentBuilds, TalentTreeBuild } from "bots/ts_libs/bots";
import { BotActionDesire, BotMode, Location, Talent, Unit, UnitType } from "bots/ts_libs/dota";
import { hero_is_healing } from "bots/FunLib/aba_buff";
import { GetTeamFountainTpPoint, HasAnyEffect, IsValidHero } from "bots/FunLib/utils";

let [okLoc, Localization] = pcall(require, GetScriptDirectory() + "/FunLib/localization");
if (!okLoc) Localization = { Get: (_: string) => "Mid, please drop Bottle for Io after laning!" };

const bot = GetBot();
// @ts-ignore
const minion = dofile("bots/FunLib/aba_minion");

const role: BotRole = jmz.Item.GetRoleItemsBuyList(bot);

// Construct for normal ability skills.
const coreAbilityBuild = [1, 2, 2, 3, 2, 6, 2, 3, 3, 3, 6, 1, 1, 1, 6]; // Core (pos 1/2/3): max Spirits -> Overcharge -> Tether
const defaultAbilityBuild = [1, 3, 1, 3, 1, 6, 1, 3, 3, 2, 6, 2, 2, 2, 6]; // Pos 4/5 Support Build
const allAbilitiesList: string[] = jmz.Skill.GetAbilityList(bot);
const roleSkillBuildList: SkillBuilds = {
    pos_1: coreAbilityBuild,
    pos_2: coreAbilityBuild,
    pos_3: coreAbilityBuild,
    pos_4: defaultAbilityBuild,
    pos_5: defaultAbilityBuild,
};
const skillBuildList = roleSkillBuildList[role];

// Construct for talent skills.
const allTalentsList: Talent[] = jmz.Skill.GetTalentList(bot);
const defaultTalentTree: TalentTreeBuild = {
    t25: [10, 0],
    t20: [10, 0],
    t15: [0, 10],
    t10: [0, 10],
};
const roleTalentBuildList: TalentBuilds = {
    pos_1: defaultTalentTree,
    pos_2: defaultTalentTree,
    pos_3: defaultTalentTree,
    pos_4: defaultTalentTree,
    pos_5: defaultTalentTree,
};
const talentBuildList = jmz.Skill.GetTalentBuild(roleTalentBuildList[role]);

// Construct for items build (Patch 7.42: NO Armlet — conflicts with high-HP damage scaling innate,
// and Tether heals allies even when Io is at full HP!).
const coreSideBuild = [
    "item_tango",
    "item_faerie_fire",
    "item_double_branches",
    "item_gauntlets",
    "item_circlet",
    //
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
    "item_moon_shard",
];
const coreMidBuild = [
    "item_tango",
    "item_faerie_fire",
    "item_double_branches",
    "item_gauntlets",
    "item_circlet",
    //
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
    "item_moon_shard",
];
const roleItemBuyList: ItemBuilds = {
    pos_1: coreSideBuild,
    pos_2: coreMidBuild,
    pos_3: coreSideBuild,
    pos_4: [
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
        "item_ultimate_scepter_2",
    ],
    pos_5: [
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
        "item_ultimate_scepter_2",
    ],
};

const defaultSellList: string[] = [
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
    "item_urn_of_shadows",
];

const [finalSkillBuildList, finalTalentBuildList, itemBuildList, sellList] = jmz.SetUserHeroInit(
    skillBuildList,
    talentBuildList,
    roleItemBuyList[role],
    defaultSellList
);

// Aggregate all talents and abilities to a single consecutive skill build list.
const fullSkillBuildList = jmz.Skill.GetSkillList(allAbilitiesList, finalSkillBuildList, allTalentsList, finalTalentBuildList);

let abilityTether = bot.GetAbilityByName(allAbilitiesList[0]);
let abilitySpirits = bot.GetAbilityByName(allAbilitiesList[1]);
let abilityOvercharge = bot.GetAbilityByName(allAbilitiesList[2]);
let abilityRelocate = bot.GetAbilityByName(allAbilitiesList[5]);
let abilityBreakTether = bot.GetAbilityByName("wisp_tether_break");

let nearbyEnemies: Unit[] = [];
let pendingRelocateTarget: Unit | null = null;
let pendingRelocateMode: "rescue" | "gank" | null = null;
let pendingRelocateCastAt = -100;
let pendingRelocateDelay = 3.25;
let askedHumanMidForBottle = false;

function HasHealingEffect(hero: Unit) {
    return HasAnyEffect(hero, "modifier_tango_heal", ...hero_is_healing);
}

bot.stateTetheredHero = bot.stateTetheredHero;

function GetRelocateCastDelay(): number {
    const heroLvl = bot.GetLevel();
    if (heroLvl >= 18) return 3.0;
    if (heroLvl >= 12) return 3.25;
    return 3.5;
}

function ClearPendingRelocate(): void {
    pendingRelocateTarget = null;
    pendingRelocateMode = null;
    pendingRelocateCastAt = -100;
    (bot as any)._relocateBringTarget = null;
}

function CanTetherSoon(): boolean {
    if (abilityTether === null || abilityTether.IsNull() || !abilityTether.IsTrained()) return false;
    return abilityTether.GetCooldownTimeRemaining() <= 2.0 && bot.GetMana() >= abilityTether.GetManaCost();
}

function MaybeRemindHumanMidForBottle(): void {
    if (askedHumanMidForBottle || role === "pos_2") return;
    const isTurbo = GetGameMode() === 23;
    if (DotaTime() < (isTurbo ? 5 * 60 + 15 : 10 * 60 + 15)) return;
    if (bot.FindItemSlot("item_bottle") >= 0) {
        askedHumanMidForBottle = true;
        return;
    }
    for (const ally of GetUnitList(UnitType.AlliedHeroes)) {
        if (IsValidHero(ally) && ally !== bot && !ally.IsIllusion() && jmz.GetPosition(ally) === 2) {
            if (!ally.IsBot()) {
                bot.ActionImmediate_Chat(Localization.Get("say_wisp_ask_bottle"), false);
            }
            askedHumanMidForBottle = true;
            return;
        }
    }
}

function ShouldUseOvercharge(ally: Unit) {
    const isAttacking = GameTime() - ally.GetLastAttackTime() < 0.33;
    const attackTarget = ally.GetAttackTarget();
    const nearbyCreeps = ally.GetNearbyCreeps(200, true);
    return (
        jmz.IsGoingOnSomeone(ally) ||
        (attackTarget && attackTarget.GetTeam() === GetOpposingTeam() && isAttacking) ||
        (nearbyCreeps && nearbyCreeps.length > 2)
    );
}

function considerTether(): LuaMultiReturn<[number, Unit | null]> {
    if (!bot.HasModifier("modifier_wisp_tether")) {
        bot.stateTetheredHero = null;
    }

    // Relocate-first -> Last-Second Tether combo (Rescue to Fountain OR Global +2 Gank):
    // Wait until <=1.25s before teleport fires (or target drops critically low <22% HP) so enemies
    // cannot burst/cancel Io early, then snap-Tether right before teleport takes both heroes away!
    if (pendingRelocateTarget !== null) {
        const rem = pendingRelocateCastAt + pendingRelocateDelay - DotaTime();
        if (rem <= -0.45 || !IsValidHero(pendingRelocateTarget) || !pendingRelocateTarget.IsAlive()) {
            ClearPendingRelocate();
        } else if (!bot.HasModifier("modifier_wisp_tether")) {
            const castRangeNow = abilityTether !== null && !abilityTether.IsNull() ? math.min(abilityTether.GetCastRange(), 1600) : 1600;
            const dTarget = GetUnitToUnitDistance(bot, pendingRelocateTarget);
            const urgentRescueSnap = pendingRelocateMode === "rescue" && jmz.GetHP(pendingRelocateTarget) <= 0.22;
            if (rem <= 1.25 || urgentRescueSnap) {
                if (jmz.CanCastAbility(abilityTether) && dTarget <= castRangeNow) {
                    return $multi(BotActionDesire.Absolute, pendingRelocateTarget);
                }
            } else {
                // Still early in Relocate delay — stay safe behind core and hold Q until the snap window!
                return $multi(BotActionDesire.None, null);
            }
        }
    }

    if (!jmz.CanCastAbility(abilityTether) || (abilityBreakTether !== null && !abilityBreakTether.IsNull() && !abilityBreakTether.IsHidden())) {
        return $multi(BotActionDesire.None, null);
    }
    const castRange = math.min(abilityTether.GetCastRange(), 1600);
    const allies = bot.GetNearbyHeroes(castRange, false, BotMode.None);

    // Prefer Pos 1/2/3 cores when picking a Tether target
    let bestAlly: Unit | null = null;
    let bestScore = -1;
    for (const ally of allies) {
        const canTargetAlly = ally !== bot && ally.IsAlive() && !ally.IsIllusion();
        if (!canTargetAlly) {
            continue;
        }
        if (jmz.IsRetreating(bot) || jmz.GetHP(bot) < 0.25) {
            if (jmz.IsRetreating(ally)) {
                return $multi(BotActionDesire.High, ally);
            }
            continue;
        }
        const allyNeedsHeal = jmz.GetHP(ally) < 0.78 || jmz.GetMP(ally) < 0.55;
        if (allyNeedsHeal || jmz.GetMP(bot) > 0.8 || HasHealingEffect(bot) || ShouldUseOvercharge(ally)) {
            const p = jmz.GetPosition(ally);
            const sc = (6 - p) * 20 + (1 - jmz.GetHP(ally)) * 40 + (ShouldUseOvercharge(ally) ? 15 : 0);
            if (sc > bestScore) {
                bestScore = sc;
                bestAlly = ally;
            }
        }
    }
    if (bestAlly !== null) {
        return $multi(BotActionDesire.High, bestAlly);
    }

    return $multi(BotActionDesire.None, null);
}

function considerOvercharge(): number {
    if (!jmz.CanCastAbility(abilityOvercharge)) {
        return BotActionDesire.None;
    }
    if (bot.HasModifier("modifier_wisp_tether")) {
        if (bot.stateTetheredHero !== null && IsValidHero(bot.stateTetheredHero) && bot.stateTetheredHero.IsAlive()) {
            if (ShouldUseOvercharge(bot.stateTetheredHero)) {
                return BotActionDesire.High;
            }
        } else {
            bot.stateTetheredHero = null;
        }
    }
    if (ShouldUseOvercharge(bot) || jmz.GetHP(bot) < 0.6) {
        return BotActionDesire.High;
    }

    const bCore = jmz.IsCore(bot);
    const bFarmingMode = jmz.IsFarming(bot);

    if ((bFarmingMode || jmz.IsPushing(bot)) && jmz.GetMP(bot) > (bCore || bFarmingMode ? 0.25 : 0.4)) {
        const neutralCreeps = bot.GetNearbyNeutralCreeps(650);
        if (neutralCreeps && neutralCreeps.length >= 1) {
            return BotActionDesire.Moderate;
        }
        const laneCreeps = bot.GetNearbyLaneCreeps(650, true);
        if (laneCreeps && laneCreeps.length >= 2) {
            return BotActionDesire.Moderate;
        }
    }

    if (jmz.IsLaning(bot) && bCore && jmz.GetMP(bot) > 0.35) {
        const laneCreeps = bot.GetNearbyLaneCreeps(650, true);
        if (laneCreeps && laneCreeps.length >= 2) {
            return BotActionDesire.Moderate;
        }
    }

    return BotActionDesire.None;
}

function considerSpirits(): number {
    if (!jmz.CanCastAbility(abilitySpirits)) {
        return BotActionDesire.None;
    }
    const spiritsEnemies = bot.GetNearbyHeroes(650, true, BotMode.None);
    if (spiritsEnemies && spiritsEnemies.length >= 1) {
        return BotActionDesire.High;
    }

    const bCore = jmz.IsCore(bot);
    const bFarmingMode = jmz.IsFarming(bot);

    if (jmz.IsLaning(bot)) {
        const bSupYieldLane = !bCore && jmz.IsThereNonSelfCoreNearby(1200);
        if (!bSupYieldLane && ((bCore && jmz.GetMP(bot) > 0.35) || (!bCore && jmz.GetMP(bot) > 0.5))) {
            const laneCreeps = bot.GetNearbyLaneCreeps(700, true);
            if (laneCreeps && laneCreeps.length >= 3) {
                return BotActionDesire.High;
            }
        }
    }

    if ((bFarmingMode || jmz.IsPushing(bot) || jmz.IsDefending(bot)) && jmz.GetMP(bot) > (bCore || bFarmingMode ? 0.28 : 0.45)) {
        const neutralCreeps = bot.GetNearbyNeutralCreeps(700);
        if (neutralCreeps && neutralCreeps.length >= 2) {
            return BotActionDesire.High;
        }

        const laneCreeps = bot.GetNearbyLaneCreeps(700, true);
        if (laneCreeps && laneCreeps.length >= 3) {
            return BotActionDesire.High;
        }
    }

    return BotActionDesire.None;
}

function considerRelocate(): LuaMultiReturn<[number, Location | null]> {
    if (!jmz.CanCastAbility(abilityRelocate)) {
        return $multi(BotActionDesire.None, null);
    }
    const fountainLoc = GetTeamFountainTpPoint();
    const distFromFountain = GetUnitToLocationDistance(bot, fountainLoc);

    // 1) Already tethered emergency rescue to Fountain
    if (bot.HasModifier("modifier_wisp_tether")) {
        if (bot.stateTetheredHero !== null && IsValidHero(bot.stateTetheredHero) && bot.stateTetheredHero.IsAlive()) {
            const allyNearbyEnemies = bot.stateTetheredHero.GetNearbyHeroes(1200, true, BotMode.None);
            const allyEnemyCnt = allyNearbyEnemies !== null ? allyNearbyEnemies.length : 0;
            const allyHp = jmz.GetHP(bot.stateTetheredHero);
            const allyEndangered =
                (allyEnemyCnt >= 2 && allyHp <= 0.45) ||
                (allyEnemyCnt >= 1 && allyHp <= 0.28 && allyHp < jmz.GetHP(allyNearbyEnemies[0]));
            const selfEndangered = nearbyEnemies.length >= 1 && jmz.GetHP(bot) <= 0.22 && jmz.GetHP(bot) < jmz.GetHP(nearbyEnemies[0]);
            if (distFromFountain > 3000 && (allyEndangered || selfEndangered)) {
                pendingRelocateTarget = bot.stateTetheredHero;
                pendingRelocateMode = "rescue";
                pendingRelocateCastAt = DotaTime();
                pendingRelocateDelay = GetRelocateCastDelay();
                (bot as any)._relocateBringTarget = bot.stateTetheredHero;
                return $multi(BotActionDesire.High, fountainLoc);
            }
        } else {
            bot.stateTetheredHero = null;
        }
    }

    // 2) Shadow-Escort Relocate-First -> Last-Second Tether Rescue!
    // Pos 4/5 Io waits safely behind Pos 1/2/3; the instant enemies jump our core, cast R to Fountain FIRST,
    // then snap-Tether in the final ~1.2s before teleport fires so the core escapes cleanly without Io getting burst!
    if (!bot.HasModifier("modifier_wisp_tether") && distFromFountain > 3200 && CanTetherSoon()) {
        const nearbyAllies = bot.GetNearbyHeroes(1550, false, BotMode.None);
        let bestRescueCore: Unit | null = null;
        let bestRescueScore = -1;
        for (const ally of nearbyAllies) {
            if (IsValidHero(ally) && ally !== bot && !ally.IsIllusion() && ally.IsAlive()) {
                const pos = jmz.GetPosition(ally);
                if (pos <= 3) {
                    const enAround = ally.GetNearbyHeroes(1100, true, BotMode.None);
                    const enCnt = enAround !== null ? enAround.length : 0;
                    const hp = jmz.GetHP(ally);
                    const inLethalDanger =
                        (enCnt >= 2 && hp <= 0.48) ||
                        (enCnt >= 1 && hp <= 0.32 && ally.WasRecentlyDamagedByAnyHero(2.5) && hp < jmz.GetHP(enAround[0]));
                    if (inLethalDanger) {
                        const sc = (4 - pos) * 30 + enCnt * 15 + (1 - hp) * 40;
                        if (sc > bestRescueScore) {
                            bestRescueScore = sc;
                            bestRescueCore = ally;
                        }
                    }
                }
            }
        }
        if (bestRescueCore !== null) {
            pendingRelocateTarget = bestRescueCore;
            pendingRelocateMode = "rescue";
            pendingRelocateCastAt = DotaTime();
            pendingRelocateDelay = GetRelocateCastDelay();
            (bot as any)._relocateBringTarget = bestRescueCore;
            return $multi(BotActionDesire.High, fountainLoc);
        }
    }

    // 3) Solo self-save when caught alone
    if (!bot.HasModifier("modifier_wisp_tether") && distFromFountain > 3000) {
        if (
            nearbyEnemies.length >= 1 &&
            jmz.GetHP(bot) <= 0.25 &&
            jmz.IsRetreating(bot) &&
            bot.WasRecentlyDamagedByAnyHero(2.0) &&
            jmz.GetHP(bot) < jmz.GetHP(nearbyEnemies[0])
        ) {
            return $multi(BotActionDesire.High, fountainLoc);
        }
    }

    // 4) Global +2 Relocate Gank Reinforcement (Pos 3/4 start skirmish -> Io + Pos 1/2 drop in as 2->4, then return to farm!)
    if (jmz.GetHP(bot) >= 0.62 && jmz.GetMP(bot) >= 0.35 && (bot.HasModifier("modifier_wisp_tether") || CanTetherSoon())) {
        let bringCore: Unit | null = null;
        if (bot.HasModifier("modifier_wisp_tether") && bot.stateTetheredHero !== null && IsValidHero(bot.stateTetheredHero) && bot.stateTetheredHero.IsAlive()) {
            if (jmz.GetPosition(bot.stateTetheredHero) <= 2 && jmz.GetHP(bot.stateTetheredHero) >= 0.68 && !jmz.IsRetreating(bot.stateTetheredHero)) {
                bringCore = bot.stateTetheredHero;
            }
        } else {
            for (const al of bot.GetNearbyHeroes(1450, false, BotMode.None)) {
                if (IsValidHero(al) && al !== bot && !al.IsIllusion() && al.IsAlive() && jmz.GetPosition(al) <= 2 && jmz.GetHP(al) >= 0.68 && !jmz.IsRetreating(al)) {
                    if (bringCore === null || jmz.GetPosition(al) < jmz.GetPosition(bringCore)) {
                        bringCore = al;
                    }
                }
            }
        }
        const enAnc = GetAncient(GetOpposingTeam());
        for (const ally of GetUnitList(UnitType.AlliedHeroes)) {
            if (
                IsValidHero(ally) &&
                ally !== bot &&
                ally !== bringCore &&
                !ally.IsIllusion() &&
                ally.IsAlive() &&
                GetUnitToUnitDistance(bot, ally) > 2600 &&
                (jmz.IsInTeamFight(ally, 1200) || ally.WasRecentlyDamagedByAnyHero(2.5))
            ) {
                const allyLoc = ally.GetLocation();
                const enNearFight = jmz.GetEnemiesNearLoc(allyLoc, 1300);
                const alNearFight = jmz.GetAlliesNearLoc(allyLoc, 1500);
                const farFromEnemyBase = enAnc === null || GetUnitToLocationDistance(ally, enAnc.GetLocation()) > 3200;
                const arrivalAllies = alNearFight.length + (bringCore !== null ? 2 : 1);
                if (farFromEnemyBase && enNearFight.length >= 1 && enNearFight.length <= 3 && arrivalAllies >= enNearFight.length + (bringCore !== null ? 1 : 0)) {
                    const dropLoc = jmz.AdjustLocationWithOffsetTowardsFountain(allyLoc, 320);
                    if (bringCore !== null) {
                        pendingRelocateTarget = bringCore;
                        pendingRelocateMode = "gank";
                        pendingRelocateCastAt = DotaTime();
                        pendingRelocateDelay = GetRelocateCastDelay();
                        (bot as any)._relocateBringTarget = bringCore;
                    }
                    return $multi(BotActionDesire.High, dropLoc);
                }
            }
        }
    }

    return $multi(BotActionDesire.None, null);
}

function SkillsComplement() {
    abilityTether = bot.GetAbilityByName(allAbilitiesList[0]);
    abilitySpirits = bot.GetAbilityByName(allAbilitiesList[1]);
    abilityOvercharge = bot.GetAbilityByName(allAbilitiesList[2]);
    abilityRelocate = bot.GetAbilityByName(allAbilitiesList[5]);
    abilityBreakTether = bot.GetAbilityByName("wisp_tether_break");

    MaybeRemindHumanMidForBottle();

    if (jmz.CanNotUseAbility(bot) || bot.IsInvisible()) {
        return;
    }

    nearbyEnemies = bot.GetNearbyHeroes(1600, true, BotMode.None);

    const [tetherDesire, tetherTarget] = considerTether();
    if (tetherDesire > 0 && tetherTarget) {
        bot.Action_UseAbilityOnEntity(abilityTether, tetherTarget);
        bot.stateTetheredHero = tetherTarget;
        return;
    }

    const overchargeDesire = considerOvercharge();
    if (overchargeDesire > 0) {
        bot.Action_UseAbility(abilityOvercharge);
        return;
    }
    const spiritsDesire = considerSpirits();
    if (spiritsDesire > 0) {
        bot.Action_UseAbility(abilitySpirits);
        return;
    }
    // Pull Spirits in when fighting/farming close targets (<460u), expand out for ranged targets (>520u)
    const abilitySpiritsIn = bot.GetAbilityByName("wisp_spirits_in");
    if (
        abilitySpiritsIn !== null &&
        jmz.CanCastAbility(abilitySpiritsIn) &&
        (abilitySpiritsIn as unknown as { GetToggleState?(this: unknown): boolean }).GetToggleState !== undefined
    ) {
        const isInward = (abilitySpiritsIn as unknown as { GetToggleState(this: unknown): boolean }).GetToggleState() === true;
        const closeEn = bot.GetNearbyHeroes(460, true, BotMode.None);
        const farEn = bot.GetNearbyHeroes(780, true, BotMode.None);
        const wantIn =
            (closeEn !== null && closeEn.length > 0) ||
            ((farEn === null || farEn.length === 0) &&
                (jmz.IsFarming(bot) || jmz.IsPushing(bot)) &&
                ((bot.GetNearbyNeutralCreeps(460)?.length || 0) > 0 || (bot.GetNearbyLaneCreeps(460, true)?.length || 0) > 0));
        const wantOut =
            !wantIn &&
            ((farEn !== null && farEn.length > 0) ||
                ((jmz.IsFarming(bot) || jmz.IsPushing(bot)) &&
                    ((bot.GetNearbyNeutralCreeps(760)?.length || 0) > 0 || (bot.GetNearbyLaneCreeps(760, true)?.length || 0) > 0)));
        if ((wantIn && !isInward) || (wantOut && isInward)) {
            bot.Action_UseAbility(abilitySpiritsIn);
            return;
        }
    }
    const [relocateDesire, relocateTarget] = considerRelocate();
    if (relocateDesire > BotActionDesire.None && relocateTarget !== null) {
        bot.Action_UseAbilityOnLocation(abilityRelocate, relocateTarget);
    }
}

function MinionThink(hMinionUnit: any) {
    if (minion.IsValidUnit(hMinionUnit)) {
        minion.IllusionThink(hMinionUnit);
    }
}

export = {
    SkillsComplement: SkillsComplement,
    MinionThink: MinionThink,
    sSellList: sellList,
    sBuyList: itemBuildList,
    sSkillList: fullSkillBuildList,
} satisfies BotSetup;
