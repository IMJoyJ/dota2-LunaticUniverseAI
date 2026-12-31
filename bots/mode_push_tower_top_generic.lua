local Push = require( GetScriptDirectory()..'/FunLib/aba_push')
local bot = GetBot()
local botName = bot:GetUnitName()
if bot == nil or not bot:IsHero() or not string.find(botName, "hero") or bot:IsIllusion() then return end
if bot.PushLaneDesire == nil then bot.PushLaneDesire = {0, 0, 0} end

function GetDesire()
    if not bot:IsAlive() or bot:IsInvulnerable() then return BOT_MODE_DESIRE_NONE end
    bot.PushLaneDesire[LANE_TOP] = Push.GetPushDesire(bot, LANE_TOP)
    return bot.PushLaneDesire[LANE_TOP]
end
function Think() Push.PushThink(bot, LANE_TOP) end
