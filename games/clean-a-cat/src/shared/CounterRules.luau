--!strict
-- CounterRules: the waiting cats on the counter (issue 746, switch counterLine, with customers and customerCarry).
-- Derek, 2026-11-26: an open window at the desk where waiting customers put their cats on the table, so grabbing one
-- is easy, its patience bar shows, it stays obvious whose cat it is, and nobody walks to the back of the line.
--
-- Each customer as shown stands at their counter place (SpotCounter<place> on the plot, else their place in the line
-- as before) with their cat on the counter in front of them (SpotCounterCat<place>, else CAT_UP and CAT_FORWARD from
-- where they stand). The player takes any cat from its place (RequestTakeCat(place)); place 1 is the front, as
-- before. Another place takes that customer's cat at once, with what queuePick does: the customer and their order go
-- first. When a customer at the door already holds the next cat (customerCarry), that cat goes back on the counter at
-- the front of the line with a full heart bar, and the one taken is handed over instead. The line itself is not changed otherwise,
-- so heart bars, picks, the saved bench, the tutorial bench and the workers work as before.
-- Pure, so tests/specs/CounterRules.spec.luau covers it; SpaService, FigureService and CarryController use it.

local CounterRules = {}

CounterRules.FLAG = "counterLine"
CounterRules.SPOT_PREFIX = "SpotCounter" -- where customer <place> stands, outside the window facing in
CounterRules.CAT_SPOT_PREFIX = "SpotCounterCat" -- their cat on the counter top, in front of them
-- Their cat on the counter in the frame of where they stand (front -Z, y up from the floor), when the plot has no
-- SpotCounterCat<place>: about a counter's height, a little in front of them.
CounterRules.CAT_UP = 3.2 -- studs up from the floor
CounterRules.CAT_FORWARD = 2.4 -- studs in front of them
CounterRules.CAT_SCALE = 0.8 -- the cat on the counter, as in a carrier
CounterRules.CAT_NAME = "CounterCat" -- the cat's model under its customer's figure
-- On that model, for Design's card over it and the take prompt.
CounterRules.PLACE_ATTRIBUTE = "CounterPlace" -- its place at the counter, the same index as the CustomerQueue card
-- Where the cat sits on the counter, in the world (issue 923): each device seats it there once its customer stands
-- on their mat (CustomerWalkController), whatever the walk or the figure's pivot did to it on the way.
CounterRules.SPOT_AT_ATTRIBUTE = "CounterSpotAt"
CounterRules.LOOK_ATTRIBUTE = "LineLook" -- its customer's look number (the figure carries the same one)
CounterRules.KIND_ATTRIBUTE = "CatKind"

-- (switch counterCrate, with counterLine) Derek, 2026-11-26: a customer walks up with their cat in its crate, sets the
-- crate on the counter, the cat walks out and sits, and the crate fades. The server only times it: on the CounterCat,
-- SET_ATTRIBUTE is when its customer reaches their counter place (the crate goes down) and READY_ATTRIBUTE that plus
-- SETTLE_SECONDS (the cat sits, the crate is gone), both Workspace:GetServerTimeNow(). Before READY_ATTRIBUTE the cat
-- cannot be taken. Motion-FX's Effects play the crate and the cat from these times; the carrier holds the cat again.
CounterRules.CRATE_FLAG = "counterCrate"
-- (switch helperSettle) helpers leave a counter cat alone until its customer has set it down (CounterRules.settled)
CounterRules.HELPER_SETTLE_FLAG = "helperSettle"
-- (switch counterDirt, issue 1171) the cat on the counter and in the carrier shows its own dirt level, as when held
CounterRules.DIRT_FLAG = "counterDirt"
CounterRules.SET_ATTRIBUTE = "CounterSetAt"
CounterRules.READY_ATTRIBUTE = "CounterReadyAt"
CounterRules.CRATE_SPOT_PREFIX = "SpotCounterCrate" -- the plot's spot for the set-down carrier's pivot at <place>
CounterRules.CRATE_SPOT_ATTRIBUTE = "CounterCrateSpot" -- CFrame on the CounterCat: where its carrier is set down
CounterRules.SETTLE_SECONDS = 2.4 -- about 0.5 s the crate down, 1.1 s the cat out and sitting, the crate fading 0.8 s

