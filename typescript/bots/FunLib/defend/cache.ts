import * as jmz from "bots/FunLib/jmz_func";
import { Barracks, Lane, Team, Tower, Unit, UnitType, Vector } from "bots/ts_libs/dota";

// == Tunables ==
export const PING_DELTA = 5.0;
export const SEARCH_RANGE_DEFAULT = 1600;
// const CLOSE_RANGE = 1200;
export const MAX_DESIRE_CAP = 0.98;

// Base threat (Ancient / T4 defense ONLY — must not pull T3/Barracks defenders back to T4!)
export const BASE_THREAT_RADIUS = 1550;
export const BASE_LEASH_OUTBOUND = 1500;
export const BASE_THREAT_HOLD = 6.0; // Allow teammates time to TP/walk in before scattering

// Perf: cache intervals (seconds)
export const CACHE_ENEMY_AROUND_LOC_HZ = 0.35; // cache for weighted enemy scans around a location
export const CACHE_LASTSEEN_WINDOW = 5.0; // seconds for hero last-seen proximity checks
export const DEFEND_CACHE_TTL = 0.5; // 500ms cache TTL - increased for better performance

// == State ==
export const nTeam = GetTeam();

// Per-bot state stored on bot object to avoid cross-bot data races.
// Access via (bot as any)._defend.X — initialized in GetDefendDesireHelper.
export interface DefendBotState {
    defendLoc: Vector;
    weAreStronger: boolean;
    nInRangeAlly: Unit[];
    nInRangeEnemy: number[];
    distanceToLane: Record<Lane, number>;
}

export function getDefendState(bot: Unit): DefendBotState {
    if (!(bot as any)._defend) {
        (bot as any)._defend = {
            defendLoc: GetLaneFrontLocation(nTeam, Lane.Mid, 0),
            weAreStronger: false,
            nInRangeAlly: [],
            nInRangeEnemy: [],
            distanceToLane: { [Lane.Top]: 0, [Lane.Mid]: 0, [Lane.Bot]: 0 },
        };
    }
    return (bot as any)._defend;
}

// sticky base-threat window (private; accessed via IsBaseThreatActive / setBaseThreatUntil)
let baseThreatUntil = -1;

export function IsBaseThreatActive(): boolean {
    return DotaTime() < (baseThreatUntil || -1);
}

export function setBaseThreatUntil(until: number): void {
    baseThreatUntil = until;
}

// == Small building / HG helpers ==
export function IsValidBuildingTarget(unit: Unit | null): unit is Unit {
    return unit !== null && unit.IsAlive() && unit.IsBuilding();
}

// Compute a “high-ground edge” wait point a bit outside the T3 toward lane
export function GetHighGroundEdgeWaitPoint(team: Team, lane: Lane): Vector {
    const t3 = lane === Lane.Top ? GetTower(team, Tower.Top3) : lane === Lane.Mid ? GetTower(team, Tower.Mid3) : GetTower(team, Tower.Bot3);

    // try lane rax if T3 is gone
    const raxM =
        lane === Lane.Top ? GetBarracks(team, Barracks.TopMelee) : lane === Lane.Mid ? GetBarracks(team, Barracks.MidMelee) : GetBarracks(team, Barracks.BotMelee);
    const raxR =
        lane === Lane.Top ? GetBarracks(team, Barracks.TopRanged) : lane === Lane.Mid ? GetBarracks(team, Barracks.MidRanged) : GetBarracks(team, Barracks.BotRanged);

    const anc = GetAncient(team);

    // choose a lane HG anchor: T3 > any rax > last-resort fallback
    const anchorBuilding = (jmz.IsValidBuilding(t3) ? t3 : jmz.IsValidBuilding(raxM) ? raxM : jmz.IsValidBuilding(raxR) ? raxR : undefined) as Unit | undefined;

    if (anchorBuilding && jmz.IsValidBuilding(anc)) {
        const t = anchorBuilding.GetLocation();
        const a = (anc as Unit).GetLocation();
        const dir = Vector(a.x - t.x, a.y - t.y, 0);
        const len = math.max(1, math.sqrt(dir.x * dir.x + dir.y * dir.y));
        return Vector(t.x + (dir.x / len) * 250, t.y + (dir.y / len) * 250, 0);
    }

    // Razed lane (T3 + both Rax gone): anchor safely inside High Ground next to Ancient — NEVER walk out to low-ground lane front!
    if (jmz.IsValidBuilding(anc)) {
        return jmz.AdjustLocationWithOffsetTowardsFountain((anc as Unit).GetLocation(), 350);
    }

    // Last-resort fallback if Ancient is somehow unavailable
    return jmz.AdjustLocationWithOffsetTowardsFountain(GetLaneFrontLocation(team, lane, 0), 600);
}

