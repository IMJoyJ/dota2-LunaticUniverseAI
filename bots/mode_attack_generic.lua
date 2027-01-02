-- ============================================================================
-- mode_attack_generic.lua (Slot 2: BOT_MODE_ATTACK)
-- Unified 100%-Lua reimplementation of Valve's Patch 7.42 CDOTA_BotMode_Attack
-- for ALL 128 heroes (zero C++ fallback), powered by FunLib/attack/native_attack.
-- ============================================================================

local bot = GetBot()
local botName = bot and bot:GetUnitName() or ''
if bot == nil or not bot:IsHero() or not string.find(botName, 'hero') or bot:IsIllusion() then
	return
end

local J = require(GetScriptDirectory() .. '/FunLib/jmz_func')
local StackPull = require(GetScriptDirectory() .. '/FunLib/aba_stack_pull')
local NativeAttack = require(GetScriptDirectory() .. '/FunLib/attack/native_attack')

local state = NativeAttack.CreateState()

function GetDesire()
	-- Guard against Valve Patch 7.42 engine null-deref in CDOTA_Bot_Hero_Juggernaut::vtable[7]
	-- (server.dll+0x2c99f05): C++ DoModeThink runs hero-specific Blade Fury logic BEFORE Lua
	-- mode_attack_generic:Think() whenever modeID == BOT_MODE_ATTACK (2) and Blade Fury is active,
	-- crashing on [m_pBladeFury+0x498] == NULL if m_hAttackTarget dies/vanishes. Yielding ATTACK
	-- to ROAM (modeID ~= 2) while spinning skips the buggy C++ branch cleanly.
	if botName == 'npc_dota_hero_juggernaut' and bot:HasModifier('modifier_juggernaut_blade_fury') then
		return BOT_MODE_DESIRE_NONE
	end
	local des = NativeAttack.GetDesire(bot, state)
	-- During laning phase, healthy Safelane Pos 5 yields casual lane-poke ATTACK to our :36..:58
	-- Small Camp double-stack & stacked-camp pull cadence (never yield when an enemy is killable <38% HP
	-- or an allied lane core is critically endangered <40% HP!).
	if des > 0.65 and J.IsInLaningPhase() and J.GetPosition(bot) >= 4
	and StackPull.ShouldYieldToStackPull ~= nil and StackPull.ShouldYieldToStackPull(bot) then
		local urgentFight = false
		for _, e in pairs(J.GetEnemiesNearLoc(bot:GetLocation(), 1050) or {}) do
			if J.IsValidHero(e) and J.GetHP(e) < 0.38 then urgentFight = true; break end
		end
		if not urgentFight then
			for _, a in pairs(J.GetAlliesNearLoc(bot:GetLocation(), 950) or {}) do
				if a ~= bot and J.IsValidHero(a) and not a:IsIllusion() and J.GetPosition(a) <= 3
				and J.GetHP(a) < 0.40 and #J.GetEnemiesNearLoc(a:GetLocation(), 650) >= 1 then
					urgentFight = true; break
				end
			end
		end
		if not urgentFight then
			return math.min(des, 0.65)
		end
	end
	return des
end

function OnStart()
	return NativeAttack.OnStart(bot, state)
end

function OnEnd()
	return NativeAttack.OnEnd(bot, state)
end

function Think()
	-- Hold position during OD's brief Astral->Meteor Hammer timing countdown so native_attack doesn't pull OD off-range
	if bot._odMeteorWaitUntil ~= nil and DotaTime() < bot._odMeteorWaitUntil and bot._odMeteorTargetLoc ~= nil then
		if not bot:IsChanneling() and bot:NumQueuedActions() == 0 then
			if GetUnitToLocationDistance(bot, bot._odMeteorTargetLoc) > 520 then
				bot:Action_MoveToLocation(bot._odMeteorTargetLoc)
			end
		end
		return
	end
	return NativeAttack.Think(bot, state)
end
