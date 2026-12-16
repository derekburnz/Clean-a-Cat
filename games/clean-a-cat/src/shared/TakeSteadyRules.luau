--!strict
-- TakeSteadyRules: a steady Take pill on the counter and a take that answers after the line moves (switch takeSteady,
-- issue 3143). The Studio timing run of 2026-12-15 (docs/playtests/2026-12-15-wash-loop-timing.md, wash 4): after the
-- counter line moved, the Take pill flickered 4 times and the cat reached the arms 5.8 s after the tap.
--
-- What made it:
--   * Roblox shows one prompt a key (ProximityPrompt.Exclusivity OnePerButton), the one nearest the player. Every
--     counter cat has a Take prompt, so while the player walked along the counter (a tap's walk up, or Next cat's
--     fetch) or the cats stepped up, the one pill hopped from cat to cat.
--   * Each prompt's box slid with its cat's step up, and a cat whose set-down was timed again on a step up lost its
--     prompt until it sat, then got a new one.
--   * The take asked with the place read once; a line move during the walk or the resends made that place another
--     cat's or nobody's, and the server (rightly) refused every resend, 2 s apart, with no sign.
-- With the switch on, CarryController keeps one pill (pick), on the spot the cat is seated at (anchor), keeps it on a
-- cat that steps up (offered), and the take waits for its cat to sit (settleWait) and asks again every RESEND_SECONDS
-- with that cat's place as it is then. The server's checks are unchanged. Pure, so tests/specs covers it.

local TakeSteadyRules = {}

TakeSteadyRules.FLAG = "takeSteady"
-- SpaService lets RequestTakeCat through 1 a second (burst 2): one ask a second never hits the limit
TakeSteadyRules.RESEND_SECONDS = 1
TakeSteadyRules.RESENDS = 6
-- the longest a take waits for its cat to sit (a step up during the set-down: CounterRules.SETTLE_SECONDS plus the
-- step's own walk), before it asks anyway
TakeSteadyRules.SETTLE_WAIT = 4
-- studs: the pill moves to another cat only when that one is this much nearer than the cat that has it
TakeSteadyRules.MARGIN = 2

-- Where the box of a counter cat sits: on `spotAt` (CounterRules.SPOT_AT_ATTRIBUTE, the seat the server gave the
-- cat's place) with the cat's own bounds offset from its pivot, so a step up moves it once, to the new seat, and it
-- never slides along with the walk. With no seat yet, the cat's bounds as before.
function TakeSteadyRules.anchor(spotAt: unknown, pivot: CFrame, bounds: CFrame): CFrame
	if typeof(spotAt) ~= "CFrame" then
		return bounds
	end
	return (spotAt :: CFrame) * pivot:ToObjectSpace(bounds)
end

-- Whether a counter cat at `place` is offered a Take: place 1, or any place once a customer was `served` (the
-- server's rule), and sitting (`settled`) or already offered (`had`): a cat that steps up keeps its pill.
function TakeSteadyRules.offered(
	had: boolean,
	place: number?,
	served: boolean,
	settled: boolean
): boolean
	if place == nil or (place > 1 and not served) then
		return false
	end
	return settled or had
end

-- Which cat's pill shows, from each offered cat's distance from the player (`away`). `locked` (the cat being walked
-- up to) always keeps it while offered; else `current` keeps it unless another is nearer by more than `margin`; else
-- the nearest. Nil with none offered. Ties go to the lowest key order the caller gives (`order`), so it never hops.
function TakeSteadyRules.pick<K>(
	away: { [K]: number },
	order: { K },
	current: K?,
	locked: K?,
	margin: number
): K?
	if locked ~= nil and away[locked] ~= nil then
		return locked
	end
	local best: K? = nil
	local bestAway = math.huge
	for _, key in order do
		local d = away[key]
		if d ~= nil and d < bestAway then
			best, bestAway = key, d
		end
	end
	if current ~= nil and away[current] ~= nil then
		local held = away[current] :: number
		if best == nil or held - bestAway <= margin then
			return current
		end
	end
	return best
end

-- Seconds a take waits for its cat to sit: until `readyAt` (CounterRules.READY_ATTRIBUTE, server time) from `now`,
-- at most SETTLE_WAIT, and 0 for a cat that sits already or has no time.
function TakeSteadyRules.settleWait(readyAt: unknown, now: number): number
	if type(readyAt) ~= "number" then
		return 0
	end
	return math.clamp((readyAt :: number) - now, 0, TakeSteadyRules.SETTLE_WAIT)
end

-- The place to ask for on each send: the cat's place as it is now (`now`), else, when the cat has none (it left,
-- or was packed), nil: the take stops and the pills stay for another tap.
function TakeSteadyRules.placeNow(now: unknown): number?
	if type(now) == "number" and now >= 1 and now == math.floor(now) then
		return now
	end
	return nil
end

return TakeSteadyRules
