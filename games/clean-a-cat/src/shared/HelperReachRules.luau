--!strict
-- HelperReachRules: a helper takes a waiting cat only when they reach it (switch helperReach, issues 4194 and 4195).
-- Derek on live, 2026-12-23: "helpers are picking up cats we cant see and they stack inside eachother and are
-- invisible it should share the same pool of cats" and "the customers that have their cats taken from helpers start
-- walking to waiting area before helpers actually take them".
--
-- Before, the server took the customer out of the line the moment a helper set off (WorkerService's tick) and left a
-- copy of the cat on its counter spot until the helper got there. The line steps up 1.2 s after a take and the helpers
-- take one a second, so the next helper took the new front customer's cat while that customer still stood a place or
-- two back: its copy was put on the front spot, inside the first helper's cat still waiting there (three takes, three
-- cats 0.00 studs apart), and the customer walked off a whole helper's walk too early.
--
-- Now the helper only claims the cat when they set off. The cat and its customer stay in the line, in plain view and
-- still the player's to take, and the server takes it at the helper's pick moment (HelperFetchRules.pickAt). One
-- helper is on the way to the counter at a time, and a cat whose customer is still stepping up is nobody's yet, so
-- the cat a helper reaches sits where they stop. Pure, so specs cover it.
local HelperReachRules = {}

HelperReachRules.FLAG = "helperReach"
HelperReachRules.SLACK = 1 -- seconds past the longest walk a claim is still kept
HelperReachRules.NO_CAT = "" -- the staff model's FetchCat when the helper walks back with nothing

-- Seconds a claim made now is kept from the other helpers at most: the longest walk to the counter, the stop there
-- and SLACK. The take at the pick moment ends it sooner; a claim nobody ends (its helper's job was dropped) runs out
-- by itself, so no cat is ever left that only the player can take.
function HelperReachRules.holdSeconds(maxWalk: number, pickSeconds: number): number
	return math.max(maxWalk, 0) + math.max(pickSeconds, 0) + HelperReachRules.SLACK
end

-- Whether a claim kept until `untilClock` (nil: none) still stands at `now`.
function HelperReachRules.claimed(untilClock: unknown, now: number): boolean
	return type(untilClock) == "number" and untilClock == untilClock and now < untilClock
end

-- Whether a spa with `pending` helpers on the way to the counter for a claimed cat may send another: one at a time,
-- so no take moves the line under a helper who is already walking to a place in it.
function HelperReachRules.mayClaim(pending: number): boolean
	return pending <= 0
end

-- Whether a customer whose walk to their place began `elapsed` seconds ago (negative: it has not begun) and takes
-- `duration` seconds stands at their place. No walk at all (`elapsed` nil) stands.
function HelperReachRules.stands(elapsed: number?, duration: number): boolean
	if elapsed == nil then
		return true
	end
	return elapsed == elapsed and elapsed >= math.max(duration, 0)
end

-- The cat model name the helper carries after the pick: `name` as the walk began with it, or the staff model's own
-- FetchCat now when the server changed it (NO_CAT: the cat was gone, they carry nothing). Nil for nothing to carry.
function HelperReachRules.carried(name: string, live: unknown, on: boolean): string?
	local now = if on and type(live) == "string" then live else name
	return if now == HelperReachRules.NO_CAT then nil else now
end

return table.freeze(HelperReachRules)
