--!nocheck
-- EventTimeLeft (issue 2572, switch eventTimeLeft): the bare day event line with a small countdown stacked under its
-- short name ("Big Tips" over "2h 14m left"), its card with "Today's event" over the name and "Ends at" under the
-- time left, and the gap's present with "Soon" over "in 4m". Before the switch the line was the picture and "Big
-- Tips" only (EventIconsDay).
local h = ...

local function day(event, gap)
	h.flag("dayEvents", true)
	h.flag("dayTheme", true)
	h.flag("dayLower", true)
	h.flag("buildDay", true)
	h.flag("eventIcons", true)
	h.flag("eventTimeLeft", true)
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
		ReplicatedStorage:SetAttribute("DayEventEnds", now + 2 * 3600 + 14 * 60)
	end
	ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
	ReplicatedStorage:SetAttribute("DayEventNextAt", now + 4 * 60)
end

return {
	scenes = {
		{
			"EventTimeLeftDay",
			function()
				day("BigTips", false)
			end,
		},
		{
			"EventTimeLeftSpeedy",
			function()
				day("BuildDay", false)
			end,
		},
		{
			"EventTimeLeftCard",
			function()
				day("BigTips", false)
				h.UI.setDayCardOpen(true)
			end,
		},
		{
			"EventTimeLeftGap",
			function()
				day(nil, true)
			end,
		},
	},
	close = function()
		h.UI.setDayCardOpen(false)
		for _, name in
			{ "dayEvents", "dayTheme", "dayLower", "buildDay", "eventIcons", "eventTimeLeft" }
		do
			h.flag(name, false)
		end
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		for _, name in { "DayEvent", "DayEventEnds", "DayEventNext", "DayEventNextAt" } do
			ReplicatedStorage:SetAttribute(name, nil)
		end
	end,
}
