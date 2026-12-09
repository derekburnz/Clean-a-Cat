--!nocheck
-- PassBoostPins: issues 2315, 2358 and 2403.
--   CatPassInfo       (catPassInfo) the CatPass with the row that says what it is, "Ends in 23 days" and the paid
--                     track's crown, at every size; CatPassInfoLate: the last day, the paid track bought, level 30 in
--                     view with the season pet's face
--   CoinBoostQuick    (coinBoostButton) the quick menu with the coin boost button last: 2x Coins and its price
--   TownMapAllPins    every stand up (their switches on) with the group stand's pin in the sixth gap; TownMapGiftPick:
--                     its small card with Go
local h = ...

local function catPassState(points, owned, paidOn, daysLeft)
	return {
		season = 1,
		daysLeft = daysLeft,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = if owned then { ["1"] = true, ["2"] = true } else {},
		owned = owned,
		paidOn = paidOn,
	}
end

local STANDS = {
	"townBoards",
	"townStall",
	"eventBooth",
	"codeStall",
	"streetBoard",
	"feedbackMailbox",
	"feedback",
	"groupStand",
	"giftStand",
}

local function townMap(pick)
	h.flag("townRing", true)
	h.flag("townMap", true)
	for _, key in STANDS do
		h.flag(key, true)
	end
	h.allButtons(true)
	game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
	h.UI.setTownSpas({
		{ slot = 1, userId = 1, own = false },
		{ slot = 2, userId = 2, own = false },
		{ slot = 3, userId = 3, own = true },
		{ slot = 4, userId = 4, own = false },
		{ slot = 5, userId = nil, own = false },
		{ slot = 6, userId = 6, own = false },
	})
	h.UI.setTownNew("Gift", true)
	h.UI.setTownCarrying(false)
	h.UI.open("TownMap")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownMapCard").pick(pick)
end

return {
	scenes = {
		{
			"CatPassInfo",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("passLayout", true)
				h.flag("catPassInfo", true)
				h.UI.setCatPass(catPassState(340, false, true, 23), 199, true)
				h.UI.open("CatPass")
			end,
		},
		{
			"CatPassInfoLate",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("passLayout", true)
				h.flag("catPassInfo", true)
				h.UI.setCatPass(catPassState(2990, true, true, 1), nil, true)
				h.UI.open("CatPass")
			end,
		},
		{
			"CoinBoostQuick",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudPolish", true)
				h.flag("coinBoostButton", true)
				h.flag("playGifts", true)
				local side =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				side.setOffered("PlayGifts", true)
				h.UI.setCoinBoost({
					key = "DoubleCoins",
					icon = "ShopCoins2x",
					price = 10,
					caption = "10 Robux",
					says = "2x Coins for 10 Robux: see it in the Shop",
				})
			end,
		},
		{
			"TownMapAllPins",
			function()
				townMap(nil)
			end,
		},
		{
			"TownMapGiftPick",
			function()
				townMap("Gift")
			end,
		},
	},
	close = function()
		h.UI.setCoinBoost(nil)
		h.UI.setTownNew("Gift", false)
	end,
}