/** Performance cache - avoid redundant calculations between GetDefendDesire (300ms) and Think (every frame) */
export type CachedDefendGameState = {
    lastUpdate: number;
    currentTime: number;
    gameMode: number;
    team: Team;
    enemyTeam: Team;
    ourAncient: Unit | null;
    enemyAncient: Unit | null;
    aliveAllyCount: number;
    aliveEnemyCount: number;
    isLaningPhase: boolean;
    isEarlyGame: boolean;
    isMidGame: boolean;
    isLateGame: boolean;
    teamFountain: Vector;
    teamFountainTpPoint: Vector;
};

export type CachedDefendLocationState = {
    lastUpdate: number;
    laneFronts: Record<Lane, Vector>;
    enemyLaneFronts: Record<Lane, Vector>;
    highGroundEdgeWaitPoints: Record<Lane, Vector>;
};

export type CachedDefendUnitState = {
    lastUpdate: number;
    enemyBuildings: Unit[];
    alliedHeroes: Unit[];
    enemyHeroes: Unit[];
    alliedCreeps: Unit[];
    enemyCreeps: Unit[];
    teamMembers: Unit[];
    enemies: Unit[];
};

// Frame rate limiter removed — caused stale action replay and shared state bugs
let defendGameStateCache: CachedDefendGameState | null = null;
let defendLocationStateCache: CachedDefendLocationState | null = null;
let defendUnitStateCache: CachedDefendUnitState | null = null;

/** Update defend game state cache if needed */
export function updateDefendGameStateCache(): CachedDefendGameState {
    const now = DotaTime();
    if (defendGameStateCache && now - defendGameStateCache.lastUpdate < DEFEND_CACHE_TTL) {
        return defendGameStateCache;
    }

    const team = GetTeam();
    const enemyTeam = GetOpposingTeam();
    const currentTime = DotaTime();
    const gameMode = GetGameMode();

    // Adjust time for turbo mode
    const adjustedTime = gameMode === 23 ? currentTime * 1.65 : currentTime;

    defendGameStateCache = {
        lastUpdate: now,
        currentTime: adjustedTime,
        gameMode,
        team,
        enemyTeam,
        ourAncient: GetAncient(team),
        enemyAncient: GetAncient(enemyTeam),
        aliveAllyCount: jmz.GetNumOfAliveHeroes(false),
        aliveEnemyCount: jmz.GetNumOfAliveHeroes(true),
        isLaningPhase: jmz.IsInLaningPhase(),
        isEarlyGame: jmz.IsEarlyGame(),
        isMidGame: jmz.IsMidGame(),
        isLateGame: jmz.IsLateGame(),
        teamFountain: jmz.GetTeamFountain(),
        teamFountainTpPoint: jmz.Utils.GetTeamFountainTpPoint(),
    };

    return defendGameStateCache;
}

/** Update defend location state cache if needed */
export function updateDefendLocationStateCache(): CachedDefendLocationState {
    const now = DotaTime();
    if (defendLocationStateCache && now - defendLocationStateCache.lastUpdate < DEFEND_CACHE_TTL) {
        return defendLocationStateCache;
    }

    const team = GetTeam();
    const enemyTeam = GetOpposingTeam();

    defendLocationStateCache = {
        lastUpdate: now,
        laneFronts: {
            [Lane.Top]: GetLaneFrontLocation(team, Lane.Top, 0),
            [Lane.Mid]: GetLaneFrontLocation(team, Lane.Mid, 0),
            [Lane.Bot]: GetLaneFrontLocation(team, Lane.Bot, 0),
        },
        enemyLaneFronts: {
            [Lane.Top]: GetLaneFrontLocation(enemyTeam, Lane.Top, 0),
            [Lane.Mid]: GetLaneFrontLocation(enemyTeam, Lane.Mid, 0),
            [Lane.Bot]: GetLaneFrontLocation(enemyTeam, Lane.Bot, 0),
        },
        highGroundEdgeWaitPoints: {
            [Lane.Top]: GetHighGroundEdgeWaitPoint(team, Lane.Top),
            [Lane.Mid]: GetHighGroundEdgeWaitPoint(team, Lane.Mid),
            [Lane.Bot]: GetHighGroundEdgeWaitPoint(team, Lane.Bot),
        },
    };

    return defendLocationStateCache;
}

