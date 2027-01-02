-- Chat replies, buyback evaluation, and glyph usage.
local J = require( GetScriptDirectory()..'/FunLib/jmz_func' )
local Localization = require( GetScriptDirectory()..'/FunLib/localization' )
local Strategy = require( GetScriptDirectory()..'/FunLib/aba_strategy' )
local GAMEMODE_TURBO = GAMEMODE_TURBO or 23

local M = {}

function M.Register( X, state )
	function X.GetNumEnemyNearby( building )

		local nearbynum = 0
		for i, id in pairs( GetTeamPlayers( GetOpposingTeam() ) )
		do
			if IsHeroAlive( id )
			then
				local info = GetHeroLastSeenInfo( id )
				if info ~= nil
				then
					local dInfo = info[1]
					if dInfo ~= nil
						and GetUnitToLocationDistance( building, dInfo.location ) <= 3000
						and dInfo.time_since_seen < 1.0
					then
						nearbynum = nearbynum + 1
					end
				end
			end
		end

		return nearbynum

	end

	function X.GetRemainingRespawnTime()

		if state.fDeathTime == 0
		then
			return 0
		else
			return state.bot:GetRespawnTime() - ( DotaTime() - state.fDeathTime )
		end

	end

	local AURA_CHAT_PATTERNS = {
		{ key = 'mek',     patterns = { 'greaves', 'mekansm', 'mek ', '大鞋', '梅肯', '卫士胫甲', 'гривсы', 'меку', 'ガーディアン', 'メカンズム' } },
		{ key = 'pipe',    patterns = { 'pipe', '笛子', '洞察烟斗', 'пайп', 'パイプ' } },
		{ key = 'vlad',    patterns = { 'vladmir', 'vlads', '祭品', '吸血光环', 'владимир', 'ヴラドミア' } },
		{ key = 'crimson', patterns = { 'crimson', '赤红甲', 'кримсон', 'クリムゾン' } },
		{ key = 'assault', patterns = { 'assault', 'cuirass', '强袭', 'кирасу', 'アサルト' } },
		{ key = 'shiva',   patterns = { 'shiva', '希瓦', '冰甲', 'шиву', 'шива', 'シヴァ' } },
	}

	local function ParseTeamAuraChatClaim(tChat)
		if tChat == nil or not tChat.team_only or tChat.string == nil or tChat.player_id == nil then return end
		if not J.Role.IsAllyMemberID(tChat.player_id) then return end
		local low = string.lower(tostring(tChat.string))
		-- Ignore explicit negation ("不出笛子" / "no pipe" / "don't buy")
		if string.find(low, '不出', 1, true) or string.find(low, "don't", 1, true) or string.find(low, 'no ', 1, true) then
			return
		end
		_G.__TEAM_AURA_CHAT_CLAIMS = _G.__TEAM_AURA_CHAT_CLAIMS or {}
		for _, entry in ipairs(AURA_CHAT_PATTERNS) do
			for _, pat in ipairs(entry.patterns) do
				if string.find(low, pat, 1, true) then
					if _G.__TEAM_AURA_CHAT_CLAIMS[entry.key] == nil or not IsPlayerBot(tChat.player_id) then
						_G.__TEAM_AURA_CHAT_CLAIMS[entry.key] = tChat.player_id
					end
					break
				end
			end
		end
	end

	local function MaybeAnnouncePlannedAura()
		if state._announcedAuraDone or DotaTime() < 8 or DotaTime() > 40 then return end
		local pos = J.GetPosition(state.bot) or 3
		if DotaTime() < (8 + pos * 2.5) then return end
		state._announcedAuraDone = true
		-- Only announce in team chat when a human ally is present (keeps pure-bot matches quiet)
		local hasHumanAlly = false
		for _, pid in ipairs(GetTeamPlayers(GetTeam()) or {}) do
			if not IsPlayerBot(pid) then hasHumanAlly = true; break end
		end
		if not hasHumanAlly then return end
		local list = state.bot.purchaseListInReverseOrder
		if type(list) ~= 'table' or #list == 0 then return end
		local auraKeys = {
			item_guardian_greaves = { key = 'mek',     loc = 'aura_mek' },
			item_mekansm          = { key = 'mek',     loc = 'aura_mek' },
			item_pipe             = { key = 'pipe',    loc = 'aura_pipe' },
			item_vladmir          = { key = 'vlad',    loc = 'aura_vlad' },
			item_crimson_guard    = { key = 'crimson', loc = 'aura_crimson' },
			item_assault          = { key = 'assault', loc = 'aura_assault' },
			item_shivas_guard     = { key = 'shiva',   loc = 'aura_shiva' },
			item_spirit_vessel    = { key = 'vessel',  loc = 'aura_vessel' },
			item_essence_distiller = { key = 'vessel', loc = 'aura_vessel' },
		}
		local claims = _G.__TEAM_AURA_CHAT_CLAIMS or {}
		local planned = {}
		local seen = {}
		for _, itName in ipairs(list) do
			local info = auraKeys[itName]
			if info ~= nil and not seen[info.key] and (claims[info.key] == nil or claims[info.key] == state.bot:GetPlayerID()) then
				seen[info.key] = true
				planned[#planned + 1] = Localization.Get(info.loc) or itName
				_G.__TEAM_AURA_CHAT_CLAIMS = _G.__TEAM_AURA_CHAT_CLAIMS or {}
				_G.__TEAM_AURA_CHAT_CLAIMS[info.key] = state.bot:GetPlayerID()
			end
		end
		if #planned > 0 then
			local fmt = Localization.Get('say_plan_aura')
			if fmt then
				local sep = Localization.Get('list_sep') or ', '
				local ok, msg = pcall(string.format, fmt, table.concat(planned, sep))
				state.bot:ActionImmediate_Chat(ok and msg or fmt, false)
			end
		end
	end

	function X.SetTalkMessage()

		local nBotID = state.bot:GetPlayerID()
		local nCurrentGold = state.bot:GetGold()
		local nCurrentKills = GetHeroKills( nBotID )
		local nCurrentDeaths = GetHeroDeaths( nBotID )
		local nRate = GetGameMode() == GAMEMODE_TURBO and 2.0 or 1.0

		-- Install one unified chat callback per bot VM: every bot parses allied aura claims
		-- (so humans saying "我出笛子 / I'll buy pipe" or bots calling auras dedup cleanly across VMs),
		-- while only GetReplyMemberID() handles general human banter replies!
		if not state.bInstallChatCallbackDone and GetGameState() == GAME_STATE_GAME_IN_PROGRESS then
			state.bInstallChatCallbackDone = true
			InstallChatCallback( function( tChat )
				ParseTeamAuraChatClaim( tChat )
				if nBotID == J.Role.GetReplyMemberID() and state.nReplyHumanCount <= state.nMaxReplyCount then
					X.SetReplyHumanTime( tChat )
				end
			end )
		end

		MaybeAnnouncePlannedAura()

		--回复玩家的对话
		if nBotID == J.Role.GetReplyMemberID()
			and state.nReplyHumanCount <= state.nMaxReplyCount
		then
			if state.sHumanString ~= nil
				and state.nReplyHumanTime ~= nil
				and DotaTime() > state.nReplyHumanTime + state.nTalkDelay
			then
				local chatString = J.Chat.GetReplyString( state.sHumanString, state.bAllChat )
				if chatString ~= nil
				then
					if state.nReplyHumanCount == state.nMaxReplyCount
					then chatString = J.Chat.GetStopReplyString() end

					state.bot:ActionImmediate_Chat( chatString, state.bAllChat )

					state.nReplyHumanCount = state.nReplyHumanCount + 1
					state.nTalkDelay = RandomInt( 6, 30 )/10
					if state.nTalkDelay > 2.0 then state.nTalkDelay = RandomInt( 6, 30 )/10 end
				end
				state.sHumanString = nil
				state.nReplyHumanTime = nil
			end
		end

		if J.Customize.Allow_Trash_Talk then
			--一血
			if DotaTime() < 600
				and state.bot:IsAlive()
				and nCurrentKills > state.nLastKillCount
				and J.GetNumOfTeamTotalKills( false ) == 1
				and J.GetNumOfTeamTotalKills( true ) == 0
				and RandomInt( 1, 9 ) > 4
			then
				local sTauntMark = Localization.Get('got_first_blood')[RandomInt( 1, #Localization.Get('got_first_blood') )]
				state.bot:ActionImmediate_Chat( sTauntMark, true )
			end

			--发问号
			if state.bot:IsAlive()
				and nCurrentGold > state.nLastGold + 300 * nRate
				and nCurrentKills > state.nLastKillCount
			then
				local sTauntMark = "?"
				if J.Customize.Trash_Talk_Level and J.Customize.Trash_Talk_Level >= 2 then
					if RandomInt( 1, 9 ) > 7 then sTauntMark = Localization.Get('got_a_kill')[RandomInt( 1, #Localization.Get('got_a_kill') )] end
					if nCurrentGold > state.nLastGold + 800 * nRate and RandomInt( 1, 9 ) > 4 then sTauntMark = Localization.Get('got_big_kill')[RandomInt( 1, #Localization.Get('got_big_kill') )] end
					if nCurrentGold > state.nLastGold + 1000 * nRate and RandomInt( 1, 9 ) > 3 then sTauntMark = Localization.Get('got_big_kill_2')[RandomInt( 1, #Localization.Get('got_big_kill_2') )] end
					if nCurrentGold > state.nLastGold + 1500 * nRate then sTauntMark = Localization.Get('got_big_kill_3')[RandomInt( 1, #Localization.Get('got_big_kill_3') )] end
				end
				if RandomInt( 1, 9 ) > 4 then state.bot:ActionImmediate_Chat( sTauntMark, true ) end
			end

			--发省略号
			if not state.bot:IsAlive()
			then
				if state.nContinueKillCount >= 8
					and state.nDeathReplyTime == -999
				then
					state.nDeathReplyTime = DotaTime()
					state.nContinueKillCount = 0
				end

				if state.nDeathReplyTime ~= -999
					and state.nDeathReplyTime < DotaTime() - state.nTalkDelay
				then
					state.bot:ActionImmediate_Chat( Localization.Get('kill_streak_ended')[RandomInt( 1, #Localization.Get('kill_streak_ended'))], true )
					state.nDeathReplyTime = -999
					state.nTalkDelay = RandomInt( 36, 49 )/10
				end
			end

			--发"jidi, xiayiba"
			if nCurrentKills == 0
				and nCurrentDeaths >= state.nJiDiCount
				and J.Role.NotSayJiDi()
			then
				state.bot:ActionImmediate_Chat( Localization.Get('say_end')[RandomInt( 1, #Localization.Get('say_end'))], true )
				J.Role['sayJiDi'] = true
			end
		end

		--计算连杀数量
		if state.nLastDeathCount == nCurrentDeaths
		then
			if nCurrentKills >= state.nLastKillCount + 1
			then
				state.nContinueKillCount = state.nContinueKillCount + 1
			end
		else
			state.nContinueKillCount = 0
		end

		state.nLastKillCount = GetHeroKills( nBotID )
		state.nLastDeathCount = GetHeroDeaths( nBotID )
		state.nLastGold = state.bot:GetGold()

	end


	function X.SetReplyHumanTime( tChat )

		local sChatString = tChat.string
		local nChatID = tChat.player_id

		if string.find(sChatString, "!sp") or string.find(sChatString, "!speak") then
			local action, target = J.Utils.TrimString(sChatString):match("^(%S+)%s+(.*)$")
			print("Set to speak: ".. target)
			J.Customize.Localization = target
			return
		end

		if sChatString ~= "-都来守家" or J.Role.IsAllyMemberID( nChatID )
		then
			J.Role.SetLastChatString( sChatString )
		end
			
		if not IsPlayerBot( nChatID )
			and ( tChat.team_only or J.Role.IsEnemyMemberID( nChatID ) )
		then
			state.sHumanString = sChatString
			state.nReplyHumanTime = DotaTime()
			state.bAllChat = not tChat.team_only
		end


	end


	local function BuybackUsageComplement()
		if J.IsMeepoClone(state.bot) then return end

		X.SetTalkMessage()

		if state.bot:GetLevel() <= 15
			or state.bot:HasModifier( 'modifier_arc_warden_tempest_double' )
			or not J.Role.ShouldBuyBack()
		then
			return
		end

		if state.bot:IsAlive() and state.fDeathTime ~= 0
		then
			state.fDeathTime = 0
		end

		if not state.bot:IsAlive()
		then
			if state.fDeathTime == 0 then state.fDeathTime = DotaTime() end
		end

		if state.bot:IsAlive() then return end

		if not state.bot:HasBuyback() then return end


		local ancient = GetAncient( GetTeam() )

		local nFullRespawnTime = state.bot:GetRespawnTime()
		local nRemainingRespawnTime = X.GetRemainingRespawnTime()

		if ancient ~= nil and ancient:GetMaxHealth() > 0 and (ancient:GetHealth() / ancient:GetMaxHealth()) < 0.8 then
			local nEnemyUnitsAroundAncient = J.GetEnemiesAroundLoc(ancient:GetLocation(), 1500)
			local nAllyUnitsAroundAncient = J.GetAlliesNearLoc(ancient:GetLocation(), 1500)
			if nEnemyUnitsAroundAncient > 1 and nAllyUnitsAroundAncient == 0 and nRemainingRespawnTime > 20 then
				J.Role['lastbbtime'] = DotaTime()
				state.bot:ActionImmediate_Buyback()
				return
			end
		end

		if nFullRespawnTime < 60 then
			return
		end

		if state.bot:GetLevel() > 24
			and nRemainingRespawnTime > 80
		then
			local nTeamFightLocation = J.GetTeamFightLocation( state.bot )
			if nTeamFightLocation ~= nil then
				local bNearOwnBase = (ancient ~= nil and not ancient:IsNull()
					and GetUnitToLocationDistance( ancient, nTeamFightLocation ) <= 3400)
				local nHealthyAlliesAtFight = 0
				for _, al in ipairs( J.GetAlliesNearLoc( nTeamFightLocation, 1600 ) or {} ) do
					if al ~= state.bot and J.IsValidHero( al ) and al:IsAlive() and J.GetHP( al ) >= 0.45 then
						nHealthyAlliesAtFight = nHealthyAlliesAtFight + 1
					end
				end
				local nEnemiesAtFight = #J.GetLastSeenEnemiesNearLoc( nTeamFightLocation, 1800 )
				local bCanJoinBaseDefense = bNearOwnBase
					and ( nHealthyAlliesAtFight >= 2 or ( nHealthyAlliesAtFight + 1 >= nEnemiesAtFight and nEnemiesAtFight >= 1 ) )
				local tpJoinLoc = ( not bNearOwnBase and nHealthyAlliesAtFight >= 3 and J.GetNearbyLocationToTp ~= nil )
					and J.GetNearbyLocationToTp( nTeamFightLocation ) or nil
				local bCanTpToWinningFight = tpJoinLoc ~= nil
					and J.GetLocationToLocationDistance( tpJoinLoc, nTeamFightLocation ) <= 2200
				if bCanJoinBaseDefense or bCanTpToWinningFight then
					J.Role['lastbbtime'] = DotaTime()
					state.bot:ActionImmediate_Buyback()
					return
				end
			end
		end

		if nRemainingRespawnTime < 40
		then
			return
		end

		if ancient ~= nil
		then
			local nEnemyCount = X.GetNumEnemyNearby( ancient )
			-- Count only allies who can ACTUALLY join base defense right now (within 3800u of Ancient OR TP/BoT ready),
			-- not stranded teammates 8000u away with TP on 55s cooldown!
			local ancLoc = ancient:GetLocation()
			local directAncientAssault = (J.Utils and J.Utils.CountEnemyHeroesNear and J.Utils.CountEnemyHeroesNear(ancLoc, 1850) or 0) >= 1
			local nBaseReadyAllies = 0
			local soonRespawnAllies = 0
			for i = 1, 5 do
				local m = GetTeamMember(i)
				if m ~= nil and not m:IsNull() and m ~= state.bot then
					if m:IsAlive() then
						local dAnc = GetUnitToLocationDistance(m, ancLoc)
						local tpM = J.GetItem2(m, 'item_tpscroll')
						local bot1M = J.GetItem2(m, 'item_travel_boots')
						local bot2M = J.GetItem2(m, 'item_travel_boots_2')
						local canTpHome = (tpM ~= nil and tpM:IsFullyCastable())
							or (bot1M ~= nil and bot1M:IsFullyCastable())
							or (bot2M ~= nil and bot2M:IsFullyCastable())
						if dAnc <= 3800 or canTpHome then
							nBaseReadyAllies = nBaseReadyAllies + 1
						end
					elseif (m:GetRespawnTime() or 99) <= 10.0 then
						soonRespawnAllies = soonRespawnAllies + 1
					end
				end
			end
			local anyHGBreachOrLowT3 = false
			local ancHBB = (GetHeightLevel ~= nil) and GetHeightLevel(ancLoc) or nil
			local enemyHeroLocsBB = {}
			for _, enU in pairs(GetUnitList(UNIT_LIST_ENEMY_HEROES) or {}) do
				if J.IsValidHero(enU) and not J.IsSuspiciousIllusion(enU) then
					local eLocB = enU:GetLocation()
					if eLocB ~= nil then enemyHeroLocsBB[#enemyHeroLocsBB + 1] = eLocB end
				end
			end
			if ancHBB ~= nil then
				local onPlatEn = 0
				for _, eLocB in ipairs(enemyHeroLocsBB) do
					if GetHeightLevel(eLocB) >= ancHBB and J.GetDistance(eLocB, ancLoc) <= 3250 then
						onPlatEn = onPlatEn + 1
					end
				end
				if onPlatEn >= 2 then anyHGBreachOrLowT3 = true end
			end
			if not anyHGBreachOrLowT3 then
				local t3RaxPairs = {
					{ TOWER_TOP_3, BARRACKS_TOP_MELEE, BARRACKS_TOP_RANGED },
					{ TOWER_MID_3, BARRACKS_MID_MELEE, BARRACKS_MID_RANGED },
					{ TOWER_BOT_3, BARRACKS_BOT_MELEE, BARRACKS_BOT_RANGED },
				}
				for _, pair in ipairs(t3RaxPairs) do
					local twB = GetTower(GetTeam(), pair[1])
					local bAnchor = nil
					local damagedOrDead = false
					if twB ~= nil and not twB:IsNull() and twB:IsAlive() then
						if (twB:GetHealth() / math.max(1, twB:GetMaxHealth())) < 0.65 then
							bAnchor = twB:GetLocation()
							damagedOrDead = true
						end
					else
						-- Only treat an already-fallen T3 lane as an active HG breach if an enemy is ACTUALLY near that lane's barracks!
						local rM = GetBarracks(GetTeam(), pair[2])
						local rR = GetBarracks(GetTeam(), pair[3])
						if rM ~= nil and not rM:IsNull() and rM:IsAlive() then bAnchor = rM:GetLocation(); damagedOrDead = true
						elseif rR ~= nil and not rR:IsNull() and rR:IsAlive() then bAnchor = rR:GetLocation(); damagedOrDead = true end
					end
					if damagedOrDead and bAnchor ~= nil then
						for _, eLocB in ipairs(enemyHeroLocsBB) do
							if J.GetDistance(eLocB, bAnchor) <= 2000 then
								anyHGBreachOrLowT3 = true
								break
							end
						end
					end
					if anyHGBreachOrLowT3 then break end
				end
			end
			if not anyHGBreachOrLowT3 then
				for _, sl in ipairs({ TOWER_BASE_1, TOWER_BASE_2 }) do
					local twB = GetTower(GetTeam(), sl)
					if twB == nil or twB:IsNull() or not twB:IsAlive() or (twB:GetHealth() / math.max(1, twB:GetMaxHealth())) < 0.65 then
						for _, eLocB in ipairs(enemyHeroLocsBB) do
							if J.GetDistance(eLocB, ancLoc) <= 2600 then
								anyHGBreachOrLowT3 = true
								break
							end
						end
					end
					if anyHGBreachOrLowT3 then break end
				end
			end
			local minDefNeeded = (nEnemyCount >= 4) and 4 or math.min(3, nEnemyCount)
			local canFormRealDefense = (nBaseReadyAllies + 1 >= minDefNeeded)
				or (nBaseReadyAllies + 1 + soonRespawnAllies >= minDefNeeded and nBaseReadyAllies >= 2)
			local worthBaseBuyback = directAncientAssault or anyHGBreachOrLowT3 or nBaseReadyAllies < 3
			if nEnemyCount > 0 and nEnemyCount >= nBaseReadyAllies and worthBaseBuyback and (directAncientAssault or canFormRealDefense)
			then
				J.Role['lastbbtime'] = DotaTime()
				state.bot:ActionImmediate_Buyback()
				return
			end
		end

	end


	function X.IsTargetedByEnemy( building )

		local heroList = GetUnitList( UNIT_LIST_ENEMY_HEROES )
		for _, hero in pairs( heroList )
		do
			if J.IsValidHero(hero) then
				if ( GetUnitToUnitDistance( building, hero ) <= hero:GetAttackRange() + 200
					and hero:GetAttackTarget() == building )
				then
					return true
				end
			end
		end

		return false

	end

	local function UseGlyph()

		if GetGlyphCooldown( ) > 0
			or DotaTime() < 60
			or state.bot ~= GetTeamMember( 1 )
			or not GetTeamMember( 2 ):IsBot()
			or not GetTeamMember( 3 ):IsBot()
			or not GetTeamMember( 4 ):IsBot()
			or not GetTeamMember( 5 ):IsBot()
		then
			return
		end

		local T1 = {
			TOWER_TOP_1,
			TOWER_MID_1,
			TOWER_BOT_1,
			TOWER_TOP_2,
			TOWER_MID_2,
			TOWER_BOT_2,
			TOWER_TOP_3,
			TOWER_MID_3,
			TOWER_BOT_3,
			TOWER_BASE_1,
			TOWER_BASE_2
		}

		for _, t in pairs( T1 )
		do
			local tower = GetTower( state.team, t )
			if tower ~= nil and tower:GetHealth() > 0
				and tower:GetHealth() / tower:GetMaxHealth() < 0.36
				and tower:CanBeSeen()
				and X.IsTargetedByEnemy(tower)
				and not Strategy.IsTowerUndefendable(tower)
			then
				state.bot:ActionImmediate_Glyph( )
				return
			end
		end


		local MeleeBarrack = {
			BARRACKS_TOP_MELEE,
			BARRACKS_MID_MELEE,
			BARRACKS_BOT_MELEE
		}

		for _, b in pairs( MeleeBarrack )
		do
			local barrack = GetBarracks( state.team, b )
			if barrack ~= nil and barrack:GetHealth() > 0
				and barrack:GetHealth() / barrack:GetMaxHealth() < 0.5
				and X.IsTargetedByEnemy( barrack )
			then
				state.bot:ActionImmediate_Glyph( )
				return
			end
		end

		local Ancient = GetAncient( state.team )
		if Ancient ~= nil and Ancient:GetHealth() > 0
			and Ancient:GetHealth() / Ancient:GetMaxHealth() < 0.5
			and X.IsTargetedByEnemy( Ancient )
		then
			state.bot:ActionImmediate_Glyph( )
			return
		end

	end

	return {
		BuybackUsageComplement = BuybackUsageComplement,
		UseGlyph = UseGlyph,
	}
end

return M
