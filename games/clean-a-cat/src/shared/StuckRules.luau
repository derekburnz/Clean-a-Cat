--!strict
-- StuckRules: the stuck pointer (switch stuckPointer, issue 2211, from Derek's barber game references of 2026-12-08:
-- "build this for now"). When a player has done nothing useful for IDLE_SECONDS, a big bouncing hand points down at the
-- HUD button they need for their Next goal, and a small card high in the middle shows the goal's picture, its words and a Go
-- button. Go does what the Next goal's Go does (GuideViewRules.go: open that window, or the floor arrow to the place);
-- only the player's own press of Go or of the button does anything. Nothing opens by itself.
--
-- "Useful" is progress, not walking: coins changing, the Next goal moving or counting, a wash step, a cat picked up or
-- put down, a window opening or closing. A player who wanders lost is the one this is for.
--
-- The same goal's hint shows at most once every AGAIN_SECONDS. It never shows during a wash, while anything the
-- player reads or chooses is up (a window, the recap, the tutorial's dim or step pill), or while the Next goal waits
-- for its Claim (the goal card already shows that). It goes after SHOW_SECONDS, at once on anything useful, and when
-- one of those things comes up. Reduced Motion holds the hand still. Pure, so tests/specs/StuckRules.spec.luau
-- covers it; UI/StuckPointer draws it and Controllers/StuckPointerController feeds it.
local ArrowClearRules = require(script.Parent:WaitForChild("ArrowClearRules"))

local StuckRules = {}

StuckRules.FLAG = "stuckPointer"
StuckRules.CLEAR_FLAG = "stuckClear" -- (issue 4824) the hand stands clear of other buttons and words
StuckRules.CAT_FLAG = "stuckOffCat" -- (issue 5183) the card stands clear of the cat waiting to be taken, too
StuckRules.IDLE_SECONDS = 45 -- with nothing useful done, then the hint
StuckRules.AGAIN_SECONDS = 240 -- the same goal's hint at most once in this long
StuckRules.SHOW_SECONDS = 15 -- how long the hint stays, if nothing useful happens first
StuckRules.BOUNCE = 14 -- design px the hand travels down and back
StuckRules.TIGHT_BOUNCE = 6 -- the same on a button walled in on every side (stuckClear)
StuckRules.BOUNCE_HZ = 1.4 -- bounces a second

export type Moment = {
	on: boolean, -- the switch
	idle: number, -- seconds since the last useful thing
	washing: boolean, -- a wash step is under way
	busy: boolean, -- a window, the recap, the tutorial's dim or step pill is up
	goal: string?, -- the Next goal's id, nil with no goal
	ready: boolean, -- the goal waits for its Claim
	lastGoal: string?, -- the goal the last hint was for
	sinceLast: number, -- seconds since that hint showed (math.huge for never)
}

-- Whether the hint shows now.
function StuckRules.due(m: Moment): boolean
	if not m.on or m.washing or m.busy or m.ready or m.goal == nil then
		return false
	end
	if m.idle ~= m.idle or m.idle < StuckRules.IDLE_SECONDS then
		return false
	end
	return m.goal ~= m.lastGoal or m.sinceLast >= StuckRules.AGAIN_SECONDS
end

-- Whether a hint on screen for `shownFor` seconds goes now. `useful` is true when the player did something useful
-- since it showed.
function StuckRules.gone(m: Moment, shownFor: number, useful: boolean): boolean
	return not m.on
		or useful
		or m.washing
		or m.busy
		or m.ready
		or m.goal == nil
		or m.goal ~= m.lastGoal
		or shownFor >= StuckRules.SHOW_SECONDS
end

-- How far down the hand is `t` seconds in, in design px: a bounce that lands on the button and lifts, or 0 (still)
-- with Reduced Motion.
function StuckRules.bounce(t: number, reduced: boolean): number
	if reduced or t ~= t then
		return 0
	end
	return math.abs(math.sin(t * StuckRules.BOUNCE_HZ * math.pi)) * StuckRules.BOUNCE
end

export type Rect = { at: Vector2, size: Vector2 }

-- Where the hand goes for a button at `button` (screen px): its middle just over the button's top, pointing down
-- ("down"). With no room above it (a button at the top of the screen, under Roblox's top bar), it sits under the
-- button and its caption (`caption` px), pointing up ("up"); beside it, it would cover the next button in the row.
-- It knows no other button, so on one in the second row it covers the one above; with switch stuckClear the hand takes
-- the yellow arrow's place instead (ArrowClearRules.side through UI/ArrowRoom).
function StuckRules.handAt(
	button: Rect,
	hand: number,
	margin: number,
	caption: number
): (Vector2, string)
	local midX = button.at.X + button.size.X / 2
	local overY = button.at.Y - hand / 2
	if overY - hand / 2 >= margin then
		return Vector2.new(midX, overY), "down"
	end
	return Vector2.new(midX, button.at.Y + button.size.Y + caption + hand / 2), "up"
end

-- Where the card's top left goes: high in the middle of the screen, clear of the top bar and of the HUD's button
-- column at the left (the card beside the button, as in the reference, covered the next buttons in our column on a
-- phone). Always kept `margin` inside the screen.
function StuckRules.cardAt(card: Vector2, viewport: Vector2, margin: number): Vector2
	local x = math.clamp(
		viewport.X / 2 - card.X / 2,
		margin,
		math.max(margin, viewport.X - margin - card.X)
	)
	local y = math.clamp(viewport.Y * 0.2, margin, math.max(margin, viewport.Y - margin - card.Y))
	return Vector2.new(x, y)
end

-- (stuckClear) Where the card's middle goes: the least way from `at`, its place above, that keeps it off every zone (the
-- HUD's buttons and words, and the hand). nil with no such place on the screen.
function StuckRules.cardClear(
	at: Vector2,
	card: Vector2,
	viewport: Vector2,
	margin: number,
	zones: { ArrowClearRules.Zone },
	gap: number
): Vector2?
	local half = card / 2
	local edge = half + Vector2.one * margin
	return ArrowClearRules.clearOf(at, half, zones, edge, viewport - edge, gap)
end

-- (stuckOffCat) The box on the screen round a cat's `corners`, each as Camera:WorldToScreenPoint gives it (Z: how far in
-- front of the camera). nil with one behind the camera: the cat is not in view.
function StuckRules.catZone(corners: { Vector3 }): ArrowClearRules.Zone?
	local zone: ArrowClearRules.Zone =
		{ min = Vector2.one * math.huge, max = Vector2.one * -math.huge, paid = false }
	for _, corner in corners do
		if corner.Z <= 0 then
			return nil
		end
		local at = Vector2.new(corner.X, corner.Y)
		zone.min = ArrowClearRules.low(zone.min, at)
		zone.max = ArrowClearRules.high(zone.max, at)
	end
	return zone
end

-- (stuckOffCat) cardClear with the cat's zone among `zones`. The card stays at `now`, where it stands, while it
-- touches none, so it does not hop as the cat breathes or the camera turns a little. cardClear only looks straight up, down
-- and to the sides of `at`; with the cat in the middle of a phone that is often all taken, so the corners between two
-- zones are looked at too.
function StuckRules.cardOffCat(
	at: Vector2,
	now: Vector2?,
	card: Vector2,
	viewport: Vector2,
	margin: number,
	zones: { ArrowClearRules.Zone },
	gap: number
): Vector2?
	if now and StuckRules.cardClear(now, card, viewport, margin, zones, 0) == now then
		return now
	end
	local best = StuckRules.cardClear(at, card, viewport, margin, zones, gap)
	if best then
		return best
	end
	local room = card / 2 + Vector2.one * gap
	local least = card / 2 + Vector2.one * margin
	local most = viewport - least
	local across, down = { least.X, most.X }, { least.Y, most.Y }
	for _, zone in zones do
		for _, x in { zone.min.X - room.X, zone.max.X + room.X } do
			if x >= least.X and x <= most.X then
				table.insert(across, x)
			end
		end
		for _, y in { zone.min.Y - room.Y, zone.max.Y + room.Y } do
			if y >= least.Y and y <= most.Y then
				table.insert(down, y)
			end
		end
	end
	for _, x in across do
		for _, y in down do
			local spot = Vector2.new(x, y)
			if
				(best == nil or (spot - at).Magnitude < ((best :: Vector2) - at).Magnitude)
				and ArrowClearRules.isClear(spot, card / 2, zones, least, most, gap)
			then
				best = spot
			end
		end
	end
	return best
end

return table.freeze(StuckRules)
