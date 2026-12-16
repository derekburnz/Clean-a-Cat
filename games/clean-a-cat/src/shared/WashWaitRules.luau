--!strict
-- WashWaitRules (switch washNoWait, issue 3126, Derek 2026-12-15: "the fun part of the game is meant to be the most
-- polished frictionless experience"): the wash's dead waits, cut. Pure numbers; client only, the server pays as before.
--   * the Blow Dryer sits DRY_SECONDS instead of ScrubController's 2.5 (the hum and the puff still play)
--   * the photo camera snaps by itself SNAP_SECONDS after it comes up (the same RequestPhoto, flash and print as a
--     tap; a tap first still works)
--   * the cat starts leaving as the print ends (never later than the old LEAVE_SECONDS), the recap card is asked for
--     at once, and it waits for the walk-out RECAP_AFTER_PRINT seconds at most (UI/Recap, recapAfterWalk)
--
--   WashWaitRules.dry(on, old) -> number                   seconds the cat sits on the dryer's stool
--   WashWaitRules.leave(on, old, printLeft) -> number      seconds from the photo paying to the cat leaving
--   WashWaitRules.toRecap(on, nextCat, leave) -> number    seconds from the cat leaving to the recap card
--   WashWaitRules.walkWait(on, walkLeft, old) -> number    seconds the card waits for the walk-out
--   WashWaitRules.snap() -> number                         seconds from the camera showing to its own snap; (switch
--                                                           washTrim, issue 3192) shorter with that switch, read here
--   WashWaitRules.shakeLock(on, old) -> number             (switch shakeQuick, issue 3150) seconds a full bar's shake
--                                                           holds input before the next step starts; the shake plays on
-- (switch loopQuick, issue 3183) With that switch on too, the cat starts leaving before the print's end
-- (LoopQuickRules.leave). The switch is read here, not passed in, because the caller (ScrubController.onPhotoPaid) was
-- another thread's to change when it was added (issue 3179).
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local LoopQuickRules = require(script.Parent:WaitForChild("LoopQuickRules"))
local PhotoStayRules = require(script.Parent:WaitForChild("PhotoStayRules"))
local WashTrimRules = require(script.Parent:WaitForChild("WashTrimRules"))

local WashWaitRules = {}

WashWaitRules.FLAG = "washNoWait"
WashWaitRules.DRY_SECONDS = 1.0
WashWaitRules.SNAP_SECONDS = 0.4
WashWaitRules.RECAP_AFTER_PRINT = 1.0
WashWaitRules.SHAKE_FLAG = "shakeQuick"
WashWaitRules.SHAKE_LOCK = 0.2

local function seconds(n: number): number
	return if n == n then math.max(n, 0) else 0 -- NaN counts as none
end

function WashWaitRules.dry(on: boolean, old: number): number
	return if on then WashWaitRules.DRY_SECONDS else old
end

-- `printLeft` is the running print's time to the card being out (Effects/PhotoFx.left), 0 when none plays.
function WashWaitRules.leave(on: boolean, old: number, printLeft: number): number
	if not on then
		return old
	end
	local leave = math.min(seconds(printLeft), old)
	return LoopQuickRules.leave(LiveFlags.isOn(LoopQuickRules.FLAG), printLeft, leave)
end

function WashWaitRules.snap(): number
	-- (switch photoStay, issue 3305) later again with that switch, so the bow is seen going on before the flash
	return PhotoStayRules.snap(
		LiveFlags.isOn(PhotoStayRules.FLAG),
		WashTrimRules.snap(LiveFlags.isOn(WashTrimRules.FLAG), WashWaitRules.SNAP_SECONDS)
	)
end

function WashWaitRules.toRecap(on: boolean, nextCat: number, leave: number): number
	return if on then 0 else math.max(nextCat - leave, 0)
end

function WashWaitRules.walkWait(on: boolean, walkLeft: number, old: number): number
	return math.min(seconds(walkLeft), if on then WashWaitRules.RECAP_AFTER_PRINT else old)
end

function WashWaitRules.shakeLock(on: boolean, old: number): number
	return if on then math.min(WashWaitRules.SHAKE_LOCK, seconds(old)) else old
end

return WashWaitRules
