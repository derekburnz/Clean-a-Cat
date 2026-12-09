--!strict
-- WalkUpRules: a station whose window opens when a player walks up to it and closes when they walk away (issue 2335,
-- Derek 2026-12-08: "the Codes Cat stand, where if you go up to it, it automatically opens, and having stands that
-- automatically open when you go up to them are nice"). Derek's own exception to "no menu opens by itself", for the
-- stations he names only. Cat Cafe's walk-up stations (shared/WalkUp there) are the model. Shared, so the Travelling
-- Stall's walk-up (issue 2320) uses the same steps instead of a second copy. Pure, so tests/specs cover it.
--
--   inside(was, distance, radius)        whether the player counts as at the station: in at `radius`, out only past
--                                        `radius` + LEAVE_EXTRA, so standing on the edge never flickers
--   step(state, distance, radius, calm)  one look: the new state and "open", "close" or nil. A station opens once per
--                                        visit, only while `calm` (no window, wash, carried cat or tutorial in the way;
--                                        a visit that starts busy opens once it calms, still inside). A window the
--                                        player closed stays shut until they walk away and back. Walking away closes it.
--   ARRIVED                              the state to start from: a player who spawns or lands inside a ring is taken
--                                        as already served, so only a step in from outside opens (cat-cafe-stations.md
--                                        section 2)
--   radiusOf(ring)                       studs from a ring's middle that open its window: the model's RingRadius
--                                        attribute (the Codes stand's is 2) plus RING_SLACK, so a step onto the rim counts
local WalkUpRules = {}

WalkUpRules.LEAVE_EXTRA = 2 -- studs past the radius before the player counts as gone (Cat Cafe's town rings)
WalkUpRules.RING_SLACK = 1.5 -- studs past a ring's rim that still count as on it (the player's root is at its middle)
WalkUpRules.RING_DEFAULT = 2 -- a ring's radius when its model has no RingRadius attribute
WalkUpRules.LOOK_SECONDS = 0.1 -- how often the client measures (Derek on Cat Cafe: a wait "feels laggy")

export type State = {
	inside: boolean, -- the player is at the station
	done: boolean, -- this visit already opened the window (or found it shut by hand)
}

WalkUpRules.AWAY = table.freeze({ inside = false, done = false }) :: State
WalkUpRules.ARRIVED = table.freeze({ inside = true, done = true }) :: State

function WalkUpRules.inside(was: boolean, distance: number, radius: number): boolean
	if distance ~= distance then
		return false
	end
	return distance <= radius + (if was then WalkUpRules.LEAVE_EXTRA else 0)
end

function WalkUpRules.radiusOf(ring: unknown): number
	local radius = if type(ring) == "number"
			and ring == ring
			and ring > 0
			and ring < 50
		then ring
		else WalkUpRules.RING_DEFAULT
	return radius + WalkUpRules.RING_SLACK
end

-- `distance` nil: the station is not there (switch off, model missing): the same as far away.
function WalkUpRules.step(
	state: State,
	distance: number?,
	radius: number,
	calm: boolean
): (State, string?)
	local inside = distance ~= nil and WalkUpRules.inside(state.inside, distance, radius)
	if not inside then
		return WalkUpRules.AWAY, if state.inside and state.done then "close" else nil
	end
	if not state.done and calm then
		return { inside = true, done = true }, "open"
	end
	return { inside = true, done = state.done }, nil
end

return table.freeze(WalkUpRules)
