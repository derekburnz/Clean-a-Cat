--!strict
-- CrateTapRules: a double tap on Open opens one crate (switch crateOneTap, issue 4430). The windows stop taps while a
-- roll plays, but the roll starts with the server's answer: a second tap in the 0.1 to 0.2 seconds before it opened a
-- second crate, and the two rolls played over each other. Now a tap waits for the answer to the one before it.
-- Pure, so tests/specs/CrateTapRules.spec.luau covers it; Controllers/CrateController asks.
local CrateTapRules = {}

CrateTapRules.FLAG = "crateOneTap"
CrateTapRules.WAIT = 1.5 -- seconds after which a tap with no answer (none held, a lost ask) no longer holds the next
CrateTapRules.DECOR_GAP = 0.6 -- a Decor Crate has no roll: a second tap this soon is a double tap (as BuyGuardRules)

-- Whether a tap at `now` may open a crate: no roll plays (`rolling`) and no ask still waits. `askedAt`: when the
-- last ask with no answer yet was sent, nil with none.
function CrateTapRules.may(askedAt: number?, now: number, rolling: boolean, wait: number?): boolean
	if rolling then
		return false
	end
	return askedAt == nil or now - askedAt >= (wait or CrateTapRules.WAIT)
end

return table.freeze(CrateTapRules)
