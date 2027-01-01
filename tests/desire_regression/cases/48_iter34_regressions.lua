-- Suite 48: Iter-34 regressions
-- Covers:
--  1. Mid-game buyback reserve guard: a single chipped T3 tower (e.g. 31% HP while all 3 T3s still stand)
--     or a core below 16.5k NW / before 40m MUST NOT trigger buyback hoarding and freeze core item purchases.

Test({
	id = "R34-NO-MIDGAME-BUYBACK-FREEZE-ON-SINGLE-CHIPPED-T3",
	name = "R34: A single 31%-HP chipped T3 at 37m (all 3 T3s alive) with 13k-NW cores MUST NOT freeze component purchases for buyback",
	source = "R34 / purchase/shop_execution.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 37 * 60, activeBotIdx = 1,
		allies = { { pid = 0, pos = 1, level = 19, nw = 13200, hpPct = 1.0, loc = Vector(-2000, -2000, 128) } },
		enemies = { { pid = 5, pos = 1, level = 20, nw = 15000, loc = Vector(3000, 3000, 128) } },
	})
	local bot = w.allies[1]
	bot._gold = 2400
	bot.GetGold = function() return bot._gold end
	bot.GetBuybackCooldown = function() return 0 end
	bot.GetBuybackCost = function() return 1300 end
	bot.DistanceFromFountain = function() return 3500 end
	bot.DistanceFromSecretShop = function() return 3500 end
	bot.SetNextItemPurchaseValue = function() end
	bot.SecretShop = false
	bot.hasBuyShard = true
	local bought = {}
	bot.ActionImmediate_PurchaseItem = function(_, nm)
		bought[#bought + 1] = nm
		return PURCHASE_ITEM_SUCCESS
	end

	local origCost = _G.GetItemCost
	local origSecret = _G.IsItemPurchasedFromSecretShop
	local origGetTower = _G.GetTower
	local costs = { comp_hammer = 1600, scroll_recipe = 1450, major_core_target = 4050 }
	_G.GetItemCost = function(n) return costs[n] or origCost(n) end
	_G.IsItemPurchasedFromSecretShop = function() return false end
	-- Top T2 fallen, Top T3 chipped to 31% HP, Mid/Bot T3s and both T4s at 100% HP
	_G.GetTower = function(tm, slot)
		if tm == TEAM_RADIANT and slot == 1 then
			return nil
		elseif tm == TEAM_RADIANT and slot == 2 then
			return { IsAlive = function() return true end, GetHealth = function() return 775 end, GetMaxHealth = function() return 2500 end }
		end
		return { IsAlive = function() return true end, GetHealth = function() return 2500 end, GetMaxHealth = function() return 2500 end }
	end

	local ShopExec = require("FunLib/purchase/shop_execution")
	local solver = {
		PopIfNoLongerNeeded = function(b) return b.currBuyingBasicItemList[#b.currBuyingBasicItemList] end,
		AntiSpamPurchase = function() return false end,
		StillNeeds = function() return true end,
		ComputeTargetPeakExtraSlots = function() return 1 end,
		IsOutfitConsumable = function() return false end,
		ClearCurrBuyingBasicItemList = function(b)
			b.currBuyingBasicItem = nil
			b.currBuyingBasicItemList[#b.currBuyingBasicItemList] = nil
		end,
	}

	bot.currBuyingItemInPurchaseList = "major_core_target"
	bot.currBuyingBasicItemList = { "scroll_recipe", "comp_hammer" }
	bot.currBuyingBasicItem = "comp_hammer"
	local st = { botName = bot:GetUnitName(), itemCost = 1600, botWorth = 13200, t3AlreadyDamaged = false, t4AlreadyDamaged = false, t3Check = -90 }

	ShopExec.GeneralPurchase(bot, st, solver, {})
	_G.GetItemCost = origCost
	_G.IsItemPurchasedFromSecretShop = origSecret
	_G.GetTower = origGetTower

	AssertEq(bought[1], "comp_hammer", "Core at 37m (13.2k NW) with only 1 chipped 31% T3 must immediately buy 1600g component instead of hoarding buyback")
end)

Test({
	id = "R34-NO-LATE-TORMENTOR-AFTER-BASE-WIPE-WITH-ROSHAN-ALIVE",
	name = "R34: At 62m after wiping 4 enemies at own HG while Roshan is alive, soft Tormentor MUST NOT hijack the squad 14,000u to a corner",
	source = "R34 / strategy/tormentor_decision.lua",
}, function()
	local w = BuildWorld({
		myTeam = TEAM_RADIANT, time = 62 * 60 + 40, activeBotIdx = 1,
		allies = {
			{ pid = 0, pos = 1, level = 27, nw = 22000, hpPct = 1.0, loc = Vector(-6100, -5800, 128) },
			{ pid = 1, pos = 2, level = 29, nw = 30000, hpPct = 1.0, loc = Vector(-6000, -5600, 128) },
			{ pid = 2, pos = 3, level = 26, nw = 18000, hpPct = 1.0, loc = Vector(-5900, -5700, 128) },
			{ pid = 3, pos = 4, level = 25, nw = 13000, hpPct = 1.0, loc = Vector(-6200, -5900, 128) },
			{ pid = 4, pos = 5, level = 26, nw = 15000, hpPct = 1.0, loc = Vector(-6050, -5750, 128) },
		},
		enemies = {
			{ pid = 5, pos = 1, level = 27, nw = 25000, alive = false, respawn = 75, loc = Vector(-4500, -4200, 128) },
			{ pid = 6, pos = 2, level = 29, nw = 29000, alive = false, respawn = 80, loc = Vector(-4400, -4100, 128) },
			{ pid = 7, pos = 3, level = 25, nw = 18000, alive = false, respawn = 65, loc = Vector(-4300, -4000, 128) },
			{ pid = 8, pos = 4, level = 28, nw = 31000, alive = false, respawn = 70, loc = Vector(-4200, -3900, 128) },
			{ pid = 9, pos = 5, level = 25, nw = 15000, alive = true,  loc = Vector(5000, 5000, 128) },
		},
	})
	w.State.tormentorDriverLastTick = WORLD.time
	w.State.tormentorKilledCount = 1
	w.State.tormentorLastKillTime = 24 * 60
	w.State.tormentorLockActive = false
	w.Strategy.UpdateTracker()
	local lock = w.Strategy.GetTormentorLockLevel()
	AssertEq(lock, "none", "62m soft Tormentor after wiping 4 enemies at own HG with Roshan alive must return 'none'")
end)
