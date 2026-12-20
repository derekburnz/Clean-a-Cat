--!nocheck
-- EventClear (switch eventClear, issue 3587): the clearer Winter Bells window (end date top left, bells top right,
-- the daily gift, Snow Globe and Snow Crate as titled cards), the same with the gift taken and the crates all bought,
-- the Snow Globe window (worded Odds, pity bar card, shard shop card, with results) and its odds page.
local h = ...

local function booth(gift, bought)
	h.flag("christmasEvent", true)
	h.flag("snowCrate", true)
	h.flag("eventGacha", true)
	h.flag("eventClear", true)
	h.allButtons(true)
	h.UI.setCoins(1234567)
	h.UI.setWashStage(nil)
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local pill = BellViewRules.pill(true, true, 1240, 120, false, false)
	h.UI.setBells(pill, {
		bells = pill.text,
		gift = gift,
		rows = BellViewRules.rows({ "SantaHat" }, 1240),
		presents = {},
		snow = BellViewRules.snow(true, true, bought, 1240, "Crate", "12%"),
	})
	h.UI.open("EventBooth")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow").setGacha(true)
end

local function globe(odds)
	h.flag("christmasEvent", true)
	h.flag("eventGacha", true)
	h.flag("eventClear", true)
	h.allButtons(true)
	h.UI.setWashStage(nil)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	local featured = GachaViewRules.featured({}, 45)
	local results = {}
	for index, row in GachaViewRules.odds() do
		if index > 5 then
			break
		end
		table.insert(results, {
			id = row.id,
			icon = row.icon,
			say = row.say,
			rarity = row.rarity,
			new = index % 2 == 1,
			shards = 5,
		})
	end
	h.UI.setGacha(true, {
		bells = "1,240",
		sure = GachaViewRules.sureText(7),
		shards = "45",
		rolls = GachaViewRules.rolls(500, nil),
		featured = featured,
		results = results,
	})
	h.UI.open("SnowGlobe")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GachaWindow").showOdds(odds)
end

-- scrolls the list holding `name` so it is at the list's top, for the picture
local function scrollTo(name)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			local row = item:FindFirstChild(name, true)
			if row and row:IsA("GuiObject") then
				local y = row.AbsolutePosition.Y - item.AbsolutePosition.Y + item.CanvasPosition.Y
				item.CanvasPosition = Vector2.new(0, math.max(0, y - 8))
				return
			end
		end
	end
	error(`no row {name} in a list`)
end

return {
	scenes = {
		{
			"EventClearBooth",
			function()
				booth(true, 2)
			end,
		},
		{
			"EventClearBoothDone",
			function()
				booth(false, 4)
			end,
		},
		{
			"EventClearGlobe",
			function()
				globe(false)
			end,
		},
		{
			"EventClearShards",
			function()
				globe(false)
				scrollTo("SureRow")
			end,
		},
		{
			"EventClearOdds",
			function()
				globe(true)
			end,
		},
	},
	close = function()
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GachaWindow").showOdds(false)
		h.UI.close("SnowGlobe")
		h.UI.close("EventBooth")
		h.UIShim
			.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
			.setGacha(false)
		h.flag("eventClear", false)
		h.flag("eventGacha", false)
		h.flag("snowCrate", false)
		h.flag("christmasEvent", false)
	end,
}
