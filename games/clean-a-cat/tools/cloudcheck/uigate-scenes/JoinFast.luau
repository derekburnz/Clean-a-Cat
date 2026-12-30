--!nocheck
-- JoinFast (issue 3997, switch joinFast; Derek 2026-12-22: "ui menus take like 20 seconds to start popping up on
-- load"). With hudStaged on, every join waited HudStagedRules.START_CAP (20 s) for the menu buttons, then got one
-- every STEP: a returning player's first-wash mark goes from not set (the save still loading) to true, which looked
-- like the kitten being washed. JoinFastReturning plays that join and fails (a script error, which the gate counts)
-- unless every menu button is there the moment the save is in. JoinFastFirstWash plays a first session (the mark
-- reads false, then true) and fails unless the buttons still wait for Suds's card and arrive one at a time.
local h = ...

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function player()
	return game:GetService("Players").LocalPlayer
end

local function shownIn(piece)
	local gui = player():FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local MENU = { "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests" }

local function count()
	local n = 0
	for _, window in MENU do
		local button = side().find(window)
		if button and shownIn(button) then
			n += 1
		end
	end
	return n
end

-- The join up to the save: every switch a dev join has for the HUD, the mark not set, the HUD held by firstCalm.
local function join()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"questTracker",
			"goalCardPanel",
			"starterTile",
			"coinBoostButton",
			"firstCalm",
			"hudStaged",
			"joinFast",
		}
	do
		h.flag(name, true)
	end
	player():SetAttribute("FirstCatWashed", nil)
	h.UI.setFirstCalm(true)
	h.UIShim.advance(0.2)
	local before = count()
	if before ~= 0 then
		error(`joinFast: {before} menu buttons showed before the save was in`)
	end
end

return {
	scenes = {
		{
			"JoinFastReturning",
			function()
				join()
				-- the save loads already washed: the mark arrives true
				player():SetAttribute("FirstCatWashed", true)
				h.UI.setFirstCalm(false)
				h.UIShim.advance(0.2)
				local n = count()
				if n < 5 then
					error(
						`joinFast: only {n} menu buttons 0.2 s after a returning player's save loaded (the staged arrival held them)`
					)
				end
			end,
		},
		{
			"JoinFastFirstWash",
			function()
				join()
				-- the save loads not washed, then the kitten is washed in this session
				player():SetAttribute("FirstCatWashed", false)
				h.UIShim.advance(0.2)
				player():SetAttribute("FirstCatWashed", true)
				h.UI.setFirstCalm(false)
				h.UIShim.advance(0.2)
				local held = count()
				if held ~= 0 then
					error(
						`joinFast: {held} buttons showed before Suds's card closed in a first session`
					)
				end
				h.UI.recapClosed(true)
				h.UIShim.advance(0.1)
				local n = count()
				if n ~= 1 then
					error(
						`joinFast: {n} buttons arrived in the first step of a first session, not 1`
					)
				end
			end,
		},
	},
	close = function()
		local rules = h.UIShim.require("ReplicatedStorage.Shared.HudStagedRules")
		h.UI.recapClosed(false)
		h.UIShim.advance(rules.STEP * 10)
		player():SetAttribute("FirstCatWashed", nil)
	end,
}
