--!nocheck
-- StarterClock (issue 4746, switch starterTwenty): the Starter Pack's 20 minutes on screen. On a phone and a tablet the
-- time stands on the pack's button in place of the word "Starter"; on a computer and a TV it is the last line of the
-- floating pack, under the price; the window's title band says "Ends in 19:35". Each scene fails (a script error, which
-- the gate counts) when the time is missing, does not follow the next second, or lies over the price.
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local player = game:GetService("Players").LocalPlayer

local function shownIn(piece)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return up == gui
end

-- The drawn labels that say `text`.
local function saying(text)
	local out = {}
	for _, piece in player.PlayerGui:GetDescendants() do
		if
			piece:IsA("TextLabel")
			and piece.Text == text
			and piece.TextTransparency < 1
			and shownIn(piece)
		then
			table.insert(out, piece)
		end
	end
	return out
end

local function offer()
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
			"starterFloat",
			"starterStay",
			"starterSolid",
			"starterPlain",
			"starterNoClock",
			"starterTile",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"goalEdge",
			"thumbClear",
			"phoneMenu",
			"petsLeft",
			"coinBoostButton",
			"boostPrice",
			"boostBeside",
			"offerBeside",
			"starterTwenty",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
end

local function check()
	h.UI.setSideNote("Starter", "20:00")
	h.UIShim.advance(1)
	h.UI.setSideNote("Starter", "19:35")
	h.UIShim.advance(1)
	if #saying("20:00") > 0 then
		error("starterClock: the old second still shows")
	end
	local times = saying("19:35")
	if #times == 0 then
		error("starterClock: the time left is not on the offer")
	end
	local ad = player.PlayerGui:FindFirstChild("StarterAd", true)
	local price = ad and ad:FindFirstChild("Prices", true)
	if price and shownIn(price) then
		for _, time in times do
			if time.AbsolutePosition.Y < price.AbsolutePosition.Y + price.AbsoluteSize.Y - 1 then
				error("starterClock: the time lies over the price")
			end
		end
	end
end

return {
	scenes = {
		{
			"StarterClockHud",
			function()
				offer()
				check()
			end,
		},
		{
			"StarterClockWindow",
			function()
				h.hud(true)
				h.flag("starterNoClock", true)
				h.flag("starterTwenty", true)
				h.flag("starterPet", true)
				local StarterViewRules =
					h.UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
				local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
				h.UI.setStarter(
					StarterViewRules.items(function()
						return 99
					end, LiveFlags.isOn),
					199,
					workspace:GetServerTimeNow() + 1175
				)
				h.UI.open("Starter")
				h.UIShim.advance(2)
				local found = false
				for _, piece in player.PlayerGui:GetDescendants() do
					if piece:IsA("TextLabel") and string.find(piece.Text, "^Ends in 19:3%d$") then
						found = found or shownIn(piece)
					end
				end
				if not found then
					error("starterClock: the window does not say when the offer ends")
				end
			end,
		},
	},
	close = function()
		h.UI.setSideNote("Starter", nil)
	end,
}
