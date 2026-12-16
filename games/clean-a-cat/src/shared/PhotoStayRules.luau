--!strict
-- PhotoStayRules (switch photoStay, issue 3305): a playtester on live, 2026-12-16: "graphics are lost after the
-- picture and before the bow is put on". Sync's round 6 capture shows why: the camera snapped itself 0.15 s after the
-- bow went on (washTrim), under the bow's own 0.25 s pop, the cat poofed out of the tub 0.45 s before the print's end
-- (loopQuick) and the tub stood empty for about 0.4 s until the veil covered the screen. The bow was on the cat for
-- under a second, part of it under the flash, and then the cat was gone. With the switch on:
--   * the camera snaps SNAP_SECONDS after it comes up, so the bow is seen going on first
--   * the cat stays in the tub, bow on, until the print's end, when the screen changes: no empty tub
-- Pure numbers; client only. Read by WashWaitRules.snap and LoopQuickRules.leave.
local PhotoStayRules = {}

PhotoStayRules.FLAG = "photoStay"
PhotoStayRules.SNAP_SECONDS = 0.5

-- Seconds from the camera showing to its own snap. Never sooner than it was.
function PhotoStayRules.snap(on: boolean, old: number): number
	if old ~= old then
		return PhotoStayRules.SNAP_SECONDS
	end
	return if on then math.max(PhotoStayRules.SNAP_SECONDS, old) else old
end

-- Seconds before the print's end that the cat starts leaving: none with the switch.
function PhotoStayRules.leaveBefore(on: boolean, old: number): number
	return if on then 0 else old
end

return table.freeze(PhotoStayRules)
