--!strict
-- BuyGuardRules (switch buyGuard, issue 1234): a buy button ignores a second tap that comes too soon after the first.
-- Sync's sweep: a fast second tap (40 ms) after Hire on the Helpers card landed on the "Level up" that took its place
-- and bought a level, and two fast taps on Level up bought two. A young player double taps often, so every buy in one
-- spot (a helper's row, a Build window slot that steps to its next tier) waits GUARD seconds before it takes another
-- tap. The server still checks every buy; this only stops the accidental second one.
local BuyGuardRules = {}

BuyGuardRules.FLAG = "buyGuard"
BuyGuardRules.GUARD = 0.6 -- seconds: longer than a double tap, shorter than a deliberate second buy

-- Whether a tap at `now` may buy, after the last one taken in the same spot at `last` (nil when none).
function BuyGuardRules.allow(last: number?, now: number): boolean
	return last == nil or now - last >= BuyGuardRules.GUARD - 1e-6
end

return table.freeze(BuyGuardRules)
