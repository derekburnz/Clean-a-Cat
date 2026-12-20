--!strict
-- TakeButtonRules: the steady Take button (switch takeButton, issue 3296). Derek on his phone, 2026-12-16: "pickup
-- button is not that easy to click on mobile should be frictionless like a button to take in middle of screen ish
-- like on top of the cat or right below it", then "doesn't need to be bigger just easier to click and see".
--
-- What made the pill hard to hit: it hung over the cat's heart bar in the world, so it moved on the screen with every
-- camera turn and step; it showed only within 10 studs; and its tap was exactly its 44 px.
-- With the switch on the take is one button on the screen (UI/HUD/TakeButton), just under the cat it takes as the
-- camera sees it, so it also marks which cat (place). It is kept inside the middle of the screen (ZONE), clear of the
-- thumbstick, the jump button and the HUD's rows, and it is steady: it stays put while the cat's spot on the screen
-- moves only a little, and eases after it otherwise (follow). With the cat out of view it waits at one spot under
-- the screen's middle (middle). It shows from as far as a tap on the cat reaches (REACH), and one press walks up and
-- takes the cat. The pill is as tall as before (44 px); the tap around it is wider (PAD). The pill over the cat is
-- not drawn meanwhile, so there is one thing to press. A keyboard's key and a gamepad's button press it too and show
-- on it. Pure, so tests/specs covers it.

local TakeButtonRules = {}

TakeButtonRules.FLAG = "takeButton"
TakeButtonRules.NEEDS = "takeSteady" -- its pick of one counter cat is the cat the button takes
-- studs: CarryController's CLICK_REACH_COUNTER, the reach of a tap on the cat itself, so both show the same cats
TakeButtonRules.REACH = 32
TakeButtonRules.HEIGHT = 44 -- design px: the pill, as tall as the pill over the cat was
TakeButtonRules.MIN_HEIGHT = 44 -- real px: a thumb's tap
TakeButtonRules.PAD = Vector2.new(18, 12) -- real px of tap on each side of the pill, which shows nothing
TakeButtonRules.AT = 0.66 -- the pill's middle with the cat out of view, as a share of the screen's height
-- the part of the screen the pill's middle keeps to, as shares of its width and height: right of the thumbstick,
-- left of the jump button, under the tip line and the toast, over the bottom row
TakeButtonRules.ZONE = { left = 0.35, right = 0.65, top = 0.4, bottom = 0.8 }
TakeButtonRules.UNDER = 8 -- real px between the cat's lowest point on the screen and the pill's top
TakeButtonRules.STILL = 6 -- real px: the pill stays put while where it should stand is this near
TakeButtonRules.RATE = 12 -- a second: how fast it eases after a spot further away than that
TakeButtonRules.FLOOR = 8 -- real px kept clear under the tap, on a very short screen
TakeButtonRules.TEXT = 22 -- design px
TakeButtonRules.MIN_TEXT = 18 -- real px
TakeButtonRules.AGAIN_SECONDS = 0.5 -- a second press (the key and the button at once, a double tap) inside this is one

-- Whether the button shows: the switch and takeSteady on, a counter cat picked within REACH, the cat waiting to be
-- taken (`waiting`: at the door, or held for Suds's tip), the player not already walking up, and prompts allowed (no
-- window open, not in the wash). `reach`: studs (TakeButtonRules.reach), REACH when nil.
function TakeButtonRules.shows(
	on: boolean,
	away: number?,
	waiting: boolean,
	walking: boolean,
	promptsOn: boolean,
	reach: number?
): boolean
	if not on or away == nil or away ~= away then
		return false
	end
	return away <= (reach or TakeButtonRules.REACH) and waiting and not walking and promptsOn
end

-- The pill's height in real px at screen scale `scale`.
function TakeButtonRules.height(scale: number): number
	return math.max(TakeButtonRules.MIN_HEIGHT, math.floor(TakeButtonRules.HEIGHT * scale + 0.5))
