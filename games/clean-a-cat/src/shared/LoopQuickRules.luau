--!strict
-- LoopQuickRules (switch loopQuick, issue 3183, round 4 of the wash loop polish; Derek 2026-12-15: "the fun part of
-- the game is meant to be the most polished frictionless experience"): the two waits the round 4 timing run still saw
-- over 1 s (docs/playtests/2026-12-15-wash-loop-timing-r4.md), cut. Pure numbers; client only: the server's reach
-- checks, rate limits and pay are unchanged.
--
-- Next cat to the wash view (2.6 to 3.5 s). With the switch on, in a Next cat tap's fetch (switch nextCatCarry):
--   * the take is asked TAKE_REACH studs from the cat's seat, while the player still walks up (it was asked only after
--     the walk had stopped 2.6 studs short); the server's own reach is CarryRules.TAKE_REACH
--   * the walk back to the tub starts the moment the cat is in the arms: no bend down first, and the arms fold round
--     the cat on the way (it waited 0.6 s standing at the counter)
--   * the walk-up drop at the tub looks every CHECK_SECONDS while the game walks the player (0.2 s otherwise), and may
--     drop once the fold is done (SETTLE_SECONDS) instead of 0.6 s after the lift
-- A take or a drop by hand is as before.
--
-- Photo to the recap card (1.84 to 2.07 s). With the switch on (and washNoWait, whose rules it shortens):
--   * the print ticks out over PRINT_SECONDS (0.84 s with quickerPrint), the same five ticks
--   * the cat starts leaving LEAVE_BEFORE seconds before the print's end, about as the flash fades (it left at the
--     print's end, 1.2 s at most after the photo)
--   * the card draws CARD_BEFORE seconds before the print's end, while the cat walks out beside it (it waited for
--     the walk-out, 1 s at most)
--
--   LoopQuickRules.takeNow(on, at, seat) -> boolean        ask the fetch's take from `at` now?
--   LoopQuickRules.settle(on, old) -> number               seconds after a fetch's lift before the walk and the drop
--   LoopQuickRules.check(on, walking, old) -> number       seconds between the walk-up drop's looks
--   LoopQuickRules.printSeconds(on, old) -> number         seconds the print ticks out
--   LoopQuickRules.leave(on, printLeft, old) -> number     seconds from the photo paying to the cat leaving
--   LoopQuickRules.cardWait(on, printLeft, old) -> number  seconds an asked-for card waits before it draws
-- (switch washTrim, issue 3192) With that switch on too the card draws WashTrimRules.CARD_BEFORE before the print's
-- end. The switch is read here, not passed in: the caller (UI/Recap) was another thread's to change (issue 3193).
-- (switch washFinal, issue 3214) With that switch on too the print is seen whole: the cat leaves
-- WashFinalRules.LEAVE_BEFORE before the print's end and the card draws WashFinalRules.CARD_BEFORE before it (at
-- its end). Read here for the same reason (UI/Recap is issue 3212's now).
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PhotoStayRules = require(script.Parent:WaitForChild("PhotoStayRules"))
local WashFinalRules = require(script.Parent:WaitForChild("WashFinalRules"))
local WashTrimRules = require(script.Parent:WaitForChild("WashTrimRules"))

local LoopQuickRules = {}

LoopQuickRules.FLAG = "loopQuick"
LoopQuickRules.TAKE_REACH = 6 -- studs, flat, from the cat's seat; well inside the server's CarryRules.TAKE_REACH (14)
LoopQuickRules.SETTLE_SECONDS = 0.3 -- Effects/Carry.FOLD_SECONDS: the arms are round the cat
LoopQuickRules.CHECK_SECONDS = 0.05
LoopQuickRules.PRINT_SECONDS = 0.6
LoopQuickRules.LEAVE_BEFORE = 0.45
LoopQuickRules.CARD_BEFORE = 0.1
LoopQuickRules.CARD_WAIT_MAX = 1.5 -- a card never waits longer than this for a print, whatever the print says

local function seconds(n: number): number
	return if n == n then math.max(n, 0) else 0 -- NaN counts as none
end

-- Whether the fetch's take is asked now: the player at `at` is within TAKE_REACH of the cat's `seat`, along the
-- ground (as the server measures).
function LoopQuickRules.takeNow(on: boolean, at: Vector3, seat: Vector3): boolean
	if not on then
		return false
	end
	local offset = at - seat
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= LoopQuickRules.TAKE_REACH
end

function LoopQuickRules.settle(on: boolean, old: number): number
	return if on then math.min(LoopQuickRules.SETTLE_SECONDS, seconds(old)) else old
end

-- `walking`: the game is walking the player now (Spa/AutoWalk). A walk by hand keeps the old pace.
function LoopQuickRules.check(on: boolean, walking: boolean, old: number): number
	return if on and walking then math.min(LoopQuickRules.CHECK_SECONDS, seconds(old)) else old
end

-- Never longer than the print was.
function LoopQuickRules.printSeconds(on: boolean, old: number): number
	return if on then math.min(LoopQuickRules.PRINT_SECONDS, seconds(old)) else old
end

-- `printLeft`: the running print's time to the card being out (Effects/PhotoFx.left), 0 when none plays. Never later
-- than `old`.
function LoopQuickRules.leave(on: boolean, printLeft: number, old: number): number
	if not on then
		return old
	end
	-- (switch photoStay, issue 3305) with that switch the cat stays until the print's end: no empty tub
	local before = PhotoStayRules.leaveBefore(
		LiveFlags.isOn(PhotoStayRules.FLAG),
		WashFinalRules.leaveBefore(LiveFlags.isOn(WashFinalRules.FLAG), LoopQuickRules.LEAVE_BEFORE)
	)
	return math.min(seconds(seconds(printLeft) - before), seconds(old))
end

-- `old` is the card's usual wait (for the walk-out). With no print playing the card draws at once.
function LoopQuickRules.cardWait(on: boolean, printLeft: number, old: number): number
	if not on then
		return old
	end
	local before = WashFinalRules.cardBefore(
		LiveFlags.isOn(WashFinalRules.FLAG),
		WashTrimRules.cardBefore(LiveFlags.isOn(WashTrimRules.FLAG), LoopQuickRules.CARD_BEFORE)
	)
	return math.min(seconds(seconds(printLeft) - before), LoopQuickRules.CARD_WAIT_MAX)
end

return table.freeze(LoopQuickRules)