/** Update defend unit state cache if needed */
export function updateDefendUnitStateCache(): CachedDefendUnitState {
    const now = DotaTime();
    if (defendUnitStateCache && now - defendUnitStateCache.lastUpdate < DEFEND_CACHE_TTL) {
        return defendUnitStateCache;
    }

    const teamMembers: Unit[] = [];
    for (let i = 1; i <= GetTeamPlayers(GetTeam()).length; i++) {
        const member = GetTeamMember(i);
        if (member !== null) {
            teamMembers.push(member);
        }
    }

    defendUnitStateCache = {
        lastUpdate: now,
        enemyBuildings: GetUnitList(UnitType.EnemyBuildings),
        alliedHeroes: GetUnitList(UnitType.AlliedHeroes),
        enemyHeroes: GetUnitList(UnitType.Enemies).filter(u => jmz.IsValidHero(u)),
        alliedCreeps: GetUnitList(UnitType.AlliedCreeps),
        enemyCreeps: GetUnitList(UnitType.Enemies).filter(u => u.IsCreep() || u.IsAncientCreep()),
        teamMembers,
        enemies: GetUnitList(UnitType.Enemies),
    };

    return defendUnitStateCache;
}

/**
 * Role-aware geometric anti-clump formation for tower/high-ground defense.
 * Fans defenders across lateral flanks perpendicular to the lane axis so a single AoE stun
 * or line disable never chains 4-5 stacked heroes at once.
 */
export function ComputeDefendFormationLoc(bot: Unit, anchor: Vector, ftn: Vector, scale: number): Vector {
    if (!anchor || !ftn) return anchor;
    const dx = ftn.x - anchor.x;
    const dy = ftn.y - anchor.y;
    const len = math.sqrt(dx * dx + dy * dy);
    if (len < 1) return anchor;
    const bx = dx / len;
    const by = dy / len;
    const px = -by;
    const py = bx;

    const pos = jmz.GetPosition(bot);
    const atkRange = bot.GetAttackRange();
    const pid = bot.GetPlayerID() || 0;

    let side = 0;
    let depth = 140;
    if (pos === 3 || atkRange <= 350) {
        depth = 130;
        side = pos === 3 ? 0 : pid % 2 === 0 ? -170 : 170;
    } else if (pos === 1) {
        side = -420;
        depth = 270;
    } else if (pos === 2) {
        side = 420;
        depth = 310;
    } else if (pos === 4) {
        side = -520;
        depth = 440;
    } else {
        side = 520;
        depth = 520;
    }

    const s = side * scale;
    const d = depth * scale;
    const ancForForm = GetAncient(nTeam);
    const ancLocForm = ancForForm && !ancForForm.IsNull() ? ancForForm.GetLocation() : null;
    const ancHForm = ancLocForm && GetHeightLevel ? GetHeightLevel(ancLocForm) : null;
    const keepOnHG = ancHForm !== null && ancLocForm !== null && GetHeightLevel(anchor) >= ancHForm && jmz.GetDistance(anchor, ancLocForm) <= 3250;
    const isValidSlot = (pt: Vector): boolean => {
        if (!IsLocationPassable(pt)) return false;
        if (keepOnHG && ancHForm !== null && ancLocForm !== null) {
            if (GetHeightLevel(pt) < ancHForm || jmz.GetDistance(pt, ancLocForm) > 3250) return false;
        }
        return true;
    };
    const fullCand = Vector(anchor.x + bx * d + px * s, anchor.y + by * d + py * s, anchor.z);
    if (isValidSlot(fullCand)) return fullCand;
    const halfCand = Vector(anchor.x + bx * d + px * (s * 0.5), anchor.y + by * d + py * (s * 0.5), anchor.z);
    if (isValidSlot(halfCand)) return halfCand;
    const tightCand = Vector(anchor.x + bx * d + px * (s * 0.25), anchor.y + by * d + py * (s * 0.25), anchor.z);
    if (isValidSlot(tightCand)) return tightCand;
    const backCand = Vector(anchor.x + bx * d, anchor.y + by * d, anchor.z);
    return isValidSlot(backCand) ? backCand : anchor;
}

export function ShouldSpreadBeforeAttacking(bot: Unit, focusTarget: Unit, formSlot: Vector, attackRange: number): boolean {
    if (attackRange <= 350) return false;
    const distToSlot = GetUnitToLocationDistance(bot, formSlot);
    if (distToSlot <= 240) return false;
    const distToEnemy = GetUnitToUnitDistance(bot, focusTarget);
    if (distToEnemy <= math.max(420, attackRange * 0.72)) return false;
    const nearAllies = jmz.GetAlliesNearLoc(bot.GetLocation(), 300) || [];
    let otherAllies = 0;
    for (const al of nearAllies) {
        if (al !== bot && jmz.IsValidHero(al) && !al.IsIllusion()) {
            otherAllies++;
        }
    }
    return otherAllies >= 2;
}

