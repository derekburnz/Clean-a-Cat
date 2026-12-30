--!strict
-- MoreBelowRules (issue 2764, switch edgeRoom): when a scrolling list or panel has more below what shows, so the UI
-- can draw a small "more below" mark at its foot. Pure, so the specs can check it without Roblox.
local MoreBelowRules = {}

MoreBelowRules.FLAG = "edgeRoom"
MoreBelowRules.SLACK = 4 -- on-screen px: a list this close to its end counts as at the end

-- windowH is the ScrollingFrame's AbsoluteWindowSize.Y and left what waits below it (UI/ScrollEnd), both on-screen px.
function MoreBelowRules.more(windowH: number, left: number): boolean
	return windowH > 0 and left > MoreBelowRules.SLACK
end

return MoreBelowRules
