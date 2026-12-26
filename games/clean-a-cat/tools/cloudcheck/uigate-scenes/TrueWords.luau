--!nocheck
-- TrueWords (issue 4398, switch trueWords): the lines that say a thing's real name, each drawn where a player reads it:
-- the "Free pet" tab, the Royal Crate's "Daily days 1 and 6", Starcoat's stand in the Index, the pass stars on the
-- CatPass sales page (and on the page passPitch draws in its place) and Suds's first upgrade card. A scene fails when its line is not on screen.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")

local function on(...)
	h.flag("trueWords", true)
	for _, key in { ... } do
		h.flag(key, true)
	end
end

local function seen(line)
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			(piece:IsA("TextLabel") or piece:IsA("TextButton"))
			and piece.Visible
			and string.find(piece.Text, line, 1, true)
		then
			return
		end
	end
	error(`trueWords: "{line}" is not on screen`, 0)
end

-- The Shop's CatPass tab: the page passPitch draws, or the sales page it replaced (issue 4705). h.flag cannot turn off a
-- switch dev's state pins.
local function passTab(pitch)
	on("catPass", "catPassPaid", "passBanner", "passSales", "passOpenFast", "shopLook")
	on("pawLess")
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passPitch", pitch)
	h.storeTabsState(false)
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = 640,
		level = 6,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = false,
		paidOn = true,
	}, 199, true)
	h.UI.setStore({}, nil, true, 199, 25, nil)
	h.UI.open("Shop")
	h.UIShim.advance(2)
	h.UIShim.require(CLIENT .. "UI.ShopWindow").showTab("CatPass")
	h.UIShim.advance(1)
end

return {
	scenes = {
		{
			"TrueWordsFreePet",
			function()
				on("giftStand", "pets", "freeRewards", "groupVerify", "giftCrate", "freePetCard")
				on(
					"windowTabs",
					"windowTabRow",
					"tabWords",
					"playGifts",
					"playGiftBoard",
					"windowFit"
				)
				h.UI.setGift({
					lit = true,
					favourite = false,
					group = false,
					claimed = false,
					stage = 1,
					free = {
						likeAsked = false,
						likeIn = 0,
						likeClaimed = false,
						played = 600,
						playClaimed = false,
					},
					verify = "",
					coinsPaid = false,
				})
				h.UI.open("Gift")
				h.UIShim.advance(0.5)
				seen("Gift Crate")
			end,
		},
		{
			"TrueWordsShelf",
			function()
				on("pets", "crateWindow", "crateMenu", "crateShelf", "crateTypes", "crateKinds")
				on("checkinPlus", "checkinBest", "checkinNoSkip")
				h.UI.setCrateShelf(CrateShelfRules.cards({
					counts = {},
					owned = {},
					canBuy = false,
					types = true,
					kinds = true,
					isOn = LiveFlags.isOn,
				}))
				h.UI.open("CrateShelf")
				h.UIShim.advance(0.5)
				seen("Daily and gifts")
				seen("Daily day")
			end,
		},
		{
			"TrueWordsIndex",
			function()
				on(
					"catIndexWindow",
					"indexTabs",
					"indexOneList",
					"indexLegend",
					"indexQuick",
					"pets"
				)
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Pets", nil, "Starcoat")
				h.UIShim.advance(0.5)
				seen("Free Pet stand in town")
			end,
		},
		{
			"TrueWordsPassSales",
			function()
				passTab(false)
				seen("every 100 pass stars fill a level")
			end,
		},
		{
			"TrueWordsPassPitch",
			function()
				passTab(true)
				seen("Quests and washed cats give pass stars, and 100 fill a level.")
			end,
		},
		{
			"TrueWordsBubble",
			function()
				h.hud(true)
				on("sudsBubble", "contextAsks", "bubbleTitle", "sudsQuickTip")
				h.UI.setWashStage(nil)
				h.UI.showBubble(BubbleRules.pick({ build = true }, {}, LiveFlags.isOn))
				h.UIShim.advance(0.5)
				seen("Pick one in the Build menu.")
			end,
		},
	},
}
