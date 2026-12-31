local Defend = require( GetScriptDirectory()..'/FunLib/aba_defend')

local bot = GetBot()
local botName = bot:GetUnitName()

if not bot:IsHero() or not string.find(botName, "hero") or bot:IsIllusion() then
	return
end

function GetDesire() if not bot:IsAlive() or bot:IsInvulnerable() then return BOT_MODE_DESIRE_NONE end; return Defend.GetDefendDesire(bot, LANE_MID) end
function Think() Defend.DefendThink(bot, LANE_MID) end
