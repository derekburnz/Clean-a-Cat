--!nocheck
-- EventIcons (issue 2336, switch eventIcons): the day event line as a bare picture and a short name ("Speedy Day")
-- with no pill and no time, its card open on a tap with the time left, the gap's present and "Soon", and the live
-- events banner under the coins as a picture and "2x" per effect with no cream pill, then opened by a tap to the
-- full lines. Before the switch the line read "Speedy Build Day 15m left" on a gold pill (DayLineLower, DayCardTheme).
local h = ...

local function day(event, gap)
	h.flag("dayEvents", true)
	h.flag("dayTheme", true)
	h.flag("dayLower", true)
	h.flag("buildDay", true)
	h.flag("eventIcons", true)
	h.allButtons(true)
	h.hud(true)
	h.UI.setCoins(999999)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local now = workspace:GetServerTimeNow()
	if gap then
		ReplicatedStorage:SetAttribute("DayEvent", nil)
		ReplicatedStorage:SetAttribute("DayEventEnds", nil)
	else
		ReplicatedStorage:SetAttribute("DayEvent", event)
		ReplicatedStorage:SetAttribute("DayEventEnds", now + 15 * 60)
	end
	ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
	ReplicatedStorage:SetAttribute("DayEventNextAt", now + 20 * 60)
end

local function live()
	h.flag("liveEvents", true)
	h.flag("eventIcons", true)
	h.hud(true)
	h.UI.setCoins(999999)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ends = workspace:GetServerTimeNow() + 80 * 60
	ReplicatedStorage:SetAttribute("Event_coins", 2)
	ReplicatedStorage:SetAttribute("Event_coinsEnds", ends)
	ReplicatedStorage:SetAttribute("Event_visitors", 1.5)
	ReplicatedStorage:SetAttribute("Event_visitorsEnds", ends)
end

return {
	scenes = {
		{
			"EventIconsDay",
			function()
				day("BuildDay", false)
			end,
		},
		{
			"EventIconsDayCard",
			function()
				day("BuildDay", false)
				h.UI.setDayCardOpen(true)
			end,
		},
		{
			"EventIconsDayGap",
			function()
				day(nil, true)
			end,
		},
		{
			"EventIconsLive",
			function()
				live()
			end,
		},
		{
			"EventIconsLiveOpen",
			function()
				live()
				h.UI.setEventsOpen(true)
			end,
		},
	},
	close = function()
		h.UI.setDayCardOpen(false)
		h.UI.setEventsOpen(false)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		for _, name in { "DayEvent", "DayEventEnds", "DayEventNext", "DayEventNextAt" } do
			ReplicatedStorage:SetAttribute(name, nil)
		end
		for _, name in { "Event_coins", "Event_coinsEnds", "Event_visitors", "Event_visitorsEnds" } do
			ReplicatedStorage:SetAttribute(name, nil)
		end
	end,
}