end

-- The words' size in real px at screen scale `scale`.
function TakeButtonRules.text(scale: number): number
	return math.max(TakeButtonRules.MIN_TEXT, math.floor(TakeButtonRules.TEXT * scale + 0.5))
end

-- Where the pill's middle stands from the top of a screen `screenHeight` real px tall, for a pill `height` tall: AT
-- of the way down, and never so low that its tap would leave the screen.
function TakeButtonRules.middle(screenHeight: number, height: number): number
	local at = math.floor(screenHeight * TakeButtonRules.AT + 0.5)
	local lowest = screenHeight - TakeButtonRules.FLOOR - TakeButtonRules.PAD.Y - height / 2
	return math.max(math.min(at, math.floor(lowest)), math.ceil(height / 2 + TakeButtonRules.PAD.Y))
end

-- Where the pill's middle should stand on a screen of `screen` real px for a pill `height` tall: UNDER px under
-- `under` (the cat's lowest point as the camera sees it, in the same px), kept inside ZONE; with no such point (the
-- cat is behind the camera) the middle across and `middle` down.
function TakeButtonRules.place(under: Vector2?, screen: Vector2, height: number): Vector2
	if under == nil or under.X ~= under.X or under.Y ~= under.Y then
		return Vector2.new(math.floor(screen.X / 2 + 0.5), TakeButtonRules.middle(screen.Y, height))
	end
	local zone = TakeButtonRules.ZONE
	local lowest = math.min(
		screen.Y * zone.bottom,
		screen.Y - TakeButtonRules.FLOOR - TakeButtonRules.PAD.Y - height / 2
	)
	return Vector2.new(
		math.floor(math.clamp(under.X, screen.X * zone.left, screen.X * zone.right) + 0.5),
		math.floor(
			math.clamp(
				under.Y + TakeButtonRules.UNDER + height / 2,
				math.min(screen.Y * zone.top, lowest),
				lowest
			) + 0.5
		)
	)
end

-- Where the pill's middle stands `dt` seconds on, from where it stands (`at`; nil: it just came) and where it should
-- (`goal`): it comes at the goal, stays put while the goal is within STILL px, and eases after it otherwise.
function TakeButtonRules.follow(at: Vector2?, goal: Vector2, dt: number): Vector2
	if at == nil then
		return goal
	end
	local gap = goal - at
	if gap.Magnitude <= TakeButtonRules.STILL then
		return at
	end
	return at + gap * (1 - math.exp(-TakeButtonRules.RATE * math.clamp(dt, 0, 0.1)))
end

