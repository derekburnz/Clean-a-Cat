--!nocheck
-- DayStart (issue 3948, switch dayStart; Derek 2026-12-22: "a little quick banner middle top of screen when new event
-- starts"): the banner of an event that starts now, over the busiest HUD, with the longest words (Big Tips) and with
-- Speedy Day. Before the switch a start was small bare words under the bar (DayStartTheme). DayStartAfterWindow starts
-- the event with the Shop open and closes it: the banner must still come. Each
-- scene fails when no banner stands; DayStartGone when it stays.
local h = ...

local function start(event, during)
	h.allButtons(true)
	for _, name in
		{
			"dayEvents",
			"dayTheme",
			"dayLower",
			"buildDay",
			"eventIcons",
			"eventTimeLeft",
			"hudDeclutter",
			"dayStart",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setCoins(999999)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local now = workspace:GetServerTimeNow()
	ReplicatedStorage:SetAttribute("DayEvent", nil)
	ReplicatedStorage:SetAttribute("DayEventEnds", nil)
	ReplicatedStorage:SetAttribute("DayEventNext", event)
	ReplicatedStorage:SetAttribute("DayEventNextAt", now)
	if during then
		h.UI.open("Shop")
	end
	ReplicatedStorage:SetAttribute("DayEventEnds", now + 15 * 60)
	ReplicatedStorage:SetAttribute("DayEvent", event)
end

-- The banner must stand, whole,, with the line out of its way.
local function stands(scene, want)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = gui:FindFirstChild("DayStart", true)
	local up = found ~= nil and found.Visible
	if up ~= want then
		error(`{scene}: the start banner shows: {up}, not {want}`)
	end
	local line = gui:FindFirstChild("DayLine", true)
	-- in the top bar row (above the root's top) it takes the line's place
	if up and found.Position.Y.Offset < 0 and line and line.Visible then
		error(`{scene}: the event's line lies under the banner`)
	end
end

return {
	scenes = {
		{
			"DayStartTips",
			function()
				start("BigTips", false)
				h.UIShim.advance(0.6)
				stands("DayStartTips", true)
			end,
		},
		{
			"DayStartSpeedy",
			function()
				start("BuildDay", false)
				h.UIShim.advance(0.6)
				stands("DayStartSpeedy", true)
			end,
		},
		{
			"DayStartAfterWindow",
			function()
				start("LuckyDay", true)
				h.UIShim.advance(8) -- longer than the banner's stay: a wait must not use it up
				stands("DayStartAfterWindow", false)
				h.UI.close("Shop")
				h.UIShim.advance(0.6)
				stands("DayStartAfterWindow", true)
			end,
		},
		{
			"DayStartGone",
			function()
				start("BowDay", false)
				h.UIShim.advance(6) -- past DayStart's SHOW_SECONDS: only the small line is left
				stands("DayStartGone", false)
			end,
		},
	},
	close = function()
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.DayStart").stop()
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		for _, name in { "DayEvent", "DayEventEnds", "DayEventNext", "DayEventNextAt" } do
			ReplicatedStorage:SetAttribute(name, nil)
		end
	end,
}
