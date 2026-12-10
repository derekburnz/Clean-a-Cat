--!strict
-- MoreBelowRules (issue 2764, switch edgeRoom): when a scrolling list or panel has more below what shows, so the UI
-- can draw a small "more below" mark at its foot. Pure, so the specs can check it without Roblox.
local MoreBelowRules = {}

MoreBelowRules.FLAG = "edgeRoom"
MoreBelowRules.SLACK = 4 -- on-screen px: a list this close to its end counts as at the end

-- canvasH and windowH are the ScrollingFrame's AbsoluteCanvasSize.Y and AbsoluteWindowSize.Y (on-screen px); posY is
-- its CanvasPosition.Y, in the frame's own unscaled px, and k the on-screen px per unscaled px (the ancestors' UIScale).
function MoreBelowRules.more(canvasH: number, windowH: number, posY: number, k: number): boolean
	if windowH <= 0 then
		return false
	end
	return canvasH - windowH - posY * k > MoreBelowRules.SLACK
end

return MoreBelowRules