-- (switch carrierOneCat, issue 1475, with counterCrate) The cat in a customer's carrier is only there for the
-- set-down: each device copies the carrier, cat and all, when the crate goes down, and hides the real one from then
-- until a leave. So once the cat on the counter sits, the one in the carrier is a second full cat nobody sees (111
-- parts, about 660 on a full street). The server takes it out SPARE_GRACE after READY_ATTRIBUTE: the grace is for a
-- device whose customer arrived late, which plays its set-down that much later (Motion-FX's CounterCrate.shifted).
CounterRules.ONE_CAT_FLAG = "carrierOneCat"
CounterRules.SPARE_GRACE = 2
CounterRules.CARRIER_CAT_PREFIX = "CleanACat_Cat_" -- the carrier's own cat keeps its asset's name
CounterRules.PACKED_NAME = "PackedCat" -- the counter cat, back in the carrier for a leave

-- Which entry of the server's line the shown `place` is: with a cat at the door (`door`), place 1 is that cat (0)
-- and place p is entry p - 1; else place p is entry p. Nil past the line or for a place under 1.
function CounterRules.entryFor(place: number, door: boolean, length: number): number?
	local entry = if door then place - 1 else place
	if place < 1 or entry > length then
		return nil
	end
	return entry
end

-- Takes entry `index` (2 or more as an entry, or 1 without a cat at the door) out of `line` and `orders`, which move
-- together. With `back` (the kind and order of the cat at the door) that cat goes back to the front first, so the
-- customer is not lost and keeps their place. Returns the taken kind and order, or nil when `index` is not in the
-- line. Changes the tables in place.
function CounterRules.swapIn<K, O>(
	line: { K },
	orders: { O },
	index: number,
	back: { kind: K, order: O }?
): (K?, O?)
	if index < 1 or index > #line or #orders ~= #line then
		return nil, nil
	end
	local kind = table.remove(line, index)
	local order = table.remove(orders, index)
	if back then
		table.insert(line, 1, back.kind)
		table.insert(orders, 1, back.order)
	end
	return kind, order
end

-- Switch catBack (issue 1930, Derek 2026-12-06: "there should be some sort of way to drop cat instead of finishing it
-- incase someone grabbed the wrong one but don't have it be able to abuse this by rotating customers fast for better
-- cats"; Design-Agent's rule). A cat in the player's arms can go back to the counter (RequestCatBack). It goes back
-- to the place it was taken from with its own order, so its heart bar is where it would have been (it never stopped
-- and gains no time: Design's features/cat-back.md), and the cat that stood at the front before the take stands there
-- again: the line is as it was. Its place is kept while it is in the arms (the line is one shorter), so nobody new is
-- called by a take and a put back, and no cat is rolled again.
CounterRules.BACK_FLAG = "catBack"

-- Puts the held cat (`held`) back into `line` and `orders` at entry `entry`, the entry it was taken from, and takes
-- the front entry out again: the cat that went to the front at the take (`front`, its order as swapIn put it there).
-- Returns that cat's kind and order, for the caller to hold at the door as before. Nil, nil with nothing changed
-- when the take was of the front cat itself (`entry` or `front` nil) or the front is no longer that cat (a helper
-- took it, or it left): then the held cat is simply the one at the door again.
function CounterRules.backIn<K, O>(
	line: { K },
	orders: { O },
	held: { kind: K, order: O },
	entry: number?,
	front: O?
): (K?, O?)
	if entry == nil or front == nil or entry < 1 or #orders ~= #line or orders[1] ~= front then
		return nil, nil
	end
	local kind = table.remove(line, 1)
	local order = table.remove(orders, 1)
	local at = math.clamp(math.floor(entry), 1, #line + 1)
	table.insert(line, at, held.kind)
	table.insert(orders, at, held.order)
	return kind, order
end

-- How many customers may wait with `size` places while the next cat is `where` ("door", "arms" or nil): the cat at
-- the door has the first place, and with `back` (catBack) a cat in the arms keeps its place too.
function CounterRules.waiting(size: number, where: string?, back: boolean?): number
	if where == "door" or (back and where == "arms") then
		return math.max(size - 1, 0)
	end
	return size
end

-- When a cat's crate goes down and when it can be taken: `arriveAt` is when its customer reaches their counter place,
-- nil when they stand there already (then both are `now`, so the cat already sits there and no crate shows).
function CounterRules.settleTimes(arriveAt: number?, now: number): (number, number)
	if arriveAt == nil or arriveAt <= now then
		return now, now
	end
	return arriveAt, arriveAt + CounterRules.SETTLE_SECONDS
end

-- (switch carrierOneCat) Seconds from `now` until the cat in the carrier can go, for a counter cat set down at `setAt`
-- and sitting at `readyAt`. 0 when both are the same time: no set-down plays for a customer drawn at their place.
-- A `newcomer` (WalkFile) with both the same still gets a whole set-down on each device (CounterCrate.span).
function CounterRules.spareWait(
	setAt: number,
	readyAt: number,
	now: number,
	newcomer: boolean?
): number
	local sits = readyAt
	if readyAt <= setAt then
		if not newcomer then
			return 0
		end
		sits = setAt + CounterRules.SETTLE_SECONDS
	end
	return math.max(sits + CounterRules.SPARE_GRACE - now, 0)
end

-- Whether `name` is the carrier's own cat (not the counter cat packed back in for a leave).
function CounterRules.isCarrierCat(name: string): boolean
	return string.sub(name, 1, #CounterRules.CARRIER_CAT_PREFIX) == CounterRules.CARRIER_CAT_PREFIX
end

-- Whether a cat whose READY_ATTRIBUTE is `readyAt` can be taken at `now`. A cat with none (counterCrate off, or drawn
-- before it) can.
function CounterRules.settled(readyAt: unknown, now: number): boolean
	return type(readyAt) ~= "number" or now >= readyAt
end

-- (switch takeOnSit, issue 3217, round 6 of the wash loop polish) The player's own take need not wait for the crate
-- to fade: the cat is out and sitting TAKE_EARLY seconds before READY_ATTRIBUTE (Effects/CounterCrate: out at 1.85 s
-- of the 2.4), and the rest is only the empty crate fading. Helpers, the cards and the
-- line's walks keep the whole wait (CounterRules.settled).
CounterRules.TAKE_EARLY_FLAG = "takeOnSit"
CounterRules.TAKE_EARLY = 0.5

-- Whether the player can take a cat whose READY_ATTRIBUTE is `readyAt` at `now`: with `early` (switch takeOnSit)
-- TAKE_EARLY seconds sooner than CounterRules.settled.
function CounterRules.takeable(readyAt: unknown, now: number, early: boolean?): boolean
	return CounterRules.settled(readyAt, if early then now + CounterRules.TAKE_EARLY else now)
end

-- When that is: `readyAt` itself, TAKE_EARLY sooner with `early`; anything but a number as it is.
function CounterRules.takeAt(readyAt: unknown, early: boolean?): unknown
	if type(readyAt) == "number" and early then
		return readyAt - CounterRules.TAKE_EARLY
	end
	return readyAt
end

-- (switch counterGrow, issues 2000 and 1982; Derek on dev, 2026-12-07: "locked counter places are obvious") In the
-- walk-in spa the counter is built of one piece a place (Model-Agent): child Models whose names end
-- "_CounterPlace<i>" (body, top and front panels), "_CounterPlace<i>_Barrier" and the mat "_CounterMat<i>". A place
-- the spa has not bought yet is not there at all: the server takes its three pieces out of the plot and puts them
-- back when the Counter step is built, so the counter is as long as the line it can hold. The pickup end
-- ("_Counter", "_Counter_Barrier") always stands.
CounterRules.GROW_FLAG = "counterGrow"

-- The counter place a plot piece called `name` belongs to, or nil for any other piece.
function CounterRules.pieceOf(name: string): number?
	local place = string.match(name, "_CounterPlace(%d+)$")
		or string.match(name, "_CounterPlace(%d+)_Barrier$")
		or string.match(name, "_CounterMat(%d+)$")
	local number = if place then tonumber(place) else nil
	if number == nil or number < 1 or number ~= math.floor(number) then
		return nil
	end
	return number
end

-- (switch counterWall, issue 2579) Whether a piece of the plot called `name` is part of the plot's own counter: a
-- place's piece (pieceOf), the pickup end, its bell, its barrier or the pickup mat. PlotService takes these out when
-- the wall counter stands in their place.
function CounterRules.plotOwn(name: string): boolean
	return CounterRules.pieceOf(name) ~= nil
		or string.match(name, "_Counter$") ~= nil
		or string.match(name, "_Counter_Decor$") ~= nil
		or string.match(name, "_Counter_Barrier$") ~= nil
		or string.match(name, "_PickupMat$") ~= nil
end

-- (switch counterWall) Whether the plot's Attachment `name` is one of its own counter's spots (the places, the cats,
-- the crates, the Counter line's spot, the pickup end and the two sign spots): the wall counter brings its own.
function CounterRules.plotOwnSpot(name: string): boolean
	return string.match(name, "^SpotCounter") ~= nil
		or string.match(name, "^SpotPickup") ~= nil
		or name == "SpotDropOffSign"
end

-- (switch counterJump, issue 3771) Derek, 2026-12-21: "i should be able to jump over my own counter not invisible
-- barriers". Every counter piece carried an invisible box 13.6 studs tall ("_Counter_Barrier" on the pickup end,
-- "_CounterPlace<i>_Barrier" on each place) that stopped a jump in mid air. With the switch on the server lets players
-- through those boxes (CounterJumpService); the counter's own body and top stay solid, so a jump lands on the top.
CounterRules.JUMP_FLAG = "counterJump"

-- Whether a plot piece called `name` is one of the counter's invisible barrier boxes: the plot counter's pickup end
-- and places, and the wall counter's (counterWall, issue 2579), whose pickup end is the model's own "_Barrier".
function CounterRules.isBarrier(name: string): boolean
	return string.match(name, "_Counter_Barrier$") ~= nil
		or string.match(name, "_CounterPlace%d+_Barrier$") ~= nil
		or string.match(name, "_SpaCounterWall_Barrier$") ~= nil
end

-- Whether the piece of `place` stands when the counter has `places` places. A count that is not a number shows all.
function CounterRules.pieceShown(place: number, places: number?): boolean
	if places == nil or places ~= places then
		return true
	end
	return place <= places
end

-- (switch emptyMatHide, issue 3131) Derek, 2026-12-13, on the page video: "there's a beige, looks like a spot for cat
-- that's not in use. I think we can just remove that." A place's cream mat ("_CounterMat<i>") shows only while a cat
-- sits at that place: CounterMatService sets the mat part's Transparency to 1 while its place is empty and back to
-- the part's own (kept in MAT_OWN_ATTRIBUTE) when a customer sets their cat down. The counterCards tint (colour) and
-- the counterGrow removal (parent) are left alone.
CounterRules.EMPTY_MAT_FLAG = "emptyMatHide"
CounterRules.MAT_OWN_ATTRIBUTE = "EmptyMatOwnTransparency"

-- (switch matStay, issue 4192) Derek, 2026-12-23, in a bug run: "the mats the cats are sitting on the counter
-- disappearing looks weird they should just always have a mat place on counter for all possible slots". This replaces
-- his call above: while matStay is on no mat is hidden, so every place the counter has shows its mat, with a cat on
-- it or not. A place not bought yet has no piece at all (counterGrow), and its mat comes back with its piece. No new
-- parts: the mats are the plot models' own.
CounterRules.MAT_STAY_FLAG = "matStay"

-- Whether empty places' mats are hidden now: only with emptyMatHide on (`hideOn`) and matStay off (`stayOn`).
function CounterRules.matsHide(hideOn: boolean, stayOn: boolean): boolean
	return hideOn and not stayOn
end

-- The place a mat part called `name` lies at, or nil for any piece that is not a place's mat.
function CounterRules.matPlace(name: string): number?
	if string.match(name, "_CounterMat%d+$") == nil then
		return nil
	end
	return CounterRules.pieceOf(name)
end

-- The cats on the counter under `folder` (the plot's customers), each with its place. (switch photoMove, issue 5192)
-- `quick`: a counter cat is a direct child of its customer, so one look per customer finds them all. Without it every
-- part of every customer is read, about 28 ms as the wash's result card opened with a full line at the counter.
function CounterRules.catsIn(folder: Instance, quick: boolean): { [Model]: number }
	local found: { [Model]: number } = {}
	if quick then
		for _, figure in folder:GetChildren() do
			local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
			local place: unknown = if cat
				then cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
				else nil
			if cat and cat:IsA("Model") and type(place) == "number" then
				found[cat :: Model] = place
			end
		end
		return found
	end
	for _, item in folder:GetDescendants() do
		local place: unknown = item:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
		if item:IsA("Model") and item.Name == CounterRules.CAT_NAME and type(place) == "number" then
			found[item :: Model] = place
		end
	end
	return found
end

-- The place a counter cat with PLACE_ATTRIBUTE `place` and SET_ATTRIBUTE `setAt` sits at by `now`, or nil while it has
-- no place (packed, taken) or its customer has not set it down yet. A cat with no set-down time (counterCrate off,
-- or drawn at its place) sits from the start.
function CounterRules.seatedPlace(place: unknown, setAt: unknown, now: number): number?
	if type(place) ~= "number" or place < 1 or place % 1 ~= 0 then
		return nil
	end
	if type(setAt) == "number" and now < setAt then
		return nil
	end
	return place
end

-- (switch backClear, issue 3344; Derek on live 2026-12-16: "the dropping cat bugs out counter a little bit sometimes if
-- done too soon") After a take the line steps up STEP_UP_DELAY later. A put back after that drew the returning
-- customer at their place at once, inside the one who had stepped up into it. With backClear the others step back at
-- once and the returning customer is drawn when their place is clear: BACK_CLEAR studs from everyone walking away.
CounterRules.BACK_CLEAR_FLAG = "backClear" -- (issue 4428) was BACK_FLAG too, which hid catBack's
CounterRules.BACK_CLEAR = 2 -- studs, flat: two customers' middles this far apart never overlap
CounterRules.BACK_MAX = 2.5 -- seconds the returning customer waits at most
CounterRules.BACK_STEP = 0.05 -- seconds between the moments backWait looks at

export type Mover = {
	from: Vector3, -- where they stand now
	to: Vector3, -- where their walk ends
	seconds: number, -- how long the walk takes, setting off now
}

-- Seconds until the place at `mat` is clear of every one of `movers`: each walks a straight line from `from` to `to`
-- over `seconds`, `ease` giving the share of the way at a share of the time (WalkRules.eased; nil: steady). 0 when
-- nobody is in the way; at most BACK_MAX. Pure.
function CounterRules.backWait(
	mat: Vector3,
	movers: { Mover },
	ease: ((number, number) -> number)?
): number
	local most = 0
	for _, mover in movers do
		local function gap(t: number): number
			local share = if mover.seconds > 0 then math.clamp(t / mover.seconds, 0, 1) else 1
			local along = if ease then ease(share, mover.seconds) else share
			local at = mover.from:Lerp(mover.to, along)
			return Vector3.new(at.X - mat.X, 0, at.Z - mat.Z).Magnitude
		end
		local t = 0
		while gap(t) < CounterRules.BACK_CLEAR and t < CounterRules.BACK_MAX do
			if t >= mover.seconds then
				t = CounterRules.BACK_MAX -- their walk ends in the way: wait the longest
				break
			end
			t += CounterRules.BACK_STEP
		end
		most = math.max(most, t)
	end
	return math.min(most, CounterRules.BACK_MAX)
end

return table.freeze(CounterRules)
