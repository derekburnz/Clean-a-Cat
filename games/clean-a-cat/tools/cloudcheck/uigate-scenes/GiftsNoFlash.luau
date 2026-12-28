--!nocheck
-- GiftsNoFlash (issue 4741, switch giftsNoFlash; Derek 2026-12-27: "if clicking gift menu from top right it flashes the
-- screen a little bit when opening"). The Play gifts window's first open of a visit: its gift cards took the room under
-- a card not drawn yet, so the window was 922 px tall on a 768 px screen before it was put right. Opened with the round
-- Rewards button (a play gift is ready), first with no other window seen, then after the Daily window set the frame.
-- Each fails when the card, right as the button is pressed, is taller than where it settles.
--   GiftsNoFlashSheet: the flash seen in Studio, for four windows. From the first frame of its opening pop to rest, the
--   dark sheet behind the window covers the whole screen; it fades in to the same dark as ever; and it is dark at once
--   when the window takes another one's place. GiftsNoFlashOverRecap: dark at once too when it opens over the recap card.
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

-- the dark sheet behind `name`, and how far it is short of the screen's edges, screen px (0: it covers them all)
local function sheetOf(name)
	local sheet = h.UI.windowFrame(name):FindFirstChild("Backdrop")
	local screen = workspace.CurrentCamera.ViewportSize
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local at, size = sheet.AbsolutePosition, sheet.AbsoluteSize
	local short =
		math.max(at.X, at.Y + inset, screen.X - at.X - size.X, screen.Y - at.Y - inset - size.Y, 0)
	return sheet, short
end

-- opens `name` and gives the most see-through its sheet was made in that frame: 1 when it fades in from nothing, the
-- resting dark when it is dark at once (the gate's tweens end as they start, so each write is watched)
local function clearest(name)
	local sheet = h.UI.windowFrame(name):FindFirstChild("Backdrop")
	local most = sheet.BackgroundTransparency
	local watch = sheet:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		most = math.max(most, sheet.BackgroundTransparency)
	end)
	h.UI.open(name)
	watch:Disconnect()
	return most
end

local REST = 0.58 -- UI/Window's dark

local function sheets()
	fresh()
	for _, name in { "PlayGifts", "Shop", "Quests", "Settings" } do
		h.UI.closeAll()
		h.UIShim.advance(0.5)
		if clearest(name) < 1 then
			error(`GiftsNoFlash: {name}'s sheet does not fade in`)
		end
		for frame = 0, 12 do
			local _, short = sheetOf(name)
			if short > 0.5 then
				error(
					string.format(
						"GiftsNoFlash: %s frame %d: the sheet stops %.0f px short of the screen's edge",
						name,
						frame,
						short
					)
				)
			end
			h.UIShim.advance(1 / 60)
		end
		h.UIShim.advance(0.5)
		local rest = sheetOf(name).BackgroundTransparency
		if math.abs(rest - REST) > 0.01 then
			error(`GiftsNoFlash: {name}'s sheet rests at {rest}, not {REST}`)
		end
	end
	-- Settings is open: the next window's sheet takes over with no bright frame between
	local swapped = clearest("Quests")
	if swapped > REST + 0.01 then
		error(`GiftsNoFlash: the sheet let the game through between two windows ({swapped})`)
	end
end

-- a window opened over the recap card, which has a dark sheet of its own
local function overRecap()
	fresh()
	h.flag("recapCard", true)
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_recapSide", false)
	h.recap(true)
	h.UIShim.advance(1)
	local swapped = clearest("Settings")
	h.UIShim.advance(0.5)
	h.UI.closeAll()
	if swapped > REST + 0.01 then
		error(
			`GiftsNoFlash: the sheet let the game through between the recap and a window ({swapped})`
		)
	end
end

return {
	scenes = {
		{
			"GiftsNoFlashSheet",
			sheets,
		},
		{
			"GiftsNoFlashOverRecap",
			overRecap,
		},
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
					error(
						`GiftsNoFlash: {spare} px to fill worked out from a card that reads as empty`
					)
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
