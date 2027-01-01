local Utils = require( GetScriptDirectory()..'/FunLib/utils' )

local X = {}

local generic_hidden = 'generic_hidden'

if DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE == nil then DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE = 64 end
X['sAllyUnitAbilityIndex'] = {

		["bloodseeker_bloodrage"] = true,
		["omniknight_purification"] = true,
		["omniknight_repel"] = true,
		["medusa_mana_shield"] = true,
		["grimstroke_spirit_walk"] = true,
		["dazzle_shallow_grave"] = true,
		["dazzle_shadow_wave"] = true,
		["ogre_magi_bloodlust"] = true,
		["lich_frost_shield"] = true,

}


X['sProjectileAbilityIndex'] = {

		["chaos_knight_chaos_bolt"] = true,
		["grimstroke_ink_creature"] = true,
		["lich_chain_frost"] = true,
		["medusa_mystic_snake"] = true,
		["phantom_assassin_stifling_dagger"] = true,
		["phantom_lancer_spirit_lance"] = true,
		["skeleton_king_hellfire_blast"] = true,
		["skywrath_mage_arcane_bolt"] = true,
		["sven_storm_bolt"] = true,
		["vengefulspirit_magic_missile"] = true,
		["viper_viper_strike"] = true,
		["witch_doctor_paralyzing_cask"] = true,

}


X['sOnlyProjectileAbilityIndex'] = {

		["necrolyte_death_pulse"] = true,
		["arc_warden_spark_wraith"] = true,
		["tinker_heat_seeking_missile"] = true,
		["skywrath_mage_concussive_shot"] = true,
		["rattletrap_battery_assault"] = true,
		["queenofpain_scream_of_pain"] = true,

}


X['sStunProjectileAbilityIndex'] = {

		["chaos_knight_chaos_bolt"] = true,
		["skeleton_king_hellfire_blast"] = true,
		["sven_storm_bolt"] = true,
		["vengefulspirit_magic_missile"] = true,
		["witch_doctor_paralyzing_cask"] = true,
		["dragon_knight_dragon_tail"] = true,

}



function X.GetTalentList( bot )

	local sTalentList = {}
	for i = 0, 25
	do
		local hAbility = bot:GetAbilityInSlot( i )
		if hAbility ~= nil and hAbility:IsTalent()
		then
			table.insert( sTalentList, hAbility:GetName() )
		end
	end

	return sTalentList

end

function X.GetAbilityList( bot )
	local sAbilityList = { }
	local totalUpgradeableAbilities = 10
	local unitName = bot:GetUnitName()
	for slot = 0, totalUpgradeableAbilities
	do
		local ability = bot:GetAbilityInSlot(slot)
		if ability then
			local name = ability:GetName()
			--print(unitName..' has ability name= '..name..', at slot idx= '..slot)
			if name == generic_hidden then
				-- if we dont check slots but just dropping generic_hidden, it can cause some others fail to learn abilities correctly, e.g. chen.
				if slot ~= 0 then
					--print('[WARN] The ability '..name..' on slot '..slot..' cannot be accessed for hero: '..unitName)
					table.insert(sAbilityList, generic_hidden)
				else
					print('[WARN] The ability '..name..' on slot '..slot..' does not make sense. Check if there is anything wrong with this hero: '..unitName)
				end
			elseif Utils.AbilityBehaviorHasFlag(ability:GetBehavior(), DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE) and ability:IsHidden() then
				--print('[WARN] The ability '..name..' on slot '..slot..' is not learnable (e.g. innate like) for hero: '..unitName)
			elseif ability:IsUltimate() and slot >= 4 then
				-- print('[INFO] The ability '..name..' on slot '..slot..' is the ultimate for hero: '..unitName)
				if Utils.AbilityBehaviorHasFlag(ability:GetBehavior(), DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE) or ability:IsHidden() then
					print('[WARN] The ability '..name..' on slot '..slot..' seems to be an ultimate for hero: '..unitName..'. But it is not learnable OR hidden. Check if there is anything wrong with this hero.')
				else
					sAbilityList[6] = name
					--print(unitName..' loaded ultimate ability with name= '..name..', at idx= '..slot)
				end
				-- if slot > 5 then
				-- 	print('[WARN] The ability '..name..' on slot '..slot..' is another ultimate for hero: '..unitName..'. Wrong slot detected. Check if there is anything wrong with this hero.')
				-- end
			elseif not ability:IsTalent() then
				table.insert(sAbilityList, name)
				--print(unitName..' loaded ability with name= '..name..', at idx= '..slot)
			else
				print(unitName..' failed to load ability with name= '..name..', at idx= '..slot)
			end
		else
			print('[WARN] It seems there is no ability on slot '..slot..' for '..unitName)
		end
	end

	return sAbilityList
