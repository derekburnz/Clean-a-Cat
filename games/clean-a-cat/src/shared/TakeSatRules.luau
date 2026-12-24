--!strict
-- TakeSatRules: no "Take the cat" arrow while the cat is still in its crate (switch takeSat, issue 4277; Derek
-- 2026-12-24: "don't show the take the cat arrow while its in crate wait until on counter").
--
-- What made it: the server says a cat waits ("door") from the moment its customer sets off, and CarryController's
-- take guide pointed at once, at the counter cat riding along with the customer or, with none drawn yet, at the
-- front customer. With the switch on the finger (UI/HUD/ShowHow), the screen edge arrow (OpenArrowController) and
-- the pointer over the cat (Effects/PickupPointer) wait until this device shows the cat out of its crate:
-- Effects/CounterCrate's CounterCatOut mark, which the heart bars wait for too (cardAfterCrate).
-- Pure, so tests/specs covers it.
local TakeSatRules = {}

TakeSatRules.FLAG = "takeSat"
-- Seconds the guide waits at most, past the cat's ready time with no mark, or with no cat drawn on the counter at
-- all: a player is never left with no guide. The same as CounterCrate.CARD_LATEST.
TakeSatRules.LATEST = 20

-- Whether the take guide may point at a counter cat now. `out`: this device shows it out of its crate; `readyAt`: its
-- server ready time, anything but a number when no crate plays (then it sits there already).
function TakeSatRules.points(on: boolean, out: boolean, readyAt: unknown, now: number): boolean
	if not on or out or type(readyAt) ~= "number" then
		return true
	end
	return now >= readyAt + TakeSatRules.LATEST
end

-- Whether it may point at the front customer with no cat drawn on the counter. `counter`: cats sit on a counter in
-- this spa, so one is still to come; `waited`: seconds with none drawn.
function TakeSatRules.pointsAtNone(on: boolean, counter: boolean, waited: number): boolean
	return not on or not counter or waited >= TakeSatRules.LATEST
end

return TakeSatRules