/**
 * Prevent outside-base defenders returning to a threatened T3 High Ground from walking straight
 * through >=2 sieging enemies standing at the ramp outside (or cutting straight through Mid river
 * into a 5-man enemy siege at our Mid T2!). Reroutes safely via sidelane HG gates or a wide lateral flank.
 */
export function GetSafeHighGroundApproachLoc(bot: Unit, dest: Vector, teamFtn: Vector, ancient: Unit | null): Vector {
    if (!dest || !teamFtn || !ancient) return dest;
    const botLoc = bot.GetLocation();
    const ancLoc = ancient.GetLocation();
    const distToAnc = GetUnitToLocationDistance(bot, ancLoc);
    const ancH = GetHeightLevel ? GetHeightLevel(ancLoc) : null;
    const onBasePlateau = ancH !== null
        ? (GetHeightLevel(botLoc) >= ancH && distToAnc <= 3200)
        : (distToAnc <= 2200);
    if (onBasePlateau) return dest;

    const dx = dest.x - botLoc.x;
    const dy = dest.y - botLoc.y;
    const segLenSq = dx * dx + dy * dy;
    if (segLenSq < 1200 * 1200) return dest;

    const enTeam = GetOpposingTeam();
    const enIds = GetTeamPlayers(enTeam) || [];
    let blockers = 0;
    let bxSum = 0;
    let bySum = 0;
    for (const pid of enIds) {
        if (IsHeroAlive(pid)) {
            const info = GetHeroLastSeenInfo(pid);
            if (info && info[0] && info[0].location && info[0].time_since_seen <= 10.0) {
                const el = info[0].location;
                const t = ((el.x - botLoc.x) * dx + (el.y - botLoc.y) * dy) / segLenSq;
                if (t > 0.06 && t < 0.94) {
                    const px = botLoc.x + t * dx;
                    const py = botLoc.y + t * dy;
                    const perpDist = math.sqrt((el.x - px) * (el.x - px) + (el.y - py) * (el.y - py));
                    if (perpDist <= 1650) {
                        blockers++;
                        bxSum += el.x;
                        bySum += el.y;
                    }
                }
            }
        }
    }
    if (blockers < 2) return dest;

    const blockCenter = Vector(bxSum / blockers, bySum / blockers, 128);
    const cands: Vector[] = [teamFtn];
    for (const sl of [Tower.Top3, Tower.Bot3]) {
        const tw = GetTower(nTeam, sl);
        if (tw && !tw.IsNull()) {
            cands.push(jmz.AdjustLocationWithOffsetTowardsFountain(tw.GetLocation(), 350));
        }
    }
    let bestGate = teamFtn;
    let bestScore = -999999;
    for (const g of cands) {
        const distFromBlockers = jmz.GetDistance(g, blockCenter);
        const distFromBot = jmz.GetDistance(botLoc, g);
        const sc = distFromBlockers * 1.6 - distFromBot * 0.45;
        if (distFromBlockers >= 2000 && sc > bestScore) {
            bestScore = sc;
            bestGate = g;
        }
    }
    const gdx = bestGate.x - botLoc.x;
    const gdy = bestGate.y - botLoc.y;
    const gLenSq = gdx * gdx + gdy * gdy;
    if (gLenSq >= 1400 * 1400) {
        const gt = ((blockCenter.x - botLoc.x) * gdx + (blockCenter.y - botLoc.y) * gdy) / gLenSq;
        if (gt > 0.08 && gt < 0.92) {
            const gpx = botLoc.x + gt * gdx;
            const gpy = botLoc.y + gt * gdy;
            const gPerp = math.sqrt((blockCenter.x - gpx) * (blockCenter.x - gpx) + (blockCenter.y - gpy) * (blockCenter.y - gpy));
            if (gPerp < 1550) {
                const gLen = math.sqrt(gLenSq);
                const nx = -gdy / gLen;
                const ny = gdx / gLen;
                const clamp = (v: number) => math.max(-6700, math.min(6700, v));
                const flankA = Vector(clamp(blockCenter.x + nx * 2400), clamp(blockCenter.y + ny * 2400), 128);
                const flankB = Vector(clamp(blockCenter.x - nx * 2400), clamp(blockCenter.y - ny * 2400), 128);
                const scA = jmz.GetDistance(flankA, blockCenter) * 1.4 - jmz.GetDistance(botLoc, flankA) * 0.5 - jmz.GetDistance(flankA, bestGate) * 0.3;
                const scB = jmz.GetDistance(flankB, blockCenter) * 1.4 - jmz.GetDistance(botLoc, flankB) * 0.5 - jmz.GetDistance(flankB, bestGate) * 0.3;
                return scA >= scB ? flankA : flankB;
            }
        }
    }
    return bestGate;
}
