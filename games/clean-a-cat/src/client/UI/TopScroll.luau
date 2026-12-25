--!strict
-- TopScroll (switch topScrolls, issue 4591; Derek 2026-12-25: "Don't make the odds and bell amount you have inside the
-- snow globe menu sticky on mobile"): on a phone (a touch screen that is short, as in PhoneFillRules) the top line of
-- the Snow Globe window (chances, Odds, bells) and of the Winter Bells window (end date, bells) is the first row of
-- the list and scrolls away with it, and the list takes the line's room. Tablets, PCs and consoles keep the line
-- standing over the list. Read by UI/GachaWindow and UI/EventBoothWindow (their eventClear layouts).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local TopScroll = {}

TopScroll.FLAG = "topScrolls"

-- True when the top line belongs inside the list; `short` is Kit.screenScale's second value.
function TopScroll.on(short: boolean): boolean
	return short
		and UserInputService.PreferredInput == Enum.PreferredInput.Touch
		and LiveFlags.isOn(TopScroll.FLAG)
end

return TopScroll
