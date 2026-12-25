--!nocheck
-- CoinOfferTile (issue 3241, switch coinOfferTile; from the all menus pass, issue 3223): the held launch coin offer
-- (coinOffer) showed its card in a phone's top row, left of the coins: the top middle of the screen. Each scene fails
-- (a script error, which the gate counts) on a short screen when the offer's card still shows or anything of the
-- offer has its middle in the middle third of the screen, when the quick menu's coin button is missing, or when that
-- button comes within 8 px of the thumbstick's zone (issue 3240, thumbClear); on a taller screen when the card is
-- gone. CoinOfferTileTap fails when a tap on the button asks for a purchase or does not ask for the Shop on the pass.
local h = ...

local OFFER =
	{ key = "DoubleCoins", icon = "ShopCoins2x", title = "2x Coins", price = 10, was = 50 }
local heard = { buy = 0, info = "" }

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function ad()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.StarterAd")
end

local function kit()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
end

local function offer()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterSolid",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"starterTile",
			"thumbClear",
			"coinBoostButton",
			"coinOffer",
			"coinOfferTile",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	heard.buy, heard.info = 0, ""
	h.UI.onCoinOffer(function()
		heard.buy += 1
	end, function(key)
		heard.info = key
	end)
	h.UI.setCoinBoost(nil) -- as CoinBoostController does while the launch offer is on
	h.UI.setCoinOffer(true, OFFER)
	h.UIShim.advance(0.5)
end

local function shownIn(piece, gui)
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function coinButton()
	local button = side().find("CoinBoost")
	if button and shownIn(button, gui()) then
		return button
	end
	return nil
end

local function check(what)
	local camera = workspace.CurrentCamera
	local wide = camera.ViewportSize.X
	local _, short = kit().screenScale()
	local card = ad().shown()
	local button = coinButton()
	if not short then
		if not card then
			error(`coinOfferTile: {what}: a taller screen lost the offer's card`)
		end
		if button then
			error(`coinOfferTile: {what}: a taller screen shows the offer twice`)
		end
		return
	end
	if card then
		error(`coinOfferTile: {what}: the offer's card still shows on a short screen`)
	end
	if button == nil then
		error(`coinOfferTile: {what}: no coin button in the quick menu`)
	end
	local at, size = button.AbsolutePosition, button.AbsoluteSize
	local middle = at.X + size.X / 2
	if middle > wide / 3 + 1 and middle < wide * 2 / 3 - 1 then -- (issue 4512) within a px of the third is clear of it
		error(
			string.format(
				"coinOfferTile: %s: the offer's middle is at x %.1f, in the middle third of %d px",
				what,
				middle,
				wide
			)
		)
	end
	if size.X < 44 or size.Y < 44 then
		error(
			string.format("coinOfferTile: %s: the button is %.1f x %.1f px", what, size.X, size.Y)
		)
	end
	if game:GetService("UserInputService").TouchEnabled then
		local inset = game:GetService("GuiService"):GetGuiInset().Y
		local area = camera.ViewportSize - Vector2.new(0, inset)
		local zoneTop = area.Y - (if math.min(area.X, area.Y) <= 500 then 180 else 230)
		if at.X < 208 and at.Y + size.Y > zoneTop - 8 then
			error(
				string.format(
					"coinOfferTile: %s: the button ends %.1f px above the thumbstick's zone",
					what,
					zoneTop - (at.Y + size.Y)
				)
			)
		end
	end
end

return {
	scenes = {
		{
			"CoinOfferTile",
			function()
				offer()
				check("the offer")
			end,
		},
		{
			-- every other left button too: Claim (play gifts) beside it
			"CoinOfferTileFull",
			function()
				offer()
				side().setOffered("PlayGifts", true)
				h.UIShim.advance(0.5)
				check("with the claim button")
			end,
		},
		{
			"CoinOfferTileTap",
			function()
				offer()
				local _, short = kit().screenScale()
				local button = coinButton()
				if short and button then
					h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
					h.UIShim.advance(0.2)
					if heard.buy > 0 then
						error("coinOfferTile: a tap on the quick menu button asked for a purchase")
					end
					if heard.info ~= OFFER.key then
						error(
							"coinOfferTile: a tap on the quick menu button did not ask for the Shop on the pass"
						)
					end
				end
				check("after a tap")
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		h.UI.setCoinOffer(false, nil)
		h.UI.setCoinBoost(nil)
		h.UI.onCoinOffer(function() end, function() end)
		-- the button's own look again (its spec's picture, no word), so later scenes draw it as before
		side().setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side().find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
