--!nocheck
-- OfferSmall (issue 5134, switch offerSmall; Derek 2026-12-29: "the starter pack is too in the middle of screen and to
-- big on mobile and prob all devices" and "the gap between the 2x couns and the cost 5robux showing is too big"). Each
-- scene fails (a script error, which the gate counts) when the pack's pile is over WIDE of the screen's width or HIGH of
-- its height (TITLED with the pack's name over it, starterTitle), starts left of LEFT of the width, covers the 2x money, when
-- a tap on its middle would open the window and not buy, or when the 2x money's price is over its "x2" or
-- more than GAP of the picture's side under it.
--   OfferSmallHud    the pile and the 2x money, with the widest count of coins
--   OfferSmallThree  the same with 3x for 39 Robux
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local WIDE, HIGH, TITLED, LEFT, GAP = 0.105, 0.2, 0.26, 0.53, 0.06

local function show(boost)
	h.allButtons(true)
	for _, name in
		{
			"hudTidy",
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"topRightClear",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterStay",
			"starterPlain",
			"starterTile",
			"starterTriple",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"phoneMenu",
			"petsLeft",
			"inviteTop",
			"oneInvite",
			"coinBoostButton",
			"boostPrice",
			"boostPriceBelow",
			"boostBeside",
			"offerBeside",
			"starterTwenty",
			"starterStack",
			"offerSmall",
			"coinsBare",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(999999)
	h.UI.setCoinBoost(boost)
	h.UI.setSideNote("Starter", "19:35")
	h.UIShim.advance(3)

	local card = h.UIShim.require(HUD .. "StarterStack").card()
	local button = h.UIShim.require(HUD .. "SideButtons").find("CoinBoost")
	if card == nil or button == nil then
		error("offerSmall: the pile or the 2x money is not on screen")
	end
	local screen = workspace.CurrentCamera.ViewportSize
	local at, size = card.AbsolutePosition, card.AbsoluteSize
	local title = card:FindFirstChild("PackName", true)
	local high = if title and title.Visible then TITLED else HIGH
	if size.X > WIDE * screen.X or size.Y > high * screen.Y or at.X < LEFT * screen.X then
		error(
			string.format(
				"offerSmall: the pile is %.0f x %.0f at %.0f on a %.0f x %.0f screen",
				size.X,
				size.Y,
				at.X,
				screen.X,
				screen.Y
			)
		)
	end
	local pile, info = card:FindFirstChild("Pile", true), card:FindFirstChild("Info")
	local middle = pile.AbsolutePosition + pile.AbsoluteSize / 2
	local low = info.AbsolutePosition.Y + info.AbsoluteSize.Y
	if middle.X > info.AbsolutePosition.X and middle.Y < low - 1 then
		error(
			string.format(
				'offerSmall: a tap on the pile\'s middle hits the "i" (%.0f, %.0f)',
				middle.Y,
				low
			)
		)
	end
	local other = button.AbsolutePosition
	if at.X + size.X > other.X and at.Y < other.Y + button.AbsoluteSize.Y and at.X < other.X then
		error("offerSmall: the pile is over the 2x money")
	end
	local word, picture = button.IconBox:FindFirstChild("Word", true), button.IconBox.AbsoluteSize.Y
	local gap = button.Caption.AbsolutePosition.Y - (word.AbsolutePosition.Y + word.AbsoluteSize.Y)
	if gap < -0.5 or gap > GAP * picture then
		error(string.format("offerSmall: the price starts %.1f px under the x2", gap))
	end
end

return {
	scenes = {
		{
			"OfferSmallHud",
			function()
				show({
					key = "DoubleCoins",
					icon = "ShopCoins2x",
					price = 5,
					caption = "5 Robux",
					says = "2x Coins for 5 Robux",
				})
			end,
		},
		{
			"OfferSmallThree",
			function()
				show({
					key = "TripleCoins",
					icon = "ShopCoins3x",
					price = 39,
					caption = "39 Robux",
					says = "3x Coins for 39 Robux",
				})
			end,
		},
	},
	close = function()
		h.UI.setSideNote("Starter", nil)
		h.UI.setCoinBoost(nil)
		h.flag("offerSmall", false)
		h.flag("coinsBare", false)
		h.flag("starterStack", false)
		local side = h.UIShim.require(HUD .. "SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
