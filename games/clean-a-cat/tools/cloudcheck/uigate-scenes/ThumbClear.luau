--!nocheck
-- ThumbClear (issue 3240, switch thumbClear; from the all menus pass, issue 3223): on a Galaxy A06 (705 x 338) the
-- left quick menu's second line came down into the thumbstick's zone. Each scene fails (a script error, which the
-- gate counts) on a touch screen when a quick menu button is within 8 px of the thumbstick's zone, is under 44 px to
-- tap, reaches the coin pill, or when a button the scene asked for is missing. ThumbClearFive is the usual menu with
-- the Starter button, ThumbClearSeven adds both claim buttons, ThumbClearLarge is the same seven at the Large HUD
-- size, where one line no longer fits beside the coins and the second line stands to the right of the zone.
--
-- Issue 3270: the scenes ask for the Starter button, which the game shows only to a save that owns none of the pack's
-- passes. An earlier scene of a full run (HudStarterFloatOwned) leaves the 2x Coins pass on the player, so at the
-- sizes with the switches as shipped, where the pack holds that pass, the button was rightly gone and every scene
-- here came out one button short. `offer` takes the pack's passes off the player and `close` puts them back as they
-- were, so the scenes after this file draw as before.
local h = ...

local CLEAR = 8

local held: { [string]: any }? = nil -- the pack's pass attributes as the scenes before left them

local function noPackPasses()
	local Passes = h.UIShim.require("ReplicatedStorage.Shared.Passes")
	local StarterRules = h.UIShim.require("ReplicatedStorage.Shared.StarterRules")
	local player = game:GetService("Players").LocalPlayer
	local was = held or {}
	held = was
	for _, list in
		{
			StarterRules.CONTENTS,
			StarterRules.BUILDER_CONTENTS,
			StarterRules.TRIPLE_CONTENTS,
			StarterRules.TRIPLE_BUILDER_CONTENTS,
		}
	do
		for _, key in list do
			local name = Passes.ATTRIBUTE_PREFIX .. key
			local value = player:GetAttribute(name)
			if value ~= nil then
				was[name] = value
				player:SetAttribute(name, nil)
			end
		end
	end
end

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function hudSize()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HudSize")
end

local function offer()
	noPackPasses()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"hudSize",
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
			-- the two claim buttons' own switches, which a size at the shipped switches has off
			"playGifts",
			"coinBoostButton",
			"passes",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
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

-- Every quick menu button showing, checked against the thumbstick's zone and the coin pill.
local function check(what, least)
	h.UIShim.advance(0.5)
	if not game:GetService("UserInputService").TouchEnabled then
		return -- no thumbstick on this screen
	end
	local _, short =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit").screenScale()
	if not short then
		least -= 1 -- a taller screen keeps the Starter Pack's ad at the right, not a button here
	end
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local menu = nil
	for _, piece in gui:GetDescendants() do
		if piece.Name == "SideButtons" and piece:IsA("Frame") then
			menu = piece
		end
	end
	if menu == nil then
		error(`thumbClear: {what}: no quick menu`)
	end
	local camera = workspace.CurrentCamera
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local area = camera.ViewportSize - Vector2.new(0, inset)
	local zoneTop = area.Y - (if math.min(area.X, area.Y) <= 500 then 180 else 230)
	local coins = nil
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Coins" and piece:IsA("GuiObject") and shownIn(piece, gui) then
			coins = coins or piece
		end
	end
	local found = 0
	for _, piece in menu:GetDescendants() do
		if piece:IsA("TextButton") and shownIn(piece, gui) then
			found += 1
			local at, size = piece.AbsolutePosition, piece.AbsoluteSize
			if size.X < 44 or size.Y < 44 then
				error(
					string.format(
						"thumbClear: %s: %s is %.1f x %.1f px, under the 44 px tap",
						what,
						piece.Name,
						size.X,
						size.Y
					)
				)
			end
			if at.X < 200 + CLEAR and at.Y + size.Y > zoneTop - CLEAR then
				error(
					string.format(
						"thumbClear: %s: %s ends %.1f px above the thumbstick's zone (x %.1f), needs %d",
						what,
						piece.Name,
						zoneTop - (at.Y + size.Y),
						at.X,
						CLEAR
					)
				)
			end
			if coins and coins.AbsoluteSize.X > 0 then
				local c0, c1 = coins.AbsolutePosition, coins.AbsolutePosition + coins.AbsoluteSize
				if
					at.X + size.X > c0.X
					and at.X < c1.X
					and at.Y + size.Y > c0.Y
					and at.Y < c1.Y
				then
					error(`thumbClear: {what}: {piece.Name} is over the coin pill`)
				end
			end
		end
	end
	if found < least then
		error(`thumbClear: {what}: {found} quick menu buttons show, {least} asked for`)
	end
end

return {
	scenes = {
		{
			"ThumbClearFive",
			function()
				offer()
				check("five buttons", 5)
			end,
		},
		{
			"ThumbClearSeven",
			function()
				offer()
				side().setOffered("PlayGifts", true)
				side().setOffered("CoinBoost", true)
				check("seven buttons", 7)
			end,
		},
		{
			"ThumbClearLarge",
			function()
				offer()
				side().setOffered("PlayGifts", true)
				side().setOffered("CoinBoost", true)
				hudSize().set("large")
				check("seven buttons, Large HUD", 7)
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		side().setOffered("CoinBoost", false)
		hudSize().set("normal")
		if held then
			local player = game:GetService("Players").LocalPlayer
			for name, value in held do
				player:SetAttribute(name, value)
			end
			held = nil
		end
	end,
}
