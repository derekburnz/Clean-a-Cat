--!strict
-- CounterCardRules: how a cat waiting on the counter shows whose it is and how long it will wait (issue 745 part 2,
-- with the counter of issue 746; switch counterCards, which needs counterLine and heartBar). Derek, 2026-11-26: the
-- cats sit on the counter "so grabbing them is easy and can see patience bar but its still obvious who they belong
-- to".
--
-- Each cat on the counter gets one small card over it: a round chip in its owner's shirt colour, then its heart bar.
-- The owner stands right behind their cat, and the mat under the cat (CounterMat<place>) takes a pale wash of that
-- same shirt colour, so the cat, its mat, its card and its owner read as one. The bar is drawn from the HeartFill the
-- server already puts on the owner's figure (HeartRules), so it shows nothing new and costs nothing on the server.
-- Its size is fixed on screen and every second card sits a row up, so neighbours never cover each other. The card
-- is not a button: the Take prompt on the cat stays the one tap. It is quiet further than FAR studs off.
-- Pure, so tests/specs/CounterCardRules.spec.luau covers it; CounterCardController and UI/CounterCard use it.
local HeartRules = require(script.Parent:WaitForChild("HeartRules"))

local CounterCardRules = {}

CounterCardRules.FLAG = "counterCards"
CounterCardRules.NEEDS = table.freeze({ "counterLine", "heartBar" })
CounterCardRules.MAT_PREFIX = "CleanACat_Area_SpaPlotBig_CounterMat" -- Model-Agent's tintable mats, one per place
CounterCardRules.FAR = 32 -- studs: the cards are not drawn further off
CounterCardRules.UP = 2.3 -- studs over the cat's pivot
-- A fixed screen size, so the card reads on a phone from where the player stands (Sync-Agent's Studio run
-- 2026-11-26: sized in studs it drew at 43 x 13 px there). Neighbours 3.2 studs apart are nearer than a card is wide
-- from there, so every second place's card sits STAGGER studs higher: two cards in one row are 6.4 studs apart.
CounterCardRules.SIZE = Vector2.new(84, 26) -- px
CounterCardRules.STAGGER = 1.9 -- studs: about 30 px from the player's spot on a phone, over the card's 26
-- Slim (switch counterSlim, Derek 2026-11-27: "make the cat bar above head small and only a heart bar going down they
-- are colliding with eachother"): only the heart bar, no owner chip (the mat's wash still says whose cat it is), sized
-- in studs so it shrinks with the cat and is always narrower than the 3.2 stud gap between places, all in one row.
CounterCardRules.SLIM_FLAG = "counterSlim"
-- (Sync on iphone_13, 2026-11-27: studs alone made far bars 17 px wide and 3 px tall) studs plus a px floor, so a
-- bar never reads smaller than SLIM_PX and still shrinks a little with distance
CounterCardRules.SLIM_SIZE = Vector2.new(1.1, 0.2) -- studs, the heart included
CounterCardRules.SLIM_PX = Vector2.new(30, 8) -- px added to the studs: the floor
-- every second place's bar sits this many of its own heights higher on screen, so neighbours never cover each other
-- even when the counter runs away from the camera
CounterCardRules.SLIM_LIFT = 1.35
-- (switch tagLevel, issue 3911; Derek 2026-12-22: "cat bubbles are still not all at the same height") With it on no
-- place is lifted: every bar, and the face tag over it, hangs in one row. Where two bars would touch on screen all of
-- them are drawn narrower instead (slimPx), down to SLIM_LEAST px over their studs, with SLIM_GAP px between.
CounterCardRules.LEVEL_FLAG = "tagLevel"
CounterCardRules.SLIM_LEAST = 10
CounterCardRules.SLIM_GAP = 4
-- (switch tagOneSize, issue 4586) The slim bar in px alone, times the face tag's one scale (RarityMarkRules.oneScale):
-- as wide as the tag over it, so a bar never touches its neighbour before the tags do.
CounterCardRules.ONE_BAR = Vector2.new(46, 11)
CounterCardRules.SLIM_UP = 2.1 -- studs over the cat's pivot
CounterCardRules.MAT_WASH = 0.45 -- the mat is the shirt colour this far towards cream, so the cat stays the hero
CounterCardRules.LOW_AT = HeartRules.GRUMPY_AT -- the bar turns coral here, as the cat turns grumpy
CounterCardRules.MID_AT = 0.6

local CREAM = Color3.fromHex("FFF6EC")
CounterCardRules.FULL = Color3.fromHex("7BD88F") -- mint green
CounterCardRules.MID = Color3.fromHex("FFC94D") -- the HUD's gold
CounterCardRules.LOW = Color3.fromHex("FF7A7A") -- coral, never a harsh red

-- Is the card on, for `isOn` (LiveFlags.isOn)?
function CounterCardRules.on(isOn: (string) -> boolean): boolean
	if not isOn(CounterCardRules.FLAG) then
		return false
	end
	for _, flag in CounterCardRules.NEEDS do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

-- The bar's share, 0 to 1, from the figure's raw HeartFill; nil (no bar) when it is not a number.
function CounterCardRules.fill(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw then
		return nil
	end
	return math.clamp(raw, 0, 1)
end

-- The bar's colour for `fill`.
function CounterCardRules.barColor(fill: number): Color3
	if fill <= CounterCardRules.LOW_AT then
		return CounterCardRules.LOW
	elseif fill <= CounterCardRules.MID_AT then
		return CounterCardRules.MID
	end
	return CounterCardRules.FULL
end

-- Studs over the cat's pivot for the card at counter `place`: even places one row up; a slim bar is always one row.
-- How many of its own heights the slim bar at `place` sits up on screen: SLIM_LIFT for every second place, else 0.
function CounterCardRules.slimLift(place: unknown): number
	local even = type(place) == "number" and place % 2 == 0
	return if even then CounterCardRules.SLIM_LIFT else 0
end

-- (tagLevel) The least px sideways between two of `points` (the slim bars on screen) that are less than `tall` px
-- apart up and down, so could touch; nil when no two are.
function CounterCardRules.barRoom(points: { Vector2 }, tall: number): number?
	local least: number? = nil
	for i = 1, #points do
		for j = i + 1, #points do
			local apart = points[i] - points[j]
			local wide = math.abs(apart.X)
			if math.abs(apart.Y) < tall and (least == nil or wide < least) then
				least = wide
			end
		end
	end
	return least
end

-- (tagLevel) The px a slim bar is drawn with over its SLIM_SIZE.X studs, with `room` px between the nearest two bars
-- (barRoom) and a stud `perStud` px wide on screen: SLIM_PX.X, or as much less as keeps SLIM_GAP px between them,
-- never under SLIM_LEAST. A whole number, so a bar is redrawn only when it would show.
function CounterCardRules.slimPx(room: number?, perStud: number): number
	local most = CounterCardRules.SLIM_PX.X
	if room == nil or room ~= room or perStud ~= perStud then
		return most
	end
	local fits = room - CounterCardRules.SLIM_GAP - CounterCardRules.SLIM_SIZE.X * perStud
	return math.clamp(math.floor(fits), CounterCardRules.SLIM_LEAST, most)
end

-- (tagOneSize) The slim bar's size in whole px at the tag's `scale`, the same near and far.
function CounterCardRules.oneBar(scale: number): Vector2
	return Vector2.new(
		math.floor(CounterCardRules.ONE_BAR.X * scale + 0.5),
		math.floor(CounterCardRules.ONE_BAR.Y * scale + 0.5)
	)
end

function CounterCardRules.up(place: unknown, slim: boolean?): number
	if slim then
		return CounterCardRules.SLIM_UP
	end
	local even = type(place) == "number" and place % 2 == 0
	return CounterCardRules.UP + if even then CounterCardRules.STAGGER else 0
end

-- The mat's tint under the cat of an owner in `shirt`.
function CounterCardRules.matColor(shirt: Color3): Color3
	return shirt:Lerp(CREAM, CounterCardRules.MAT_WASH)
end

-- The mat's part name for counter `place`, or nil for a place that is not a whole number from 1.
function CounterCardRules.matName(place: unknown): string?
	if type(place) ~= "number" or place < 1 or place % 1 ~= 0 then
		return nil
	end
	return `{CounterCardRules.MAT_PREFIX}{place}`
end

-- (issue 2614) How the name of place `place`'s mat ends on every plot and on the wall counter
-- ("CleanACat_Area_SpaPlotInside_CounterMat3", "CleanACat_Area_SpaCounterWall_CounterMat3"): matName is the big
-- plot's only, so the walk-in spa's mats were never found. Nil for a place that is not a whole number from 1.
function CounterCardRules.matSuffix(place: unknown): string?
	if type(place) ~= "number" or place < 1 or place % 1 ~= 0 then
		return nil
	end
	return `_CounterMat{place}`
end

-- Whether a part called `name` is place `place`'s mat.
function CounterCardRules.isMat(name: string, place: unknown): boolean
	local suffix = CounterCardRules.matSuffix(place)
	return suffix ~= nil and string.sub(name, -#suffix) == suffix
end

return table.freeze(CounterCardRules)
