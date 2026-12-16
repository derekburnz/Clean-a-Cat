--!strict
-- CarryRules: carrying a customer's cat from the door to the tub (switch customerCarry, claim #406). The owner's dev
-- note of 2026-11-25: "take it from customer and walk it over to the bathtub and when you put it in tub thats when it
-- puts you into the minigame scene". With the switch on, the next customer's cat stays in its carrier with the front
-- customer until the player takes it (RequestTakeCat), and is in the tub only once the player puts it there
-- (RequestPlaceCat); then the wash starts as before (CatReady). Suds and strays still go straight to the tub.
--
-- The server owns where the cat is and says it with a Player attribute, so a client that missed a message, or joined
-- the carry late, still draws the right thing: ATTRIBUTE is "door" (with the customer) or "arms" (being carried), and
-- nil once the cat is in the tub. KIND_ATTRIBUTE names the cat (a CatRules kind) while ATTRIBUTE is set. Pure, so
-- tests/specs/CarryRules.spec.luau covers it.

local CarryRules = {}

CarryRules.FLAG = "customerCarry"
CarryRules.CUSTOMERS_FLAG = "customers"
CarryRules.ATTRIBUTE = "CarryCat"
CarryRules.KIND_ATTRIBUTE = "CarryKind"
CarryRules.DOOR = "door"
CarryRules.ARMS = "arms"
-- On the carrier's character, for every other player's game (switch carryShared, Motion-FX draws it): CHARACTER_CAT is
-- the ReplicatedStorage.Assets model of the cat in their arms and CHARACTER_HELD how it is held ("sit" or "loaf"); both
-- nil when the arms are empty. The carrier's own game draws theirs itself (CarryController, OpeningController).
CarryRules.CHARACTER_CAT = "CarryCat"
CarryRules.CHARACTER_HELD = "CarryHeld"
-- (switch heldDirt, issue 1153) the dirt level, 1 to 4, of the customer's cat in their arms; nil for any other
CarryRules.CHARACTER_DIRT = "CarryDirt"
CarryRules.DIRT_FLAG = "heldDirt"
-- (switch carrySize, issue 1266; Derek 2026-11-29: "cats get way too big when players or helpers pick them up") a held
-- cat keeps the size it had where it waited (CounterRules.CAT_SCALE): no CarryScale grow in the arms.
CarryRules.SIZE_FLAG = "carrySize"
CarryRules.SHARED_FLAG = "carryShared"
CarryRules.TAKE_REACH = 14 -- studs, flat, from the front customer's spot; the client's prompt reaches 10
CarryRules.PLACE_REACH = 16 -- studs, flat, from the tub's spot; the client's prompt reaches 10
-- (switch autoTubDrop, issue 2384, Derek 2026-12-08: "dropping off cat in tub happen automatically when nearby tub
-- with cat in arms no need to click tub") Walking this near the player's own tub with the cat in their arms puts it
-- in with no tap: CarryController asks the same RequestPlaceCat, well inside PLACE_REACH so the server never refuses
-- it for range. Once per carry: after an ask the player must step out past AUTO_REARM_REACH before it asks again.
CarryRules.AUTO_PLACE_FLAG = "autoTubDrop"
CarryRules.AUTO_PLACE_REACH = 7 -- studs, flat, from the tub's spot
-- (switch tubNoPill, issue 2595, Derek 2026-12-09: "no need to show the put in tub button") the walk-up drop runs
-- with this switch too, the tub's pill is not drawn (a prompt with PILL_HIDDEN set: PromptController skips it), and the
-- opening's kitten goes in the same way (OpeningController).
CarryRules.NO_PILL_FLAG = "tubNoPill"
CarryRules.PILL_HIDDEN = "PillHidden"
CarryRules.AUTO_REARM_REACH = 9 -- studs, flat: a step back out of the tub's reach before a second try
-- (switch nextCatCarry, issue 3127, Derek 2026-12-15: "the fun part of the game is meant to be the most polished
-- frictionless experience") Next cat on a customer's recap also fetches the next cat: the player walks up to the front
-- waiting cat, takes it (the same RequestTakeCat), and walks back to their own tub, where the cat goes in (the same
-- RequestPlaceCat). Any move of the stick or keys, a jump or a window opening hands control back at once.
CarryRules.NEXT_FLAG = "nextCatCarry"
CarryRules.FETCH_SECONDS = 20 -- a Next cat tap fetches a cat that reaches the door within this; else it lapses
CarryRules.TUB_STAND = 4 -- studs, flat, short of the tub's spot where the walk back stops (inside AUTO_PLACE_REACH)
CarryRules.WALK_GRACE = 2 -- seconds over a leg's walking time before the walk gives up and hands control back
CarryRules.MOVE_DEAD = 0.1 -- a stick or key move vector longer than this is the player walking
-- (switch loafCarry, issue 1138) Derek 2026-11-27: every carried cat lies in the arms as a loaf, like Suds, for the
-- player and for the helpers. A kind's held loaf is CleanACat_Cat_<Kind>_Dirty_Loaf (dirty, the take and the fetch)
-- and CleanACat_Cat_<Kind>_Loaf (clean, a helper's walk back); a kind with none still goes as its sitting body.
CarryRules.LOAF_FLAG = "loafCarry"
CarryRules.LOAF = "loaf"
CarryRules.SIT = "sit"

export type Where = "door" | "arms"
export type Held = "sit" | "loaf"

-- Whether a cat of `kind` is carried in from the door: a customer's cat (it has a kind, and is no stray and not the
-- opening's kitten) while both switches are on.
function CarryRules.carried(
	kind: string?,
	stray: boolean?,
	mascot: boolean?,
	isOn: (string) -> boolean
): boolean
	return isOn(CarryRules.FLAG)
		and isOn(CarryRules.CUSTOMERS_FLAG)
		and kind ~= nil
		and stray ~= true
		and mascot ~= true
end

-- Whether `at` is within `reach` studs of `spot`, along the ground (height is ignored: a jump never puts a player out
-- of reach).
function CarryRules.within(at: Vector3, spot: Vector3, reach: number): boolean
	local offset = at - spot
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= reach
end

-- (switch autoTubDrop) What the auto drop does for a player carrying a cat at `at`, with their tub at `tub`: "place"
-- (ask to put it in) when `armed` and within AUTO_PLACE_REACH; "rearm" when not armed (it already asked for this cat)
-- and out past AUTO_REARM_REACH; nil otherwise. Flat distances, like the server's check.
function CarryRules.autoPlace(at: Vector3, tub: Vector3, armed: boolean): ("place" | "rearm")?
	if armed then
		return if CarryRules.within(at, tub, CarryRules.AUTO_PLACE_REACH) then "place" else nil
	end
	return if CarryRules.within(at, tub, CarryRules.AUTO_REARM_REACH) then nil else "rearm"
end

-- (switch nextCatCarry) Whether a walk the game started stops now: the player moves the stick or keys (`move`, the
-- controls' move vector), jumps, or a window took the screen (`promptsOn` false: ProximityPromptService is off).
function CarryRules.walkStops(move: Vector3, jumping: boolean, promptsOn: boolean): boolean
	return move.Magnitude > CarryRules.MOVE_DEAD or jumping or not promptsOn
end

-- (switch nextCatCarry) Where a walk to `spot` along `corners` (the feet first, the spot last) ends: `stand` studs
-- short of the spot along the last leg, at the feet's height. A last leg already that short ends at its start (the
-- feet, or the corner before the spot).
function CarryRules.walkEnd(corners: { Vector3 }, stand: number): Vector3
	local last = corners[#corners]
	local before = corners[math.max(1, #corners - 1)]
	local feetY = corners[1].Y
	local leg = Vector3.new(before.X - last.X, 0, before.Z - last.Z)
	if leg.Magnitude <= stand then
		return Vector3.new(before.X, feetY, before.Z)
	end
	return Vector3.new(last.X, feetY, last.Z) + leg.Unit * stand
end

-- (switch nextCatCarry) Seconds a walk of `distance` studs at `speed` studs a second may take before it gives up.
function CarryRules.walkSeconds(distance: number, speed: number): number
	return distance / math.max(speed, 1) + CarryRules.WALK_GRACE
end

-- The Assets model a customer's cat of `kind` is carried as, and how it is held: with `loaf` (switch loafCarry) its
-- held loaf when Assets has one ("loaf"); else its sitting body, or its dirty body when it has none ("sit").
function CarryRules.modelName(
	kind: string,
	has: (string) -> boolean,
	loaf: boolean?
): (string, Held)
	local held = `CleanACat_Cat_{kind}_Dirty_Loaf`
	if loaf == true and has(held) then
		return held, "loaf"
	end
	local sit = `CleanACat_Cat_{kind}_Dirty_Sit`
	return if has(sit) then sit else `CleanACat_Cat_{kind}_Dirty`, "sit"
end

-- The Assets model a helper carries a cat of `kind` as (switch helperFetch): dirty on the fetch from the counter,
-- clean on the walk back. With `loaf` (switch loafCarry) its held loaf when Assets has one, else its sitting body.
function CarryRules.helperModelName(
	kind: string,
	clean: boolean,
	has: (string) -> boolean,
	loaf: boolean?
): (string, Held)
	local base = if clean then `CleanACat_Cat_{kind}` else `CleanACat_Cat_{kind}_Dirty`
	if loaf == true and has(`{base}_Loaf`) then
		return `{base}_Loaf`, "loaf"
	end
	return `{base}_Sit`, "sit"
end

-- Whether an Assets model name is a held loaf (a helper's client reads the carried name off the staff model).
function CarryRules.isLoaf(name: string): boolean
	return string.sub(name, -5) == "_Loaf"
end

-- The door line as the player sees it: while the cat is still with its customer at the door, that customer is at the
-- front, ahead of the line the server rolls the next cats from. Returns new tables.
function CarryRules.shownLine<T, N>(
	line: { T },
	needs: { N },
	where: Where?,
	kind: T?,
	kindNeeds: N?
): ({ T }, { N })
	local kinds, lists = table.clone(line), table.clone(needs)
	if where == CarryRules.DOOR and kind ~= nil then
		table.insert(kinds, 1, kind)
		table.insert(lists, 1, kindNeeds :: N)
	end
	return kinds, lists
end

return table.freeze(CarryRules)
