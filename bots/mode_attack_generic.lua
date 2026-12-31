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
	return NativeAttack.GetDesire(bot, state)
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
