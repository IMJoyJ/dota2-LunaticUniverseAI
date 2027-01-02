-- Build loading, ARDM handle refresh, and ability level-up logic.
local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local GAMEMODE_ARDM = GAMEMODE_ARDM or 20

local M = {}

function M.Register( X, state )
	-- Align initial sAbilityLevelUpList against already-learned ability/talent levels.
	-- Safe at PRE_GAME (Lv1, availPts=0 preserves Entry #1) and on mid-game reloads / !pos swaps.
	if state.sAbilityLevelUpList ~= nil and #state.sAbilityLevelUpList > 0 then
		state.sAbilityLevelUpList = J.Skill.SyncSkillListToHeroState(state.bot, state.sAbilityLevelUpList)
	end

	-- Reload BotBuild for the current hero+role (shared by ARDM swap and !pos swap)
	local function ReloadBotBuild(reason)
		local heroFile = string.gsub(state.botName, "npc_dota_", "")
		print("[Reload] "..reason.." for "..state.botName..", loading BotLib/"..heroFile)
		local ok, newBuild = pcall(dofile, GetScriptDirectory().."/BotLib/"..heroFile)
		if ok and newBuild ~= nil then
			state.BotBuild = newBuild
			state.bDeafaultAbilityHero = state.BotBuild['bDeafaultAbility']
			state.bDeafaultItemHero = state.BotBuild['bDeafaultItem']
			if newBuild['sSkillList'] ~= nil and #newBuild['sSkillList'] > 0 then
				state.sAbilityLevelUpList = J.Skill.SyncSkillListToHeroState(state.bot, newBuild['sSkillList'])
				print("[Reload] Skill list: "..#state.sAbilityLevelUpList.." entries remaining")
			end
		else
			print("[Reload] dofile FAILED for "..heroFile..": "..tostring(newBuild))
		end
	end

	-- ARDM: Refresh the bot handle and detect stale hero instances.
	-- Returns true if this script instance should do NOTHING (stale hero from a past life).
	local function RefreshBotHandle()
		local isStale, freshBot, freshName = J.IsStaleARDMHero(state.bot, state.botName)
		if isStale then
			print("[ARDM] Stale ability script: this="..state.botName..", current="..freshName)
			return true
		end

		-- Update handle/name if changed (hero swapped in place)
		if freshName ~= state.botName then
			print("[ARDM] Hero swap detected: "..state.botName.." -> "..freshName)
			state.bot = freshBot
			state.botName = freshName
			state.bNeedARDMReload = true
		elseif freshBot ~= state.bot then
			state.bot = freshBot
		end

		-- Reload BotLib when hero changed and is alive (abilities initialized)
		if state.bNeedARDMReload and state.bot:IsAlive() then
			state.bNeedARDMReload = false
			local heroFile = string.gsub(state.botName, "npc_dota_", "")
			print("[ARDM] Loading BotLib/"..heroFile..".lua for "..state.botName)
			local ok, newBuild = pcall(dofile, GetScriptDirectory().."/BotLib/"..heroFile)
			if not ok then
				print("[ARDM] dofile FAILED for "..heroFile..": "..tostring(newBuild))
			end
			if ok and newBuild ~= nil and newBuild['sSkillList'] ~= nil and #newBuild['sSkillList'] > 0 then
				state.BotBuild = newBuild
				state.bDeafaultAbilityHero = state.BotBuild['bDeafaultAbility']
				state.bDeafaultItemHero = state.BotBuild['bDeafaultItem']
				state.sAbilityLevelUpList = state.BotBuild['sSkillList']
				print("[ARDM] Loaded BotLib for "..state.botName.." with "..#state.sAbilityLevelUpList.." skill entries, first: "..tostring(state.sAbilityLevelUpList[1]))
			else
				local abilityList = J.Skill.GetAbilityList(state.bot)
				local talentList = J.Skill.GetTalentList(state.bot)
				print("[ARDM] BotLib load failed or empty for "..state.botName..", abilities: "..#abilityList..", talents: "..#talentList)
				if #abilityList > 0 then
					state.BotBuild = nil
					state.bDeafaultAbilityHero = false
					state.bDeafaultItemHero = false
					state.sAbilityLevelUpList = J.Utils.CombineTablesUnique(talentList, abilityList)
					print("[ARDM] Using generic build for "..state.botName.." with "..#state.sAbilityLevelUpList.." entries")
				else
					print("[ARDM] Abilities not ready for "..state.botName..", retrying next frame")
					state.bNeedARDMReload = true
				end
			end
		elseif state.bNeedARDMReload and not state.bot:IsAlive() then
			print("[ARDM] Waiting for "..state.botName.." to respawn")
		end

		return false
	end

	local function AbilityLevelUpComplement()
		if GetGameState() ~= GAME_STATE_PRE_GAME
			and GetGameState() ~= GAME_STATE_GAME_IN_PROGRESS
		then
			return
		end

		if J.CanNotUseAbility(state.bot) then
			return
		end

		-- Detect position change from !pos command: reload BotBuild for new role
		local nCurrentPos = J.GetPosition(state.bot)
		if state.nLastKnownPosition == nil then
			state.nLastKnownPosition = nCurrentPos
		elseif nCurrentPos ~= state.nLastKnownPosition then
			print("[PosSwap] "..state.botName.." position changed: pos"..state.nLastKnownPosition.." -> pos"..nCurrentPos)
			state.nLastKnownPosition = nCurrentPos
			ReloadBotBuild("Position swap to pos"..nCurrentPos)
			-- Signal item purchase to also rebuild
			state.bot.needPurchaseRebuild = true
		end

		if state.bot:GetLevel() >= 30
			and state.botName == "npc_dota_hero_bloodseeker"
		then
			return
		end

		if DotaTime() < 15
		then
			state.bot.theRole = J.Role.GetCurrentSuitableRole( state.bot, state.botName )
		end

		local botLoc = state.bot:GetLocation()
		if state.bot:IsAlive()
			and DotaTime() > 90
			and state.bot:GetCurrentActionType() == BOT_ACTION_TYPE_MOVE_TO
			and not IsLocationPassable( botLoc )
		then
			if state.bot.stuckLoc == nil
			then
				state.bot.stuckLoc = botLoc
				state.bot.stuckTime = DotaTime()
			elseif state.bot.stuckLoc ~= botLoc
			then
				state.bot.stuckLoc = botLoc
				state.bot.stuckTime = DotaTime()
			end
		else
			state.bot.stuckTime = nil
			state.bot.stuckLoc = nil
		end

		if state.bot.needRefreshAbilitiesFor737 ~= nil and state.BotBuild ~= nil then
			state.sAbilityLevelUpList = state.BotBuild['sSkillList']
			if not state.bot.needRefreshAbilitiesFor737 then state.bot.needRefreshAbilitiesFor737 = nil end
		end

		local botLevel = state.bot:GetLevel()

		if GetGameMode() == GAMEMODE_ARDM and state.bot:GetAbilityPoints() > 0 then
			print("[ARDM] "..state.botName.." Lv"..botLevel.." has "..state.bot:GetAbilityPoints().." ability points, skill list has "..#state.sAbilityLevelUpList.." entries"
				..(#state.sAbilityLevelUpList > 0 and (", next: "..tostring(state.sAbilityLevelUpList[1])) or ""))
		end

		if #state.sAbilityLevelUpList >= 1
		and state.bot:GetAbilityPoints() > 0
		then
			if J.IsTryingtoUseAbility(state.bot) then return end

			-- ARDM: if the head ability doesn't exist yet on a freshly swapped hero, rebuild list.
			if GetGameMode() == GAMEMODE_ARDM and state.sAbilityLevelUpList[1] ~= nil then
				local headAb = state.bot:GetAbilityByName(state.sAbilityLevelUpList[1])
				if headAb == nil then
					local abilityList = J.Skill.GetAbilityList(state.bot)
					local talentList = J.Skill.GetTalentList(state.bot)
					if #abilityList >= 3 then
						print("[ARDM] Ability '"..tostring(state.sAbilityLevelUpList[1]).."' not found on "..state.botName..", rebuilding skill list (abilities: "..#abilityList..", talents: "..#talentList..")")
						state.sAbilityLevelUpList = J.Utils.CombineTablesUnique(talentList, abilityList)
						return
					else
						print("[ARDM] Abilities not ready for "..state.botName.." ("..#abilityList.."), waiting")
						return
					end
				end
			end

			local chosenIdx, chosenName = J.Skill.SelectNextUpgradableSkill(
				state.bot, state.botName, botLevel, state.sAbilityLevelUpList)
			if chosenIdx ~= nil and chosenName ~= nil then
				state.bot:ActionImmediate_LevelAbility(chosenName)
				table.remove(state.sAbilityLevelUpList, chosenIdx)
			else
				local attrAb = state.bot:GetAbilityByName('special_bonus_attributes')
				if attrAb ~= nil and (attrAb.IsHidden == nil or not attrAb:IsHidden())
					and (attrAb.GetHeroLevelRequiredToUpgrade == nil or botLevel >= attrAb:GetHeroLevelRequiredToUpgrade())
					and (attrAb.CanAbilityBeUpgraded == nil or attrAb:CanAbilityBeUpgraded())
					and ((attrAb.GetMaxLevel == nil or attrAb:GetMaxLevel() <= 0) or attrAb:GetLevel() < attrAb:GetMaxLevel())
				then
					state.bot:ActionImmediate_LevelAbility('special_bonus_attributes')
				end
			end
		end

		if botLevel >= 26 and botLevel <= 30 and state.bot:GetAbilityPoints() >= 1 and #state.sAbilityLevelUpList <= 3 then
			state.sAbilityLevelUpList = J.Skill.SyncSkillListToHeroState(
				state.bot,
				J.Utils.CombineTablesUnique(J.Skill.GetTalentList( state.bot ), J.Skill.GetAbilityList( state.bot )))
		end

		-- Fallback: if skill list is empty at any level with unspent points, rebuild from remaining learnable skills/talents
		if #state.sAbilityLevelUpList == 0 and state.bot:GetAbilityPoints() > 0 then
			state.sAbilityLevelUpList = J.Skill.SyncSkillListToHeroState(
				state.bot,
				J.Utils.CombineTablesUnique(J.Skill.GetTalentList(state.bot), J.Skill.GetAbilityList(state.bot)))
		end
	end

	return {
		ReloadBotBuild = ReloadBotBuild,
		RefreshBotHandle = RefreshBotHandle,
		AbilityLevelUpComplement = AbilityLevelUpComplement,
	}
end

return M
