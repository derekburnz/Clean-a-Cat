--!strict
-- PhotoTapRules (switch photoTap, issue 3330; Derek, 2026-12-16: "make them need to click the camera for the photo
-- and just show an arrow pointed at the button (make the area of click forgiving) also highlight the entire camera
-- stand when it appears for their first time doing it or if they take a certain time doing nothing"). With the switch
-- on the camera never snaps by itself (washNoWait's self snap, issue 3126, is skipped); an arrow bobs over it, a tap
-- within `reach` pixels of it on the screen takes the photo, and the stand is outlined the first time it shows in a
-- visit and again after IDLE seconds with no tap. Pure; Spa/PhotoTap draws it, ScrubController asks it; a spec
-- covers it.
local PhotoTapRules = {}

PhotoTapRules.FLAG = "photoTap"
PhotoTapRules.IDLE = 3 -- seconds the camera waits before the stand is outlined again
PhotoTapRules.REACH_SHARE = 0.14 -- of the screen's shorter side: how far from the camera a tap still counts
PhotoTapRules.REACH_LEAST = 56 -- pixels at least (a child's thumb is about 44)
PhotoTapRules.REACH_MOST = 150
PhotoTapRules.ARROW_PX = 40
PhotoTapRules.ARROW_BOB = 0.25 -- studs
PhotoTapRules.PERIOD = 0.9 -- seconds a bob or a pulse takes

-- How many pixels from the camera's middle a tap still takes the photo, on a screen `width` by `height`.
function PhotoTapRules.reach(width: number, height: number): number
	local short = math.min(width, height)
	if short ~= short or short <= 0 then
		return PhotoTapRules.REACH_LEAST
	end
	return math.clamp(
		short * PhotoTapRules.REACH_SHARE,
		PhotoTapRules.REACH_LEAST,
		PhotoTapRules.REACH_MOST
	)
end

-- Does a tap `away` pixels from the camera's middle take the photo? `onCat` is a tap that landed on the cat: it never
-- does, so a pat on him is not a photo.
function PhotoTapRules.takes(away: number, width: number, height: number, onCat: boolean): boolean
	if onCat or away ~= away then
		return false
	end
	return away <= PhotoTapRules.reach(width, height)
end

-- Is the stand outlined: on the visit's first photo at once (`first`), otherwise once the camera has waited IDLE.
function PhotoTapRules.outlined(first: boolean, waited: number): boolean
	return first or (waited == waited and waited >= PhotoTapRules.IDLE)
end

-- The bob or pulse `t` seconds in, 0 to 1; 0.5 held for Reduced Motion.
function PhotoTapRules.wave(t: number, still: boolean): number
	if still or t ~= t or math.abs(t) == math.huge then
		return 0.5
	end
	return 0.5 - 0.5 * math.cos(t / PhotoTapRules.PERIOD * 2 * math.pi)
end

return table.freeze(PhotoTapRules)