end


function X.GetRandomBuild( tBuildList )

	return tBuildList[RandomInt( 1, #tBuildList )]

end


function X.GetTalentBuild( tTalentTreeList )

	local nTalentBuildList = {
							[1] = ( tTalentTreeList['t10'][1] == 0 and 1 or 2 ),
							[2] = ( tTalentTreeList['t15'][1] == 0 and 3 or 4 ),
							[3] = ( tTalentTreeList['t20'][1] == 0 and 5 or 6 ),
							[4] = ( tTalentTreeList['t25'][1] == 0 and 7 or 8 ),
							[5] = ( tTalentTreeList['t10'][1] == 0 and 2 or 1 ),
							[6] = ( tTalentTreeList['t15'][1] == 0 and 4 or 3 ),
							[7] = ( tTalentTreeList['t20'][1] == 0 and 6 or 5 ),
							[8] = ( tTalentTreeList['t25'][1] == 0 and 8 or 7 ),
						  }

	return nTalentBuildList

end


function X.GetSkillList( sAbilityList, nAbilityBuildList, sTalentList, nTalentBuildList )
	local botName = GetBot():GetUnitName()
	-- build it to not hard code here anymore as it's annoying patch changes
	local sSkillList = {}
	-- Default dynamic mapping for heroes with standard progressions
	local talent_idx = 1
	local ability_idx = 1
	-- Calculate total slots based on available abilities and talents.
	local totalSlots = #nAbilityBuildList + #nTalentBuildList
	for i = 1, totalSlots do
		-- Insert a talent when it's a talent slot or when all abilities have been used.
		if (i >= 10 and (i % 5 == 0 or ability_idx > #nAbilityBuildList)) then
			sSkillList[i] = sTalentList[nTalentBuildList[talent_idx]]
			talent_idx = talent_idx + 1
		else
			if ability_idx <= #nAbilityBuildList then
				sSkillList[i] = sAbilityList[nAbilityBuildList[ability_idx]]
				ability_idx = ability_idx + 1
			end
		end
	end

	if botName == 'npc_dota_hero_meepo'
	then
		sSkillList = {
						[1] = sAbilityList[nAbilityBuildList[1]],
						[2] = sAbilityList[nAbilityBuildList[2]],
						[3] = sAbilityList[nAbilityBuildList[3]],
						[4] = sAbilityList[nAbilityBuildList[4]],
						[5] = sAbilityList[nAbilityBuildList[5]],
						[6] = sAbilityList[nAbilityBuildList[6]],
						[7] = sAbilityList[nAbilityBuildList[7]],
						[8] = sAbilityList[nAbilityBuildList[8]],
						[9] = sAbilityList[nAbilityBuildList[9]],
						[10] = sAbilityList[nAbilityBuildList[10]],
						[11] = sTalentList[nTalentBuildList[1]],
						[12] = sAbilityList[nAbilityBuildList[11]],
						[13] = sAbilityList[nAbilityBuildList[12]],
						[14] = sAbilityList[nAbilityBuildList[13]],
						[15] = sTalentList[nTalentBuildList[2]],
						[16] = sAbilityList[nAbilityBuildList[14]],
						[17] = sAbilityList[nAbilityBuildList[15]],
						[18] = sTalentList[nTalentBuildList[3]],
						[19] = sTalentList[nTalentBuildList[4]],
						[20] = sTalentList[nTalentBuildList[5]],
						[21] = sTalentList[nTalentBuildList[6]],
						[22] = sTalentList[nTalentBuildList[7]],
						[23] = sTalentList[nTalentBuildList[8]],
						[24] = sAbilityList[nAbilityBuildList[16]],
						[25] = sTalentList[nTalentBuildList[3]],
						[26] = sTalentList[nTalentBuildList[4]],
						[27] = sTalentList[nTalentBuildList[5]],
						[28] = sTalentList[nTalentBuildList[6]],
						[29] = sTalentList[nTalentBuildList[7]],
						[30] = sTalentList[nTalentBuildList[8]],
		}
	end
	if botName == 'npc_dota_hero_invoker'
	then
		sSkillList = {
						[1] = sAbilityList[nAbilityBuildList[1]],
						[2] = sAbilityList[nAbilityBuildList[2]],
						[3] = sAbilityList[nAbilityBuildList[3]],
						[4] = sAbilityList[nAbilityBuildList[4]],
						[5] = sAbilityList[nAbilityBuildList[5]],
						[6] = sAbilityList[nAbilityBuildList[6]],
						[7] = sAbilityList[nAbilityBuildList[7]],
						[8] = sAbilityList[nAbilityBuildList[8]],
						[9] = sAbilityList[nAbilityBuildList[9]],
						[10] = sTalentList[nTalentBuildList[1]],
						[11] = sAbilityList[nAbilityBuildList[10]],
						[12] = sAbilityList[nAbilityBuildList[11]],
						[13] = sAbilityList[nAbilityBuildList[12]],
						[14] = sAbilityList[nAbilityBuildList[13]],
						[15] = sTalentList[nTalentBuildList[2]],
						[16] = sAbilityList[nAbilityBuildList[14]],
						[17] = sAbilityList[nAbilityBuildList[15]],
						[18] = sAbilityList[nAbilityBuildList[16]],
						[19] = sAbilityList[nAbilityBuildList[17]],
						[20] = sTalentList[nTalentBuildList[3]],
						[21] = sAbilityList[nAbilityBuildList[18]],
						[22] = sAbilityList[nAbilityBuildList[19]],
						[23] = sAbilityList[nAbilityBuildList[20]],
						[24] = sAbilityList[nAbilityBuildList[21]],
						[25] = sTalentList[nTalentBuildList[4]],
						[26] = sTalentList[nTalentBuildList[5]],
						[27] = sTalentList[nTalentBuildList[6]],
						[28] = sTalentList[nTalentBuildList[7]],
						[29] = sTalentList[nTalentBuildList[8]],
					}
	end

	-- print("Aba list for: "..botName)
    -- Utils.PrintTable(sSkillList)
	return sSkillList
end


function X.IsHeroInEnemyTeam( sHero )

	for _, id in pairs( GetTeamPlayers( GetOpposingTeam() ) )
	do
		if GetSelectedHeroName( id ) == sHero
		then
			return true
		end
	end

	return false

end


local KEZ_SAI_MAP = {
	kez_echo_slash = 'kez_falcon_rush',
	kez_grappling_claw = 'kez_talon_toss',
	kez_kazurai_katana = 'kez_shodo_sai',
	kez_raptor_dance = 'kez_ravens_veil',
}

local KEZ_KATANA_MAP = {
	kez_falcon_rush = 'kez_echo_slash',
	kez_talon_toss = 'kez_grappling_claw',
	kez_shodo_sai = 'kez_kazurai_katana',
	kez_ravens_veil = 'kez_raptor_dance',
}

function X.ResolveHeroAbility( bot, botName, abName )
	if bot == nil or abName == nil then return nil, abName end
	local resolvedName = abName
	if botName == 'npc_dota_hero_kez' then
		local mapped = (bot.kez_mode == 'sai') and KEZ_SAI_MAP[abName] or KEZ_KATANA_MAP[abName]
		if mapped ~= nil then
			local mAb = bot:GetAbilityByName(mapped)
			if mAb ~= nil and not mAb:IsHidden() then
				return mAb, mapped
			end
		end
	end
	local ab = bot:GetAbilityByName(resolvedName)
	if botName == 'npc_dota_hero_kez' and (ab == nil or ab:IsHidden()) then
		local alt = KEZ_SAI_MAP[abName] or KEZ_KATANA_MAP[abName]
		if alt ~= nil then
			local altAb = bot:GetAbilityByName(alt)
			if altAb ~= nil and not altAb:IsHidden() then
				return altAb, alt
			end
		end
	end
	return ab, resolvedName
end

-- Synchronize a hero's planned skill list against already-learned ability/talent levels.
-- Unlike naive (botLevel - availPts) slicing, this:
--   1. Never strips Entry #1 at PRE_GAME (when GetLevel()==1 and GetAbilityPoints()==0).
--   2. Ignores Patch 7.42 auto-leveled special_bonus_attributes (which consume ability
--      points at Lv15-17 and Lv19-22 without appearing in sSkillList).
--   3. Preserves exact remaining upgrades after mid-game script reload or !pos role swaps.
function X.SyncSkillListToHeroState( bot, fullList )
	if fullList == nil or #fullList == 0 then return fullList end
	if bot == nil or bot.GetAbilityByName == nil then return fullList end

	local botLevel = (bot.GetLevel and bot:GetLevel()) or 1
	local availPts = (bot.GetAbilityPoints and bot:GetAbilityPoints()) or 0
	local now = (DotaTime and DotaTime()) or 0
	if botLevel <= 1 and (now < -20 or availPts >= 1) then
		local copy = {}
		for i = 1, #fullList do copy[i] = fullList[i] end
		return copy
	end

	local botName = (bot.GetUnitName and bot:GetUnitName()) or ''
	local credited = {}
	local trimmed = {}
	for i = 1, #fullList do
		local abName = fullList[i]
		if abName ~= nil and abName ~= generic_hidden then
			local ab = X.ResolveHeroAbility(bot, botName, abName)
			local curLv = (ab ~= nil and ab.GetLevel ~= nil) and ab:GetLevel() or 0
			local maxLv = (ab ~= nil and ab.GetMaxLevel ~= nil) and ab:GetMaxLevel() or 0
			local used = credited[abName] or 0
			if ab ~= nil and (used < curLv or (maxLv > 0 and curLv >= maxLv)) then
				credited[abName] = used + 1
			else
				table.insert(trimmed, abName)
			end
		end
	end

	if #trimmed > 0 then
		return trimmed
	end
	return Utils.CombineTablesUnique(X.GetTalentList(bot), X.GetAbilityList(bot))
end

-- Pick the best currently-upgradable entry from skillList without deleting entries that are
-- merely level-gated (e.g. Lv15/20/25 talents reached early, or spells temporarily hidden).
-- Returns: chosenIdx, resolvedAbilityName (or nil, nil if nothing is upgradable right now).
function X.SelectNextUpgradableSkill( bot, botName, botLevel, skillList )
	if bot == nil or skillList == nil or #skillList == 0 then return nil, nil end
	-- Never mutate or strip a transformed hero's planned skill list while basic slots are temporarily swapped
	if bot.HasModifier ~= nil and bot:HasModifier('modifier_morphling_replicate') then
		return nil, nil
	end

	-- 1. Strip ONLY permanently invalid (nil / generic_hidden) or already-maxed entries in place.
	--    NEVER delete entries whose GetAbilityByName temporarily returns nil (e.g. Morphling Morph /
	--    temporary ability swaps), otherwise a single transformed tick wipes the hero's entire skill build!
	local i = 1
	while i <= #skillList do
		local abName = skillList[i]
		if abName == nil or abName == generic_hidden then
			table.remove(skillList, i)
		else
			local ab = X.ResolveHeroAbility(bot, botName, abName)
			if ab == nil then
				i = i + 1
			else
				local maxLv = (ab.GetMaxLevel ~= nil) and ab:GetMaxLevel() or 0
				if maxLv > 0 and ab:GetLevel() >= maxLv then
					table.remove(skillList, i)
				else
					i = i + 1
				end
			end
		end
	end

	if #skillList == 0 then return nil, nil end

	local function isSubAbilityBlocked(abName)
		if abName == 'phoenix_fire_spirits' then
			local hSub = bot:GetAbilityByName('phoenix_launch_fire_spirit')
			if hSub ~= nil and not hSub:IsHidden() then return true end
		elseif abName == 'alchemist_unstable_concoction' then
			local hSub = bot:GetAbilityByName('alchemist_unstable_concoction_throw')
			if hSub ~= nil and not hSub:IsHidden() then return true end
		end
		return false
	end

	local function canUpgradeNow(ab)
		if ab == nil then return false end
		if ab.IsHidden ~= nil and ab:IsHidden() then return false end
		local reqLv = (ab.GetHeroLevelRequiredToUpgrade ~= nil) and ab:GetHeroLevelRequiredToUpgrade() or 0
		if botLevel < reqLv then return false end
		if ab.CanAbilityBeUpgraded ~= nil and not ab:CanAbilityBeUpgraded() then return false end
		local maxLv = (ab.GetMaxLevel ~= nil) and ab:GetMaxLevel() or 0
		if maxLv > 0 and ab:GetLevel() >= maxLv then return false end
		return true
	end

	-- 2. Proactive ultimate priority (Lv6/12/18): if an upcoming ultimate within the next
	--    6 entries is upgradable right now, level it immediately so reload offsets or
	--    build shifts never delay ultimate availability (and at Lv18 beats talent points).
	for uIdx = 1, math.min(#skillList, 6) do
		local uName = skillList[uIdx]
		if uName ~= nil and uName ~= 'visage_summon_familiars' and not isSubAbilityBlocked(uName) then
			local uAb, uResolved = X.ResolveHeroAbility(bot, botName, uName)
			if uAb ~= nil and uAb.IsUltimate ~= nil and uAb:IsUltimate() and canUpgradeNow(uAb) then
				return uIdx, uResolved
			end
		end
	end

	-- 3. Scan forward for the first currently-upgradable entry, keeping any temporarily
	--    level-gated entries (e.g. Lv10/15/20/25 talents) intact in place until unlocked.
	for idx = 1, #skillList do
		local abName = skillList[idx]
		if abName ~= nil and not isSubAbilityBlocked(abName) then
			local ab, resolved = X.ResolveHeroAbility(bot, botName, abName)
			if canUpgradeNow(ab) then
				return idx, resolved
			end
		end
	end

	return nil, nil
end

function X.GetOutfitName( bot )

	return 'item_'..string.gsub( bot:GetUnitName(), 'npc_dota_hero_', '' )..'_outfit'

end


return X
-- dota2jmz@163.com QQ:2462331592..
