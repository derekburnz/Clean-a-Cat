--!strict
-- ArrivalRules: customers arrive on a clock (switch arrivalClock, issue 2000; Design-Agent's features/cat-back.md).
-- Derek, 2026-12-07: "I can just rotate through customers fast by picking up and putting back cats make it so its
-- limited by the time it takes customers to appear not by space on the counter mainly but should still fill up
-- entire counter slowly but surely if there is space just not instant appearances after putting back".
--
-- Before, a free place was filled 6 seconds after it emptied, 2 with every tub built, and an empty counter at once,
-- so room on the counter was the only limit. With the switch on:
--   * the first customer of a visit walks in at once, so a player who joins never looks at an empty counter;
--   * after that a customer walks in only SECONDS after the counter was first seen with a free place since the last
--     arrival: never the moment a place empties, an empty counter included, and never two arrivals closer than that;
--   * the wait is START seconds, one less for each built tub and for the Cat Cafe Corner as before, never under MIN:
--     the time customers take to come is the limit, and the counter still fills while there is room;
--   * a counter that is full again (a cat put back, a customer back at the door) stops the count, so time that ran
--     while there was no room never lets the next free place fill at once.
-- A take and a put back never touch the clock: SpaService keeps the carried cat's place (CounterRules.waiting).
-- Pure, so tests/specs/ArrivalRules.spec.luau covers it; SpaService keeps one Clock per player.
local ArrivalRules = {}

ArrivalRules.FLAG = "arrivalClock"
ArrivalRules.START = 12 -- seconds between arrivals before any tub
ArrivalRules.MIN = 8 -- never less, whatever is built (Design's floor)

export type Clock = {
	lastAt: number?, -- when the last customer walked in; nil before the visit's first
	shortAt: number?, -- when the counter was first seen with a free place since then; nil while it is full
}

function ArrivalRules.new(): Clock
	return { lastAt = nil, shortAt = nil }
end

-- The seconds between arrivals with `sooner` seconds taken off by what is built (tubs and the Cafe Corner).
function ArrivalRules.seconds(sooner: number): number
	return math.max(ArrivalRules.START - math.max(sooner, 0), ArrivalRules.MIN)
end

-- The counter has a free place at `now`: may a customer walk in? True marks the arrival on the clock.
function ArrivalRules.may(clock: Clock, now: number, seconds: number): boolean
	if clock.lastAt == nil then
		clock.lastAt = now
		clock.shortAt = nil
		return true
	end
	local shortAt = clock.shortAt
	if shortAt == nil then
		clock.shortAt = now
		return false
	end
	if now < shortAt + seconds then
		return false
	end
	clock.lastAt = now
	clock.shortAt = nil
	return true
end

-- The counter is full: the count toward the next arrival stops.
function ArrivalRules.full(clock: Clock)
	clock.shortAt = nil
end

-- Seconds until the next arrival may come, for a counter with a free place; nil while nothing is counted.
function ArrivalRules.left(clock: Clock, now: number, seconds: number): number?
	local shortAt = clock.shortAt
	if shortAt == nil then
		return nil
	end
	return math.max(shortAt + seconds - now, 0)
end

return table.freeze(ArrivalRules)
