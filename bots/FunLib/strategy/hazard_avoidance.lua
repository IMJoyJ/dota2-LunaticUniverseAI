-- ============================================================================
-- strategy/hazard_avoidance.lua
-- Geometric lateral sidestep avoidance for directional line AoE ultimates
-- (e.g. Jakiro Macropyre — triggers immediately during cast windup AND while
-- active, stepping cleanly perpendicular to the flame axis to the nearer safe
-- side instead of retreating to fountain or turning back mid-fight!).
-- ============================================================================

local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')

local M = {}

function M.Init(S, State, common)
	local hazards = {} -- [key] = { ox, oy, dx, dy, length, halfWidth, expiresAt, castStartedAt, castConfirmAt, caster, piercesMagicImmune, isWall }
	local circleHazards = {} -- [key] = { cx, cy, radius, expiresAt, caster, piercesMagicImmune }
	local lastScanAt = -999
	local lastLineCasterLoc = nil
	local lastLineCasterScep = false
	local lastWallCasterLoc = nil
	local wallContacts = {} -- { { x = ..., y = ..., t = ... }, ... }
	local seenWallReplicas = {} -- [unit] = firstSeenTime

	local CHANNELED_CIRCLE_SPELLS = {
		['witch_doctor_death_ward'] = { radius = 840, piercesMI = true, duration = 6.5 },
		['crystal_maiden_freezing_field'] = { radius = 835, piercesMI = false, duration = 4.0 },
		['enigma_black_hole'] = { radius = 450, piercesMI = true, duration = 3.5 },
		['sandking_epicenter'] = { radius = 650, piercesMI = false, duration = 2.5 },
	}

	local function RegisterCircleHazard(key, center, radius, duration, caster, piercesMI)
		if center == nil then return end
		circleHazards[key] = {
			cx = center.x, cy = center.y,
			radius = radius,
			expiresAt = DotaTime() + duration,
			caster = caster,
			piercesMagicImmune = (piercesMI == true),
		}
	end

	local function CanBotInterruptCaster(bot, caster)
		if bot == nil or bot:IsNull() or not bot:IsAlive() then return false end
		if caster == nil or caster:IsNull() or not caster:IsAlive() or not caster:CanBeSeen() then return false end
		if not caster:IsChanneling() then return false end
		if caster:IsInvulnerable() or caster:IsMagicImmune() then return false end
		if J.GetHP(bot) < 0.28 then return false end
		if S.IsLocationInLineHazard ~= nil and S.IsLocationInLineHazard(bot:GetLocation(), bot:IsMagicImmune()) then return false end
		local dist = GetUnitToUnitDistance(bot, caster)
		if dist > 950 then return false end
		local stunDur = (bot.GetStunDuration ~= nil) and (bot:GetStunDuration(true) or 0) or 0
		if stunDur >= 0.45 then
			local atkR = (bot.GetAttackRange ~= nil) and (bot:GetAttackRange() or 150) or 150
			local maxReach = (atkR <= 300) and 420 or 720
			if dist <= maxReach and (stunDur >= 0.85 or dist <= 620) then return true end
			if atkR <= 300 and J.IsItemAvailable ~= nil then
				for _, bName in ipairs({ 'item_blink', 'item_overwhelming_blink', 'item_swift_blink', 'item_arcane_blink' }) do
					local bItem = J.IsItemAvailable(bName)
					if bItem ~= nil and bItem:IsFullyCastable() then return true end
				end
			end
		end
		return false
	end

	local function IsMacropyreCast(enemy)
		if enemy == nil or enemy:IsNull() or not enemy:IsAlive() or not enemy:CanBeSeen() then return false, nil end
		if not (enemy:IsCastingAbility() or enemy:IsUsingAbility()) then return false, nil end
		local ab = enemy.GetCurrentActiveAbility and enemy:GetCurrentActiveAbility() or nil
		if ab ~= nil and not ab:IsNull() and ab:GetName() == 'jakiro_macropyre' then
			return true, ab
		end
		return false, nil
	end

	local function IsWallOfReplicaCast(enemy)
		if enemy == nil or enemy:IsNull() or not enemy:IsAlive() or not enemy:CanBeSeen() then return false, nil end
		if not (enemy:IsCastingAbility() or enemy:IsUsingAbility()) then return false, nil end
		local ab = enemy.GetCurrentActiveAbility and enemy:GetCurrentActiveAbility() or nil
		if ab ~= nil and not ab:IsNull() and ab:GetName() == 'dark_seer_wall_of_replica' then
			return true, ab
		end
		return false, nil
	end

	local function RegisterWallContact(x, y, now)
		if x == nil or y == nil then return end
		for i = #wallContacts, 1, -1 do
			if now - wallContacts[i].t > 30.0 then
				table.remove(wallContacts, i)
			end
		end
		for _, pt in ipairs(wallContacts) do
			local dx, dy = pt.x - x, pt.y - y
			if (dx * dx + dy * dy) < 3600 then
				pt.t = now
				return
			end
		end
		wallContacts[#wallContacts + 1] = { x = x, y = y, t = now }
	end

	function S.RegisterLineHazard(key, origin, dx, dy, length, halfWidth, duration, caster, piercesMI, isWindup, isWall)
		local len = math.sqrt(dx * dx + dy * dy)
		if len < 0.001 then return end
		dx, dy = dx / len, dy / len
		local now = DotaTime()
		local confirmDelay = isWall and 0.28 or 0.45
		hazards[key] = {
			ox = origin.x, oy = origin.y,
			dx = dx, dy = dy,
			length = length,
			halfWidth = halfWidth,
			expiresAt = now + duration,
			castStartedAt = isWindup and now or nil,
			castConfirmAt = isWindup and (now + confirmDelay) or nil,
			caster = caster,
			piercesMagicImmune = (piercesMI == true),
			isWall = (isWall == true),
		}
	end

	function S.UpdateHazards()
		local now = DotaTime()
		if now - lastScanAt < 0.03 then return hazards end
		lastScanAt = now

		-- 1. Expire old zones; revoke an in-progress windup ONLY if the caster dies or is hard-interrupted
		--    BEFORE the ~0.40s cast point completes! (NEVER query enemy GetCooldownTimeRemaining() — Dota 2
		--    Bot API fog-of-war anti-cheat returns 0 on enemy abilities, which falsely deleted every Macropyre!)
		for key, h in pairs(hazards) do
			if now > (h.expiresAt or -1) then
				hazards[key] = nil
			elseif h.castConfirmAt ~= nil then
				local c = h.caster
				if now < h.castConfirmAt then
					if c ~= nil and not c:IsNull() and c:CanBeSeen()
					and (not c:IsAlive() or c:IsStunned() or c:IsHexed() or c:IsSilenced()) then
						hazards[key] = nil
					end
				else
					h.castConfirmAt = nil
				end
			end
		end

		for key, ch in pairs(circleHazards) do
			if now > (ch.expiresAt or -1) then
				circleHazards[key] = nil
			elseif ch.caster ~= nil and (ch.caster:IsNull() or not ch.caster:IsAlive()) then
				circleHazards[key] = nil
			elseif ch.caster ~= nil and ch.caster:CanBeSeen()
			and not ch.caster:IsChanneling() and not ch.caster:IsCastingAbility() then
				-- Visible caster stopped channeling (stunned/cancelled) -> clear immediately!
				-- Invisible Glimmered caster keeps hazard alive until expiresAt!
				circleHazards[key] = nil
			end
		end

		-- 2. Detect Jakiro Macropyre windup, Dark Seer Wall of Replica windup/replicas, AND channeled circular AoE killzones
		local enemyHeroes = GetUnitList(UNIT_LIST_ENEMY_HEROES) or {}
		local allyHeroes = GetUnitList(UNIT_LIST_ALLIED_HEROES) or {}
		local jakiroUnit = nil
		local wdCaster = nil
		for _, e in ipairs(enemyHeroes) do
			if e ~= nil and not e:IsNull() and e:IsHero() and e:IsAlive() and e:CanBeSeen() then
				local uName = e:GetUnitName() or ''
				local pid = (e.GetPlayerID and e:GetPlayerID()) or -1
				-- Wall of Replica illusions spawn directly on top of the wall: capture first-seen coordinates!
				local isWallReplica = e:HasModifier('modifier_darkseer_wallofreplica_illusion')
					or (pid >= 0 and GetSelectedHeroName ~= nil and GetSelectedHeroName(pid) == 'npc_dota_hero_dark_seer' and uName ~= 'npc_dota_hero_dark_seer')
				if isWallReplica then
					if seenWallReplicas[e] == nil then
						seenWallReplicas[e] = now
						local rLoc = e:GetLocation()
						if rLoc ~= nil then RegisterWallContact(rLoc.x, rLoc.y, now) end
					end
				elseif not J.IsSuspiciousIllusion(e) then
					if uName == 'npc_dota_hero_jakiro' then
						jakiroUnit = e
						lastLineCasterLoc = e:GetLocation()
						lastLineCasterScep = (e.HasScepter and e:HasScepter()) == true
					elseif uName == 'npc_dota_hero_dark_seer' then
						lastWallCasterLoc = e:GetLocation()
					end
					local castingMacro, _ = IsMacropyreCast(e)
					if castingMacro then
						local loc = e:GetLocation()
						local rad = math.rad((e.GetFacing and e:GetFacing()) or 0)
						local hasScep = (e.HasScepter and e:HasScepter()) == true
						local length = hasScep and 1850 or 1450
						local duration = hasScep and 15.5 or 10.5
						S.RegisterLineHazard('macro_' .. tostring(pid), loc, math.cos(rad), math.sin(rad), length, 340, duration, e, hasScep, true, false)
					end
					local castingWall, _ = IsWallOfReplicaCast(e)
					if castingWall then
						local loc = e:GetLocation()
						local rad = math.rad((e.GetFacing and e:GetFacing()) or 0)
						local fx, fy = math.cos(rad), math.sin(rad)
						-- Wall center lies along Dark Seer's facing ray (prefer allied cluster center in front <=1350u; else 650u ahead)
						local sumX, sumY, cnt = 0, 0, 0
						for _, al in ipairs(allyHeroes) do
							if al ~= nil and not al:IsNull() and al:IsAlive() then
								local alLoc = al:GetLocation()
								if alLoc ~= nil then
									local vx, vy = alLoc.x - loc.x, alLoc.y - loc.y
									local vd = math.sqrt(vx * vx + vy * vy)
									if vd >= 50 and vd <= 1350 and (vx * fx + vy * fy) / vd >= 0.25 then
										sumX, sumY, cnt = sumX + alLoc.x, sumY + alLoc.y, cnt + 1
									end
								end
							end
						end
						local cx = (cnt > 0) and (sumX / cnt) or (loc.x + fx * 650)
						local cy = (cnt > 0) and (sumY / cnt) or (loc.y + fy * 650)
						local wx, wy = -fy, fx
						local wallOrigin = Vector(cx - wx * 700, cy - wy * 700, loc.z)
						S.RegisterLineHazard('wall_ds_' .. tostring(pid), wallOrigin, wx, wy, 1400, 220, 30.0, e, true, true, true)
					end
					-- Channeled circular AoE ultimates & invulnerable shard wards
					if e:HasModifier('modifier_witch_doctor_voodoo_switcheroo') then
						RegisterCircleHazard('c_sw_' .. tostring(pid), e:GetLocation(), 700, 1.2, nil, true)
					elseif e:IsChanneling() or e:IsCastingAbility() then
						local ab = e.GetCurrentActiveAbility and e:GetCurrentActiveAbility() or nil
						local abName = (ab ~= nil and not ab:IsNull()) and ab:GetName() or nil
						local spec = abName and CHANNELED_CIRCLE_SPELLS[abName] or nil
						if spec ~= nil then
							if abName == 'witch_doctor_death_ward' then wdCaster = e end
							RegisterCircleHazard('c_ch_' .. tostring(pid), e:GetLocation(), spec.radius, spec.duration, e, spec.piercesMI)
						end
					end
				end
			end
		end

		-- 2b. Live spawned enemy Death Ward unit gives exact killzone center (even when cast 600u away OR while WD is Glimmered!)
		-- Dota 2 Bot API exposes Death Ward in UNIT_LIST_ALL / UNIT_LIST_ENEMY_OTHER (UNIT_LIST_ENEMIES does not exist!).
		local myTeamH = GetTeam()
		local wardPools = { GetUnitList(UNIT_LIST_ALL) or {} }
		if UNIT_LIST_ENEMY_OTHER ~= nil then
			wardPools[#wardPools + 1] = GetUnitList(UNIT_LIST_ENEMY_OTHER) or {}
		end
		if UNIT_LIST_ENEMY_WARDS ~= nil then
			wardPools[#wardPools + 1] = GetUnitList(UNIT_LIST_ENEMY_WARDS) or {}
		end
		local seenSerpents, ssX, ssY, ssZ, ssCnt = {}, 0, 0, 128, 0
		for _, pool in ipairs(wardPools) do
			for _, u in ipairs(pool) do
				if u ~= nil and u.IsNull ~= nil and not u:IsNull() and u:IsAlive() and u:CanBeSeen()
				and (u.GetTeam == nil or u:GetTeam() ~= myTeamH) then
					local un = u:GetUnitName() or ''
					if string.find(un, 'death_ward', 1, true) then
						local wLoc = u:GetLocation()
						-- Replace hero-centered fallback with exact ward center if found
						if wdCaster ~= nil and wdCaster.GetPlayerID ~= nil then
							circleHazards['c_ch_' .. tostring(wdCaster:GetPlayerID())] = nil
						end
						RegisterCircleHazard('c_dw_unit', wLoc, 760, 1.4, wdCaster, true)
					elseif string.find(un, 'shadow_shaman_ward', 1, true) and not seenSerpents[u] then
						seenSerpents[u] = true
						local wLoc = u:GetLocation()
						if wLoc ~= nil then
							ssX, ssY, ssZ, ssCnt = ssX + wLoc.x, ssY + wLoc.y, wLoc.z, ssCnt + 1
						end
					end
				end
			end
		end
		if ssCnt >= 4 then
			RegisterCircleHazard('c_ss_wards', Vector(ssX / ssCnt, ssY / ssCnt, ssZ), 640, 1.4, nil, true)
		end

		-- 3. Fog-cast / contact fallback: Macropyre burn AND Wall of Replica contact/replica 2-point axis reconstruction
		for u, tSeen in pairs(seenWallReplicas) do
			if now - tSeen > 45.0 then seenWallReplicas[u] = nil end
		end
		for _, al in ipairs(allyHeroes) do
			if al ~= nil and not al:IsNull() and al:IsAlive() then
				local alLoc = al:GetLocation()
				if alLoc ~= nil and al:HasModifier('modifier_dark_seer_wall_slow') then
					local remSlow = J.GetModifierTime and J.GetModifierTime(al, 'modifier_dark_seer_wall_slow') or 0
					if remSlow == 0 or remSlow >= 0.72 then
						RegisterWallContact(alLoc.x, alLoc.y, now)
					end
				end
				if alLoc ~= nil and al:HasModifier('modifier_jakiro_macropyre_burn') then
					local covered = false
					for _, h in pairs(hazards) do
						if not h.isWall then
							local rx, ry = alLoc.x - h.ox, alLoc.y - h.oy
							local along = rx * h.dx + ry * h.dy
							local lat = math.abs(rx * (-h.dy) + ry * h.dx)
							if along >= -150 and along <= h.length + 150 and lat <= h.halfWidth + 80 then
								covered = true; break
							end
						end
					end
					if not covered then
						local orig = nil
						local hasScep = false
						if jakiroUnit ~= nil then
							orig = jakiroUnit:GetLocation()
							hasScep = (jakiroUnit.HasScepter and jakiroUnit:HasScepter()) == true
						elseif lastLineCasterLoc ~= nil then
							orig = lastLineCasterLoc
							hasScep = lastLineCasterScep
						else
							for _, enRec in pairs(State.enemies or {}) do
								if enRec.lastLoc ~= nil and (enRec.lastLoc.x ~= 0 or enRec.lastLoc.y ~= 0)
								and enRec.unit ~= nil and not enRec.unit:IsNull() and (enRec.unit:GetUnitName() or '') == 'npc_dota_hero_jakiro' then
									orig = enRec.lastLoc
									hasScep = (enRec.unit.HasScepter and enRec.unit:HasScepter()) == true
									break
								end
							end
						end
						if orig ~= nil and J.GetDistance(orig, alLoc) >= 40 then
							S.RegisterLineHazard('macro_fog', orig, alLoc.x - orig.x, alLoc.y - orig.y, hasScep and 1850 or 1450, 340, 6.0, jakiroUnit, hasScep, false, false)
						end
					end
				end
			end
		end

		-- 3b. Reconstruct/refine Wall of Replica line geometry from fresh wall contacts / replica spawn locations
		for i = #wallContacts, 1, -1 do
			if now - wallContacts[i].t > 30.0 then table.remove(wallContacts, i) end
		end
		if #wallContacts >= 2 then
			local bestP1, bestP2, bestD = nil, nil, 0
			for i = 1, #wallContacts - 1 do
				for j = i + 1, #wallContacts do
					local dx = wallContacts[j].x - wallContacts[i].x
					local dy = wallContacts[j].y - wallContacts[i].y
					local d = math.sqrt(dx * dx + dy * dy)
					if d >= 120 and d <= 1500 and d > bestD then
						bestD, bestP1, bestP2 = d, wallContacts[i], wallContacts[j]
					end
				end
			end
			if bestP1 ~= nil and bestP2 ~= nil then
				local wx, wy = (bestP2.x - bestP1.x) / bestD, (bestP2.y - bestP1.y) / bestD
				local mx, my = (bestP1.x + bestP2.x) * 0.5, (bestP1.y + bestP2.y) * 0.5
				local halfLen = math.max(700, bestD * 0.5 + 240)
				local orig = Vector(mx - wx * halfLen, my - wy * halfLen, 128)
				local newestT = math.max(bestP1.t, bestP2.t)
				local remDur = math.max(6.0, 30.0 - (now - newestT))
				for hk, hh in pairs(hazards) do
					if hh.isWall and hk ~= 'wall_ds_live' then hazards[hk] = nil end
				end
				S.RegisterLineHazard('wall_ds_live', orig, wx, wy, halfLen * 2, 220, remDur, nil, true, false, true)
			end
		elseif #wallContacts == 1 then
			local pt = wallContacts[1]
			local covered = false
			for _, h in pairs(hazards) do
				if h.isWall then
					local rx, ry = pt.x - h.ox, pt.y - h.oy
					local along = rx * h.dx + ry * h.dy
					local lat = math.abs(rx * (-h.dy) + ry * h.dx)
					if along >= -150 and along <= h.length + 150 and lat <= h.halfWidth + 80 then
						covered = true; break
					end
				end
			end
			if not covered then
				local ref = lastWallCasterLoc or J.GetEnemyFountain()
				if ref ~= nil then
					local vx, vy = pt.x - ref.x, pt.y - ref.y
					local vl = math.sqrt(vx * vx + vy * vy)
					if vl >= 20 then
						local wx, wy = -vy / vl, vx / vl
						local orig = Vector(pt.x - wx * 700, pt.y - wy * 700, 128)
						local remDur = math.max(6.0, 28.0 - (now - pt.t))
						S.RegisterLineHazard('wall_ds_live', orig, wx, wy, 1400, 220, remDur, nil, true, false, true)
					end
				end
			end
		end

		return hazards
	end

	-- Check if an arbitrary map coordinate lies inside an active line hazard (used by pre-landing TP check too!)
	function S.IsLocationInLineHazard(loc, isMagicImmune)
		if loc == nil then return false end
		S.UpdateHazards()
		for _, h in pairs(hazards) do
			if not (isMagicImmune and not h.piercesMagicImmune) then
				local rx, ry = loc.x - h.ox, loc.y - h.oy
				local along = rx * h.dx + ry * h.dy
				if along >= -120 and along <= h.length + 120 then
					local lat = math.abs(rx * (-h.dy) + ry * h.dx)
					if lat < h.halfWidth then
						return true, h
					end
				end
			end
		end
		return false, nil
	end

	-- Check if an arbitrary map coordinate lies inside ANY active hazard (line OR circular AoE killzone!)
	function S.IsLocationInHazard(loc, isMagicImmune)
		if loc == nil then return false, nil end
		local inLine, lh = S.IsLocationInLineHazard(loc, isMagicImmune)
		if inLine then return true, lh end
		for _, ch in pairs(circleHazards) do
			if not (isMagicImmune and not ch.piercesMagicImmune) then
				local dx, dy = loc.x - ch.cx, loc.y - ch.cy
				if (dx * dx + dy * dy) < (ch.radius * ch.radius) then
					return true, ch
				end
			end
		end
		return false, nil
	end

	-- Compute the nearest passable perpendicular sidestep point outside an active or winding-up Macropyre lane,
	-- OR shortest radial exit outside an active circular AoE killzone (yielding to stunners who can interrupt!).
	-- Returns nil when safe (never forces fountain retreat; resumes normal combat immediately once outside radius!).
	function S.GetLineHazardSidestepLocation(bot)
		if bot == nil or bot:IsNull() or not bot:IsAlive() then return nil end
		S.UpdateHazards()
		local botLoc = bot:GetLocation()
		if botLoc == nil then return nil end
		local isMI = bot:IsMagicImmune()
		local isBurning = bot:HasModifier('modifier_jakiro_macropyre_burn')

		local function EvalSideCost(cand, stepDist)
			local cost = stepDist * 1.4
			for _, tw in ipairs(bot:GetNearbyTowers(1300, true) or {}) do
				if J.IsValidBuilding(tw) and GetUnitToLocationDistance(tw, cand) <= 820 then
					cost = cost + 500
				end
			end
			for _, e in ipairs(J.GetNearbyHeroes(bot, 1100, true, BOT_MODE_NONE) or {}) do
				if J.IsValidHero(e) and GetUnitToLocationDistance(e, cand) <= 340 then
					cost = cost + 220
				end
			end
			local ftn = J.GetTeamFountain()
			if ftn ~= nil then
				cost = cost + J.GetDistance(cand, ftn) * 0.03
			end
			return cost
		end

		local hitH, hitLat = nil, 0
		for _, h in pairs(hazards) do
			if not (isMI and not h.piercesMagicImmune) then
				local rx, ry = botLoc.x - h.ox, botLoc.y - h.oy
				local along = rx * h.dx + ry * h.dy
				if along >= -120 and along <= h.length + 120 then
					local signedLat = rx * (-h.dy) + ry * h.dx
					local thresh = isBurning and (h.halfWidth + 60) or h.halfWidth
					if math.abs(signedLat) < thresh then
						hitH, hitLat = h, signedLat
						break
					end
				end
			end
		end
		if hitH ~= nil then
			local px, py = -hitH.dy, hitH.dx
			local margin = 95
			local stepL = math.max(180, (hitH.halfWidth + margin) - hitLat)
			local stepR = math.max(180, (hitH.halfWidth + margin) + hitLat)
			local candL = Vector(botLoc.x + px * stepL, botLoc.y + py * stepL, botLoc.z)
			local candR = Vector(botLoc.x - px * stepR, botLoc.y - py * stepR, botLoc.z)

			local passL = IsLocationPassable(candL)
			local passR = IsLocationPassable(candR)
			if not passL and not passR then
				candL = Vector(botLoc.x + px * (stepL * 0.7), botLoc.y + py * (stepL * 0.7), botLoc.z)
				candR = Vector(botLoc.x - px * (stepR * 0.7), botLoc.y - py * (stepR * 0.7), botLoc.z)
				passL, passR = IsLocationPassable(candL), IsLocationPassable(candR)
			end
			if passL and not passR then return candL end
			if passR and not passL then return candR end
			if passL and passR then
				-- For replica-spawning walls, ALWAYS prefer stepping off to the SAME side without crossing the wall!
				if hitH.isWall then
					return (hitLat >= 0) and candL or candR
				end
				return (EvalSideCost(candL, stepL) <= EvalSideCost(candR, stepR)) and candL or candR
			end
		elseif isBurning and not isMI then
			-- Unseen fog-cast Macropyre fallback: even if caster origin was never spotted, step 380u perpendicular
			-- to the fountain/enemy axis so a burning hero NEVER stands still melting in ground fire!
			local refLoc = lastLineCasterLoc or J.GetEnemyFountain()
			if refLoc ~= nil then
				local rx, ry = botLoc.x - refLoc.x, botLoc.y - refLoc.y
				local rl = math.sqrt(rx * rx + ry * ry)
				if rl >= 10 then
					local px, py = -ry / rl, rx / rl
					local candL = Vector(botLoc.x + px * 380, botLoc.y + py * 380, botLoc.z)
					local candR = Vector(botLoc.x - px * 380, botLoc.y - py * 380, botLoc.z)
					local passL, passR = IsLocationPassable(candL), IsLocationPassable(candR)
					if passL and not passR then return candL end
					if passR and not passL then return candR end
					if passL and passR then
						return (EvalSideCost(candL, 380) <= EvalSideCost(candR, 380)) and candL or candR
					end
				end
			end
		end

		-- Circular AoE killzones (e.g. Death Ward, Freezing Field): yield to stunners in range who can interrupt;
		-- everyone else steps cleanly outside radius + 140u!
		local hitC, hitCDist = nil, 0
		for _, ch in pairs(circleHazards) do
			if not (isMI and not ch.piercesMagicImmune) then
				local rx, ry = botLoc.x - ch.cx, botLoc.y - ch.cy
				local d = math.sqrt(rx * rx + ry * ry)
				if d < (ch.radius + 35) then
					if not CanBotInterruptCaster(bot, ch.caster) then
						hitC, hitCDist = ch, d
						break
					end
				end
			end
		end
		if hitC == nil then return nil end

		local ux, uy = 0, 0
		if hitCDist >= 15 then
			ux, uy = (botLoc.x - hitC.cx) / hitCDist, (botLoc.y - hitC.cy) / hitCDist
		else
			local ftn = J.GetTeamFountain()
			if ftn ~= nil then
				local fx, fy = ftn.x - botLoc.x, ftn.y - botLoc.y
				local fl = math.max(1, math.sqrt(fx * fx + fy * fy))
				ux, uy = fx / fl, fy / fl
			else
				ux, uy = -1, 0
			end
		end
		local targetR = hitC.radius + 140
		local bestCand, bestCost = nil, 1e12
		for _, deg in ipairs({ 0, 38, -38, 75, -75 }) do
			local a = math.rad(deg)
			local ca, sa = math.cos(a), math.sin(a)
			local dx, dy = ux * ca - uy * sa, ux * sa + uy * ca
			local cand = Vector(hitC.cx + dx * targetR, hitC.cy + dy * targetR, botLoc.z)
			if IsLocationPassable(cand) then
				local c = EvalSideCost(cand, J.GetDistance(botLoc, cand))
				if c < bestCost then bestCand, bestCost = cand, c end
			end
		end
		return bestCand
	end

	-- Geometric Ranged Combat Anti-Clump Spread (100% Hero-Agnostic):
	-- Prevents 3-5 ranged allies from piling onto a single <260u pixel in BOT_MODE_ATTACK and eating
	-- 4-man AoE stun/nuke chains. Takes ONE clean lateral flank step (260u, staying on High Ground if
	-- near Ancient and inside attack reach) throttled to 1.2s so DPS stays fluid!
	function S.GetCombatAntiClumpLocation(bot, target)
		if bot == nil or bot:IsNull() or not bot:IsAlive() or target == nil or target:IsNull() then return nil end
		local atkR = (bot.GetAttackRange and bot:GetAttackRange()) or 150
		if atkR < 320 or bot:IsChanneling() or bot:IsUsingAbility() then return nil end
		if J.GetHP(target) < 0.20 then return nil end
		local now = DotaTime()
		if bot._lastCombatSpreadAt ~= nil and (now - bot._lastCombatSpreadAt) < 1.2 then return nil end
		local botLoc = bot:GetLocation()
		local tgtLoc = target:GetLocation()
		if botLoc == nil or tgtLoc == nil then return nil end
		local enemiesNear = J.GetNearbyHeroes(bot, 1400, true, BOT_MODE_NONE) or {}
		if #enemiesNear < 2 then return nil end

		local myPos = J.GetPosition(bot) or 3
		local nearAllies = J.GetAlliesNearLoc(botLoc, 260) or {}
		local stackedCount, stackedOnCore = 0, false
		local sumX, sumY = 0, 0
		for _, al in ipairs(nearAllies) do
			if al ~= bot and J.IsValidHero(al) and not al:IsIllusion() then
				stackedCount = stackedCount + 1
				local alLoc = al:GetLocation()
				if alLoc ~= nil then
					sumX = sumX + alLoc.x
					sumY = sumY + alLoc.y
					if myPos >= 4 and (J.GetPosition(al) or 5) <= 2 and J.GetDistance(botLoc, alLoc) <= 210 then
						stackedOnCore = true
					end
				end
			end
		end
		if stackedCount < 2 and not stackedOnCore then return nil end

		local fx, fy = tgtLoc.x - botLoc.x, tgtLoc.y - botLoc.y
		local fl = math.sqrt(fx * fx + fy * fy)
		if fl < 1 then return nil end
		fx, fy = fx / fl, fy / fl
		-- Perpendicular flank axes
		local px, py = -fy, fx
		local cx, cy = sumX / stackedCount, sumY / stackedCount
		local awayDot = (botLoc.x - cx) * px + (botLoc.y - cy) * py
		local prefSign = (awayDot > 15) and 1 or ((awayDot < -15) and -1 or ((myPos == 1 or myPos == 4) and -1 or 1))
		local ourAnc = GetAncient(GetTeam())
		local ancLoc = (ourAnc ~= nil and not ourAnc:IsNull()) and ourAnc:GetLocation() or nil
		local ancH = (ancLoc ~= nil and GetHeightLevel ~= nil) and GetHeightLevel(ancLoc) or nil
		local myH = (GetHeightLevel ~= nil) and GetHeightLevel(botLoc) or nil
		local onOwnHG = (ancLoc ~= nil and ancH ~= nil and myH ~= nil and myH >= ancH and J.GetDistance(botLoc, ancLoc) <= 3250)

		for _, sgn in ipairs({ prefSign, -prefSign }) do
			local backStep = (fl < atkR * 0.72) and -130 or -40
			local cand = Vector(botLoc.x + px * sgn * 260 + fx * backStep, botLoc.y + py * sgn * 260 + fy * backStep, botLoc.z)
			if IsLocationPassable(cand) and not S.IsLocationInHazard(cand, bot:IsMagicImmune()) then
				local dropHG = onOwnHG and (GetHeightLevel(cand) < ancH or J.GetDistance(cand, ancLoc) > 3350)
				if not dropHG and J.GetDistance(cand, tgtLoc) <= atkR + 180 then
					bot._lastCombatSpreadAt = now
					return cand
				end
			end
		end
		return nil
	end

	-- Hero-Agnostic Target Durability & Reactive-Counter Penalty (prevents 4 allies from dogpiling
	-- a high-EHP / rear-mitigating frontline tank while squishier enemy heroes stand right beside them!).
	function S.GetTargetDurabilityPenalty(bot, target, enemyHeroes, hasBreak)
		if bot == nil or bot:IsNull() or target == nil or target:IsNull() then return 0.0, 1.0 end
		local tHp = J.GetHP(target)
		if tHp < 0.25 then return 0.0, 1.0 end
		local botLoc = bot:GetLocation()
		local tArmor = math.max(0, (target.GetArmor and target:GetArmor()) or 0)
		local tPhysEHP = math.max(1, target:GetHealth() or 800) * (1.0 + 0.06 * tArmor)
		local isReactiveRear = (not hasBreak)
			and (target.GetAbilityByName ~= nil and target:GetAbilityByName('bristleback_bristleback') ~= nil)
			and (botLoc ~= nil and target.IsFacingLocation ~= nil and not target:IsFacingLocation(botLoc, 110))
		if isReactiveRear then
			tPhysEHP = tPhysEHP * 1.45
		end
		local hasSquishierAlt = false
		if enemyHeroes ~= nil and #enemyHeroes >= 2 then
			for _, o in ipairs(enemyHeroes) do
				if o ~= target and J.IsValidHero(o) and not J.IsSuspiciousIllusion(o)
				and not o:IsInvulnerable() and not o:HasModifier('modifier_item_blade_mail_reflect')
				and GetUnitToUnitDistance(bot, o) <= 1350 then
					local oArmor = math.max(0, (o.GetArmor and o:GetArmor()) or 0)
					local oEHP = math.max(1, o:GetHealth() or 800) * (1.0 + 0.06 * oArmor)
					if oEHP < tPhysEHP * 0.68 then
						hasSquishierAlt = true
						break
					end
				end
			end
		end
		local penalty, rallyScale = 0.0, 1.0
		if hasSquishierAlt and (isReactiveRear or (tPhysEHP >= 4200 and tHp >= 0.42)) then
			penalty = isReactiveRear and 1.15 or 0.85
			rallyScale = 0.30
		elseif isReactiveRear and tHp >= 0.45 then
			-- Even without another visible target, avoid feeding reactive rear spikes when already stacked & hurt
			local qIdx = bot.GetModifierByName and bot:GetModifierByName('modifier_bristleback_quill_spray') or -1
			local qStacks = (qIdx ~= nil and qIdx >= 0 and bot.GetModifierStackCount) and (bot:GetModifierStackCount(qIdx) or 0) or 0
			if qStacks >= 4 and J.GetHP(bot) < 0.62 then
				penalty = 0.70
				rallyScale = 0.50
			else
				penalty = 0.35
			end
		end
		return penalty, rallyScale
	end

	-- Wall-segment chase bypass (prevents melee/ranged heroes from walking straight through a replica-spawning
	-- wall to chase a healthy enemy on the other side; routes cleanly around the nearer wall endpoint instead!).
	function S.GetWallBypassLocation(bot, target, moveLoc)
		if bot == nil or bot:IsNull() or not bot:IsAlive() or moveLoc == nil then return nil end
		S.UpdateHazards()
		local hasWall = false
		for _, h in pairs(hazards) do
			if h.isWall then hasWall = true; break end
		end
		if not hasWall then return nil end
		if target ~= nil and not target:IsNull() and J.GetHP(target) < 0.18 and GetUnitToUnitDistance(bot, target) <= 420 then
			return nil
		end
		local botLoc = bot:GetLocation()
		if botLoc == nil then return nil end

		for _, h in pairs(hazards) do
			if h.isWall then
				local rx1, ry1 = botLoc.x - h.ox, botLoc.y - h.oy
				local rx2, ry2 = moveLoc.x - h.ox, moveLoc.y - h.oy
				local along1, lat1 = rx1 * h.dx + ry1 * h.dy, rx1 * (-h.dy) + ry1 * h.dx
				local along2, lat2 = rx2 * h.dx + ry2 * h.dy, rx2 * (-h.dy) + ry2 * h.dx
				local crosses = false
				if (lat1 * lat2 <= 0) and math.abs(lat1 - lat2) > 1 then
					local t = lat1 / (lat1 - lat2)
					local alongCross = along1 + t * (along2 - along1)
					if alongCross >= -160 and alongCross <= h.length + 160 then
						crosses = true
					end
				elseif along2 >= -140 and along2 <= h.length + 140 and math.abs(lat2) < h.halfWidth then
					crosses = true
				end
				if crosses then
					local side = (lat1 >= 0) and 1 or -1
					local px, py = -h.dy, h.dx
					local safeLat = h.halfWidth + 100
					local endA = Vector(h.ox - h.dx * 240 + px * side * safeLat, h.oy - h.dy * 240 + py * side * safeLat, botLoc.z)
					local endB = Vector(h.ox + h.dx * (h.length + 240) + px * side * safeLat, h.oy + h.dy * (h.length + 240) + py * side * safeLat, botLoc.z)
					local dA = J.GetDistance(botLoc, endA) + J.GetDistance(endA, moveLoc)
					local dB = J.GetDistance(botLoc, endB) + J.GetDistance(endB, moveLoc)
					local cand1, cand2 = (dA <= dB) and endA or endB, (dA <= dB) and endB or endA
					if IsLocationPassable(cand1) and J.GetDistance(botLoc, cand1) <= 1050 then
						return cand1
					elseif IsLocationPassable(cand2) and J.GetDistance(botLoc, cand2) <= 1050 then
						return cand2
					end
					-- Hold safely on our current side of the wall instead of crossing through it!
					local holdAlong = Clamp(along1, -120, h.length + 120)
					local holdLoc = Vector(h.ox + h.dx * holdAlong + px * side * safeLat, h.oy + h.dy * holdAlong + py * side * safeLat, botLoc.z)
					return IsLocationPassable(holdLoc) and holdLoc or botLoc
				end
			end
		end
		return nil
	end

	-- Reset helper for isolated unit tests
	function S.ResetHazardsForTest()
		hazards = {}
		circleHazards = {}
		lastScanAt = -999
		lastLineCasterLoc = nil
		lastLineCasterScep = false
		lastWallCasterLoc = nil
		wallContacts = {}
		seenWallReplicas = {}
	end
end

return M
