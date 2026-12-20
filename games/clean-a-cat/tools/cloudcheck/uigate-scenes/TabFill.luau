--!nocheck
-- TabFill (switch tabFill, issue 3595; Derek 2026-12-19 on a PC: "sometimes menus like the daily reward menu show a
-- bunch of empty space and it looks weird", then "same with gifts menu ... but on the right side of the menu"): the
-- Rewards window's tabs (Daily, Advent, Gifts) share one frame (tabFrame), and each tab now fills it. Each scene opens
-- one tab, then another, as a player taps them, and fails (a script error) when the shown tab leaves more than
-- MAX_GAP design px blank under its content or beside Gifts' board, or when the frame changed size on the tab tap.
local h = ...

local MAX_GAP = 48 -- design px between the content's edge and the card's: the body's padding and the panel's rim

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function window()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window")
end

local function menu()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"checkinCard",
			"playGifts",
			"thumbClear",
			"passes",
			"windowTabRow",
			"rewardsOne",
			"christmasEvent",
			"advent",
			"snowCrate",
			"adventLook",
			"tabFill",
			"textSizeFit", -- (issue 3626) Advent's door amounts keep their size at the largest text (Kit.keepText)
		}
	do
		h.flag(name, true)
	end
	side().setOffered("PlayGifts", true)
	local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
	local at = AdventRules.DECEMBER_1 + 19 * 86400 + 9 * 3600
	h.UI.setAdvent(true, true, {
		doors = AdventRules.doors({ 12, 13, 14, 15, 16, 17, 18, 19 }, at, true),
		nextText = nil,
		startText = nil,
	})
	-- each scene is a first open of the group in a visit (tabFrameFirst's whole room frame where it applies)
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	window().forget()
end

local function cardOf(name: string)
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	for _, d in gui:GetDescendants() do
		if d.Name == name and d:IsA("GuiObject") and d.Visible then
			local holder = d:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card then
				return card
			end
		end
	end
	error(`TabFill: no open {name} window`)
end

local function tab(name: string)
	h.UI.open(name)
	h.UIShim.advance(1.5)
	return cardOf(name)
end

-- the tab frame switches the fill builds on (dev's state; elsewhere the scene only draws)
local function framed(): boolean
	local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
	for _, key in
		{ "windowFit", "windowCentre", "tabRowStill", "tabRowWide", "tabFrame", "tabFrameFirst" }
	do
		if not LiveFlags.isOn(key) then
			return false
		end
	end
	return true
end

-- fails when `name`'s content leaves more than MAX_GAP blank under it (and, `wide`, beside it)
local function filled(name: string, card, wide: boolean?)
	if not framed() then
		return
	end
	local per = card.AbsoluteSize.X / card.Size.X.Offset -- screen px per design px
	local body = card:FindFirstChild("Body", true)
	if body == nil then
		error(`TabFill: {name} has no body`)
	end
	local bottom, right = 0, 0
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") and child.Visible and child.AbsoluteSize.Y > 0 then
			bottom = math.max(bottom, child.AbsolutePosition.Y + child.AbsoluteSize.Y)
			right = math.max(right, child.AbsolutePosition.X + child.AbsoluteSize.X)
		end
	end
	local under = (card.AbsolutePosition.Y + card.AbsoluteSize.Y - bottom) / per
	if under > MAX_GAP then
		error(`TabFill: {name} leaves {math.floor(under)} design px blank under its content`)
	end
	if wide then
		local beside = (card.AbsolutePosition.X + card.AbsoluteSize.X - right) / per
		if beside > MAX_GAP then
			error(`TabFill: {name} leaves {math.floor(beside)} design px blank beside its content`)
		end
	end
end

-- `first` then `second`, as a player taps the tab: the frame keeps its size and `second` fills it
local function pair(first: string, second: string, wide: boolean?)
	menu()
	local a = tab(first)
	local size = a.AbsoluteSize
	local b = tab(second)
	local slack = 2 * b.AbsoluteSize.X / b.Size.X.Offset -- 2 design px: words under the pop round to whole px
	local moved = math.abs(b.AbsoluteSize.Y - size.Y) > slack
		or math.abs(b.AbsoluteSize.X - size.X) > slack
	if framed() and moved then
		error(`TabFill: the frame changed from {size} on {first} to {b.AbsoluteSize} on {second}`)
	end
	filled(second, b, wide)
end

return {
	scenes = {
		{
			"TabFillFirst",
			function()
				menu()
				filled("Checkin", tab("Checkin"))
			end,
		},
		{
			"TabFillDaily",
			function()
				pair("PlayGifts", "Checkin")
			end,
		},
		{
			"TabFillGifts",
			function()
				pair("Checkin", "PlayGifts", true)
			end,
		},
		{
			"TabFillAdvent",
			function()
				-- Advent's first open: the frame is the Gifts card as built (tabFrameFirst), and the doors fill it
				menu()
				if framed() then
					filled("Advent", tab("Advent"))
				end
			end,
		},
		-- (issue 3626) Advent after Gifts or Daily keeps the group's frame and width (the tab row does not move) and
		-- its OPEN stays a full 44 px tap (the gate's tap check), with the doors' amounts clear of their coins
		{
			"TabFillGiftsAdvent",
			function()
				pair("PlayGifts", "Advent", true)
			end,
		},
		{
			"TabFillDailyAdvent",
			function()
				pair("Checkin", "Advent", true)
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		-- (issue 3561) the group's place and heights, kept by UI/Window, would set where later scenes' windows open
		h.UI.closeAll()
		h.UIShim.advance(1.5)
		window().forget()
	end,
}
