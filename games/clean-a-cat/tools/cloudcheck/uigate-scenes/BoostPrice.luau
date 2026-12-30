--!nocheck
-- BoostPrice: issue 4212.
--   BoostPriceTag   (boostPrice) the quick menu with the coin boost button last and its price on a green price tag,
--                   clear of the word beside it at every size; on a phone the tile stands at the right (phoneMenu)
--   BoostPriceBelow (boostPriceBelow, issue 4579; Derek 2026-12-25: "the 2x Robux pack has the 5 Robux right over the
--                   2x, so you can't even see it") beside the coins: fails when the price comes over the coin or its "x2",
--                   or onto the goal card
local h = ...

local function below()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"phoneMenu",
			"coinBoostButton",
			"boostPrice",
			"boostBeside",
			"boostPriceBelow",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(411)
	h.UI.setCoinBoost({
		key = "DoubleCoins",
		icon = "ShopCoins2x",
		price = 5,
		caption = "5 Robux",
		says = "2x Coins for 5 Robux",
	})
	h.UIShim.advance(1)
	local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
	local button = h.UIShim.require(HUD .. "SideButtons").find("CoinBoost")
	local tag = button.Caption
	local top, bottom = tag.AbsolutePosition.Y, tag.AbsolutePosition.Y + tag.AbsoluteSize.Y
	for _, piece in button.IconBox:GetDescendants() do
		-- the pictures and the word; an empty holder covers nothing (offerSmall, issue 5134)
		if piece:IsA("ImageLabel") or piece:IsA("TextLabel") then
			local ends = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
			if ends > top + 0.5 then -- less than a pixel is rounding
				error(
					string.format(
						"boostPriceBelow: the price is %.1f px over %s",
						ends - top,
						piece.Name
					)
				)
			end
		end
	end
	local card = h.UIShim.require(HUD .. "QuestTracker").box()
	if card and card.AbsolutePosition.Y < bottom + 3 then
		error(
			string.format(
				"boostPriceBelow: the price ends %.1f px above the goal card",
				card.AbsolutePosition.Y - bottom
			)
		)
	end
end

return {
	scenes = {
		{ "BoostPriceBelow", below },
		{
			"BoostPriceTag",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudPolish", true)
				h.flag("coinBoostButton", true)
				h.flag("boostPrice", true)
				h.UI.setCoinBoost({
					key = "DoubleCoins",
					icon = "ShopCoins2x",
					price = 5,
					caption = "5 Robux",
					says = "2x Coins for 5 Robux",
				})
			end,
		},
	},
	close = function()
		h.UI.setCoinBoost(nil)
	end,
}
