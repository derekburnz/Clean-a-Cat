--!strict
-- ScrollTrackRules (issue 3513, switch legendPolish): the thumb of a themed scroll track (UI/ScrollTrack) for a
-- ScrollingFrame, and where a drag on the track scrolls the list to. Pure, so the specs can check it without Roblox.
-- windowH and canvasH are on-screen px (AbsoluteWindowSize.Y, AbsoluteCanvasSize.Y); posY is CanvasPosition.Y in the
-- frame's own unscaled px and k the on-screen px per unscaled px (the ancestors' UIScale).
local ScrollTrackRules = {}

ScrollTrackRules.LEAST = 0.14 -- the thumb is never shorter than this share of the track, so a long list still has one to grab
ScrollTrackRules.SLACK = 2 -- on-screen px: a canvas this little taller than the window does not scroll

export type Thumb = { show: boolean, size: number, top: number }

function ScrollTrackRules.thumb(windowH: number, canvasH: number, posY: number, k: number): Thumb
	if windowH <= 0 or canvasH - windowH <= ScrollTrackRules.SLACK then
		return { show = false, size = 1, top = 0 }
	end
	local size = math.clamp(windowH / canvasH, ScrollTrackRules.LEAST, 1)
	local reach = canvasH - windowH
	local at = math.clamp(posY * k / reach, 0, 1)
	return { show = true, size = size, top = (1 - size) * at }
end

-- The CanvasPosition.Y (unscaled px) that puts the thumb's top at `top` (a share of the track, 0 at its top).
function ScrollTrackRules.posFor(
	top: number,
	size: number,
	windowH: number,
	canvasH: number,
	k: number
): number
	local reach = canvasH - windowH
	if reach <= 0 or size >= 1 or k <= 0 then
		return 0
	end
	local at = math.clamp(top / (1 - size), 0, 1)
	return at * reach / k
end

return ScrollTrackRules
