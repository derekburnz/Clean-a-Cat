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
-- (walkUpStands, issues 2320 and 2339) every town stand on the same ring, Cat Cafe's (cat-cafe-stations.md section 2):
--   RADIUS                               the drawn ring's radius: Cat Cafe's 8 at its town square's 0.7
--   fit(radius, offset, reach)           the radius shrunk so a player still inside the leave edge stands EDGE_SLACK
--                                        inside the server's `reach` from the stand (`offset`: studs from the stand's
--                                        spot to the ring's back edge), so a window the ring opened is never refused
--   fitAround(radius, reach)             (stationLayout, issue 2567) the same for a ring centred on its stand: its leave
--                                        edge stays EDGE_SLACK inside `reach`
--   apart(rings)                         radii shrunk so RING_GAP studs of floor show between any two rings
--   pick(candidates)                     which of several stations a look may open: the one whose rim is nearest
--   SETTLE_SECONDS                       a session's first seconds, when a stand behind walkUpStands opens nothing
--                                        (issue 2320); `step`'s `skip` takes that visit as served, so nothing pops up
--                                        later while the player stands still. Issue 2567: it was 3 minutes, so on a
--                                        short visit (every dev test) no ring opened at all ("pretty much all of the
--                                        walk-on bubbles don't actually work", Derek 2026-12-09); the first session's
--                                        tutorial already keeps every ring shut (TutorialDone), so it only covers the
--                                        load in now
--   carried(carry, doorFree)             (ringDoorCat, issue 3309) whether the player's cat is in the way of a ring:
--                                        `carry` is their CarryRules.ATTRIBUTE. Off, any value is, and that is "door"
--                                        whenever the next customer's cat waits at the front, so in a running spa no
--                                        ring ever opened (Derek 2026-12-16: "none of the stands actually open their
--                                        menus when going up to them"). On, only a cat in the arms is
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))

local WalkUpRules = {}

WalkUpRules.LEAVE_EXTRA = 2 -- studs past the radius before the player counts as gone (Cat Cafe's town rings)
WalkUpRules.RING_SLACK = 1.5 -- studs past a ring's rim that still count as on it (the player's root is at its middle)
WalkUpRules.RING_DEFAULT = 2 -- a ring's radius when its model has no RingRadius attribute
WalkUpRules.LOOK_SECONDS = 0.1 -- how often the client measures (Derek on Cat Cafe: a wait "feels laggy")
WalkUpRules.FLAG = "walkUpStands" -- the shared ring, the red ! and no floating labels on every town stand
WalkUpRules.RADIUS = 8 * 0.7 -- Cat Cafe's FRONT_RADIUS at its TOWN_SCALE (the advent board's ring, issue 2376)
WalkUpRules.MIN_RADIUS = 2.5 -- no ring shrinks below this
WalkUpRules.EDGE_SLACK = 2 -- studs the leave edge stays inside a server's reach
WalkUpRules.RING_GAP = 1 -- studs of floor between two rings
WalkUpRules.SETTLE_SECONDS = 10 -- the load in (issue 2567; was 180 from issue 2320)
WalkUpRules.DOOR_FLAG = "ringDoorCat" -- issue 3309: a cat waiting at the door no longer holds every ring shut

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

function WalkUpRules.carried(carry: unknown, doorFree: boolean): boolean
	if doorFree then
		return carry == CarryRules.ARMS
	end
	return carry ~= nil
end

-- `distance` nil: the station is not there (switch off, model missing): the same as far away. `skip`: this visit
-- opens nothing at all (the session's first minutes), so it is taken as served.
function WalkUpRules.step(
	state: State,
	distance: number?,
	radius: number,
	calm: boolean,
	skip: boolean?
): (State, string?)
	local inside = distance ~= nil and WalkUpRules.inside(state.inside, distance, radius)
	if not inside then
		return WalkUpRules.AWAY, if state.inside and state.done then "close" else nil
	end
	if not state.done and skip then
		return WalkUpRules.ARRIVED, nil
	end
	if not state.done and calm then
		return { inside = true, done = true }, "open"
	end
	return { inside = true, done = state.done }, nil
end

-- The ring's radius at most `radius`, so its leave edge (the ring's far side plus LEAVE_EXTRA) stays EDGE_SLACK inside
-- `reach` studs of the stand's spot; `offset` is how far the ring's near edge is from that spot. A stand the server
-- does not range check passes `reach` nil.
function WalkUpRules.fit(radius: number, offset: number, reach: number?): number
	if reach == nil then
		return radius
	end
	local room = (reach - WalkUpRules.EDGE_SLACK - WalkUpRules.LEAVE_EXTRA - math.max(offset, 0))
		/ 2
	return math.max(WalkUpRules.MIN_RADIUS, math.min(radius, room))
end

function WalkUpRules.fitAround(radius: number, reach: number?): number
	if reach == nil then
		return radius
	end
	local room = reach - WalkUpRules.EDGE_SLACK - WalkUpRules.LEAVE_EXTRA
	return math.max(WalkUpRules.MIN_RADIUS, math.min(radius, room))
end

export type Ring = { x: number, z: number, radius: number }

-- Each ring's radius after shrinking every pair that would touch, both alike, until RING_GAP studs show between them
-- (never under MIN_RADIUS; where they still touch, `pick` opens only the nearer). Same order as `rings`.
function WalkUpRules.apart(rings: { Ring }): { number }
	local out: { number } = {}
	for i, ring in rings do
		out[i] = ring.radius
	end
	for i = 1, #rings do
		for j = i + 1, #rings do
			local a, b = rings[i], rings[j]
			local between = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
			local over = out[i] + out[j] + WalkUpRules.RING_GAP - between
			if over > 0 then
				out[i] = math.max(WalkUpRules.MIN_RADIUS, out[i] - over / 2)
				out[j] = math.max(WalkUpRules.MIN_RADIUS, out[j] - over / 2)
			end
		end
	end
	return out
end

-- Of the stations a look would open, given as { name, distance, radius }, the one whose rim the player is deepest
-- inside (distance minus radius smallest); nil with none.
function WalkUpRules.pick(
	candidates: { { name: string, distance: number, radius: number } }
): string?
	local best: string? = nil
	local bestDepth = math.huge
	for _, candidate in candidates do
		local depth = candidate.distance - candidate.radius
		if depth < bestDepth then
			best, bestDepth = candidate.name, depth
		end
	end
	return best
end

return table.freeze(WalkUpRules)
