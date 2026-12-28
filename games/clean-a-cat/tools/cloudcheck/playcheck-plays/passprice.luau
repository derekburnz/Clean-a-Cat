--!nocheck
-- passprice (issue 5028, switch catPassPaid): a player joins a fresh server before it has read the prices from Roblox.
-- The CatPass goes out without a sale then, and must go out again as soon as the price is there, not up to a minute
-- later with the pass's own round.
local Play = {
	issue = 5028,
	about = "the CatPass price in a server that has just started",
	seconds = 5,
	selftest = {
		{
			off = { "catPassPaid" },
			want = { "the paid track is not on sale once its price is read" },
		},
	},
}

local held = true -- Roblox has not answered yet

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
	local methods = UIShim.world.internals.methods
	local answer = methods.GetProductInfoAsync
	methods.GetProductInfoAsync = function(...)
		while held do
			task.wait(0.1)
		end
		return answer(...)
	end
end

function Play.run()
	local CatPassRules, ChristmasRules = shared("CatPassRules"), shared("ChristmasRules")
	local Products = shared("Products")
	local season = CatPassRules.SEASONS[1]
	WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, season.startsAt + 3600 - os.time())
	local bot = join("Early", 1361)
	local state
	Server.onEvent[bot.player] = function(event, ...)
		if event == CatPassRules.STATE_REMOTE then
			state = ...
		end
	end
	bot:up("ReportStep", "shop", "opened")
	if RS:GetAttribute(Products.PRICE_PREFIX .. season.product) ~= nil then
		fail("the price was read before Roblox answered")
	end
	held = false
	task.wait(3) -- the products are asked for one after another
	if RS:GetAttribute(Products.PRICE_PREFIX .. season.product) == nil then
		fail("the price was never read")
	end
	if state == nil or state.paidOn ~= true then
		fail("the paid track is not on sale once its price is read", state and state.paidOn)
	end
	count("joins")
	bot:leave()
	WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
	atLeast("joins", 1)
end

return Play
