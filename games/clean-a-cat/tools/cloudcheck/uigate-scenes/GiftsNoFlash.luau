--!nocheck
-- GiftsNoFlash (issue 4741, switch giftsNoFlash; Derek 2026-12-27: "if clicking gift menu from top right it flashes the
-- screen a little bit when opening"). The Play gifts window's first open of a visit: its gift cards took the room under
-- a card not drawn yet, so the window was 922 px tall on a 768 px screen before it was put right. Opened with the round
-- Rewards button (a play gift is ready), first with no other window seen, then after the Daily window set the frame.
-- Each fails when the card, right as the button is pressed, is taller than where it settles.
--   GiftsNoFlashUnread: a card that still reads as empty after its draw gives no room to fill.
local h = ...

local ON = {
	"springUi",
	"windowFit",
	"windowCentre",
	"windowBig",
	"windowRoom",
	"tabRowStill",
	"tabRowWide",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowSteady",
	"tabFill",
	"fillOnce",
	"hudQuick",
	"hudPolish",
	"topIconRow",
	"checkinCard",
	"playGifts",
	"giftBoard",
	"windowTabRow",
	"rewardsOne",
	"giftsNoFlash",
}
local SLACK = 2 -- screen px

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function window()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window")
end

local function cardOf(layer)
	return layer:FindFirstChild("Card", true)
end

-- the Play gifts window as it is before its first open of a visit: nothing drawn in it, nothing on record
local function fresh()
	h.allButtons(true)
	for _, flag in ON do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	window().forget()
	side().setOffered("PlayGifts", true)
	side().setAlert("PlayGifts", true)
	local layer = h.UI.windowFrame("PlayGifts")
	local card = cardOf(layer)
	card:SetAttribute("FillSpare", nil)
	card:SetAttribute("FillUsed", nil)
	card.Size = UDim2.fromOffset(card.Size.X.Offset, 0)
	card:FindFirstChild("GiftBoard", true).Visible = false
	card:FindFirstChild("Tiles", true).Visible = false
	card:FindFirstChild("Foot", true).Visible = false
	h.UIShim.advance(0.1)
	return layer, card
end

-- the card's height in screen px as it is once the open's pop has settled
local function tall(layer, card)
	local pop = layer:FindFirstChild("MotionScale")
	return card.AbsoluteSize.Y / (if pop then pop.Scale else 1)
end

local function open(before)
	local layer, card = fresh()
	if before then
		h.UI.open(before)
		h.UIShim.advance(1)
		h.UI.closeAll()
		h.UIShim.advance(1.5)
	end
	h.UIShim.fire(h.UIShim.eventOf(side().find("Checkin"), "Activated"))
	if not layer.Visible then
		error("GiftsNoFlash: the Rewards button did not open Play gifts")
	end
	local first = tall(layer, card)
	h.UIShim.advance(1)
	local rest = tall(layer, card)
	if first > rest + SLACK then
		error(
			string.format(
				"GiftsNoFlash: the card opens %.0f px tall and settles at %.0f (the screen is %.0f)",
				first,
				rest,
				workspace.CurrentCamera.ViewportSize.Y
			)
		)
	end
end

return {
	scenes = {
		{
			"GiftsNoFlashFirst",
			function()
				open(nil)
			end,
		},
		{
			"GiftsNoFlashAfterDaily",
			function()
				open("Checkin")
			end,
		},
		{
			"GiftsNoFlashUnread",
			function()
				local layer, card = fresh()
				h.UI.open("PlayGifts")
				h.UIShim.advance(1)
				-- the open card as it would read with its draw not laid out yet
				card:FindFirstChild("GiftBoard", true).Visible = false
				card:SetAttribute("FillSpare", nil)
				local stack = card:FindFirstChild("Stack")
				window().placeNow({
					layer = layer,
					scale = layer:FindFirstChild("WindowScale", true),
					card = card,
					band = stack:FindFirstChild("Band"),
					title = stack:FindFirstChild("Title", true),
					badge = card:FindFirstChild("Badge"),
					close = card:FindFirstChild("Close"),
					body = stack:FindFirstChild("Body"),
					coins = stack:FindFirstChild("Coins", true),
				})
				local spare = card:GetAttribute("FillSpare")
				if spare ~= nil then
					error(`GiftsNoFlash: {spare} px to fill worked out from a card that reads as empty`)
				end
			end,
		},
	},
	close = function()
		side().setAlert("PlayGifts", false)
		side().setOffered("PlayGifts", false)
		h.UI.closeAll()
		window().forget()
	end,
}
