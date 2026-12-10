--!nocheck
-- TabRowAlert (issue 2860, switch tabRowCalm): a red "!" coming onto one tab of a window's tab row moves no pill. With
-- the "!" inside its pill, Looks slid 21 to 43 px when Pets got its "!", and Free cat as much from Play gifts. Each
-- scene opens a window of the group with no "!", notes every pill's left edge, gives the other tab a "!", opens the
-- window again and fails (a script error) when a pill moved more than half a pixel. A size or switch state with no
-- tab row is left out.
local h = ...

local before = {} -- each switch as it was before these scenes, put back in close
local oldWaiting = nil
local swapped = false

local function turnOn(name)
	if before[name] == nil then
		before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
			== true
	end
	h.flag(name, true)
end

-- every pill of the open window `name`'s tab row by name, with its left edge
local function pills(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Band" then
			local layer = piece.Parent
			while layer and layer.Name ~= name do
				layer = layer.Parent
			end
			local tabs = piece:FindFirstChild("Tabs")
			if layer and layer.Visible and tabs then
				local out = {}
				for _, pill in tabs:GetChildren() do
					if pill:IsA("GuiButton") then
						out[pill.Name] = pill.AbsolutePosition.X
					end
				end
				return out
			end
		end
	end
	return nil
end

local function calm(open, other, marked)
	for _, name in
		{ "windowFit", "windowCentre", "windowBig", "tabRowStill", "tabRowWide", "tabRowCalm" }
	do
		turnOn(name)
	end
	local WindowTabs = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
	local quiet = WindowTabs.waitingFrom(function()
		return false
	end)
	if not swapped then
		oldWaiting, swapped = quiet, true
	end
	h.UI.open(other)
	h.UIShim.advance(1)
	h.UI.open(open)
	h.UIShim.advance(1)
	local first = pills(open)
	if first == nil then
		return -- no tab row at this size or switch state
	end
	WindowTabs.waitingFrom(function(window)
		return window == marked
	end)
	h.UI.open(other)
	h.UIShim.advance(1)
	h.UI.open(open)
	h.UIShim.advance(1)
	local second = pills(open) or {}
	for pill, x in first do
		local now = second[pill]
		if now == nil or math.abs(now - x) > 0.5 then
			error(
				string.format(
					"tabRowCalm: %s's pill moved from %.1f to %s when %s got its red !",
					pill,
					x,
					if now then string.format("%.1f", now) else "gone",
					marked
				)
			)
		end
	end
end

return {
	scenes = {
		{
			"TabRowAlertPets",
			function()
				h.hud(true)
				turnOn("petsIcon")
				turnOn("topIconRow")
				turnOn("hudDeclutter")
				calm("Cosmetics", "Pets", "Pets")
			end,
		},
		{
			"TabRowAlertGifts",
			function()
				h.hud(true)
				local player = game:GetService("Players").LocalPlayer
				player:SetAttribute("GiftLit", true)
				player:SetAttribute("GiftClaimed", false)
				calm("Gift", "PlayGifts", "PlayGifts")
			end,
		},
	},
	close = function()
		if swapped then
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
				.waitingFrom(oldWaiting)
			swapped, oldWaiting = false, nil
		end
		local player = game:GetService("Players").LocalPlayer
		player:SetAttribute("GiftLit", nil)
		player:SetAttribute("GiftClaimed", nil)
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