-- (switch takeNear, issue 3491; Derek 2026-12-17: "The take button is randomly floating in middle of screen just make
-- it slightly below the cat on conuter the smooth moving between is clean but it then sticks on screen from far away
-- even if you walk away which it shouldnt should only show when close enough") With takeNear on the button shows
-- only close to the cat (NEAR, kept until LEAVE so it does not flicker at the edge), only while the cat is seen well
-- inside the screen (SEEN), and never waits at the fixed middle spot: it stands NEAR_UNDER px under the cat, kept
-- inside NEAR_ZONE, and glides between cats as before (follow).
TakeButtonRules.NEAR_FLAG = "takeNear"
TakeButtonRules.NEAR = 12 -- studs: it comes this close to the cat (the old pill over the cat showed within 10)
TakeButtonRules.LEAVE = 15 -- studs: once shown it goes only past this
TakeButtonRules.NEAR_UNDER = 6 -- real px between the cat's lowest point on the screen and the pill's top
-- where on the screen the cat's lowest point must be for the button to show, as shares of its width and height
TakeButtonRules.SEEN = { left = 0.15, right = 0.85, top = 0.05, bottom = 0.85 }
-- where the pill's middle keeps to: clear of the thumbstick, the jump button and the bottom row
TakeButtonRules.NEAR_ZONE = { left = 0.25, right = 0.75, top = 0.15, bottom = 0.82 }

-- (switch takeClose, issue 3568; Derek 2026-12-19, the second time: "take button sticks on to screen too far away")
-- NEAR and LEAVE were still most of the spa, the tub included, and counted the counter's height. With takeClose on
-- (needs takeNear) the button shows only a few steps from the cat, CLOSE, goes past CLOSE_LEAVE, and both are
-- measured flat along the floor (TakeButtonRules.away).
TakeButtonRules.CLOSE_FLAG = "takeClose"
TakeButtonRules.CLOSE = 7 -- studs along the floor: it comes this close to the cat (the old pill over it: 10 in 3D)
TakeButtonRules.CLOSE_LEAVE = 9 -- studs along the floor: once shown it goes past this

-- How far from the cat the button may show (studs): REACH with takeNear off; with it on NEAR, or LEAVE while it
-- already shows; with takeClose on too (`close`) CLOSE, or CLOSE_LEAVE while it shows.
function TakeButtonRules.reach(near: boolean, showing: boolean, close: boolean?): number
	if not near then
		return TakeButtonRules.REACH
	end
	if close == true then
		return if showing then TakeButtonRules.CLOSE_LEAVE else TakeButtonRules.CLOSE
	end
	return if showing then TakeButtonRules.LEAVE else TakeButtonRules.NEAR
end

-- (takeClose) How far the player at `from` is from the cat's tap box at `at` (studs): along the floor with `flat`,
-- else straight through.
function TakeButtonRules.away(at: Vector3, from: Vector3, flat: boolean?): number
	local gap = at - from
	if flat == true then
		return Vector3.new(gap.X, 0, gap.Z).Magnitude
	end
	return gap.Magnitude
end

-- Whether the cat's lowest point `under` (nil: behind the camera) is seen well inside a screen of `screen` px.
function TakeButtonRules.seen(under: Vector2?, screen: Vector2): boolean
	if
		under == nil
		or under.X ~= under.X
		or under.Y ~= under.Y
		or screen.X <= 0
		or screen.Y <= 0
	then
		return false
	end
	local box = TakeButtonRules.SEEN
	return under.X >= screen.X * box.left
		and under.X <= screen.X * box.right
		and under.Y >= screen.Y * box.top
		and under.Y <= screen.Y * box.bottom
end

-- (takeNear) Where the pill's middle should stand: NEAR_UNDER px under the cat's lowest point `under`, inside
-- NEAR_ZONE and never so low its tap leaves the screen. Only called while `seen`.
function TakeButtonRules.placeNear(under: Vector2, screen: Vector2, height: number): Vector2
	local zone = TakeButtonRules.NEAR_ZONE
	local lowest = math.min(
		screen.Y * zone.bottom,
		screen.Y - TakeButtonRules.FLOOR - TakeButtonRules.PAD.Y - height / 2
	)
	local highest = math.min(screen.Y * zone.top, lowest)
	return Vector2.new(
		math.floor(math.clamp(under.X, screen.X * zone.left, screen.X * zone.right) + 0.5),
		math.floor(
			math.clamp(under.Y + TakeButtonRules.NEAR_UNDER + height / 2, highest, lowest) + 0.5
		)
	)
end

-- What the button shows for the way the player plays (`input`: Enum.PreferredInput's name): "pad" a gamepad's
-- button picture, "key" a keyboard's key, "none" on a touch screen, where the button itself is tapped.
function TakeButtonRules.hint(input: string?): "pad" | "key" | "none"
	if input == "Gamepad" then
		return "pad"
	elseif input == "KeyboardAndMouse" then
		return "key"
	end
	return "none"
end

-- Whether a press at `now` counts, given the last one that did at `last` (os.clock seconds).
function TakeButtonRules.counts(now: number, last: number?): boolean
	return last == nil or now - last >= TakeButtonRules.AGAIN_SECONDS or now < last
end

return TakeButtonRules
