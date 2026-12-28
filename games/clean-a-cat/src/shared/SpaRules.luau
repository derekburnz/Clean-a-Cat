--!strict
-- SpaRules: the pure rules of one cat's visit, in order: scrub it clean, brush it fluffy, pick a bow, take the
-- photo and get paid. No Roblox calls, so specs cover it. SpaService (server) holds one Cat per player and is the
-- only thing that pays; the client follows along for feel and the server checks every step.
-- Numbers are draft tuning from the first session plan.

local SpaRules = {}

SpaRules.BRUSH_STROKES = 3 -- strokes that fluff the cat
SpaRules.MIN_STROKE_GAP = 0.2 -- client only: seconds between strokes it reports. The server does not time strokes
-- (packets can arrive bunched); its rate limit bounds them instead.
SpaRules.MIN_VISIT_SECONDS = 15 -- the photo pays no sooner than this after the cat arrived, about an honest visit.
-- An earlier photo is not refused: it pays when the time is up, so a quick player only waits a moment.
SpaRules.PHOTO_COINS = 10 -- draft: a common cat's pay; tips arrive with customers
SpaRules.BOWS = table.freeze({ "BowPink", "BowMint", "BowSky" }) -- the three bows; Assets.CleanACat_Bow_<Pink|Mint|Sky>

export type Stage = "dirty" | "clean" | "fluffed" | "styled" | "done"

-- Stages in visit order, so the client can tell whether the server is behind it.
SpaRules.STAGE_ORDER =
	table.freeze({ dirty = 1, clean = 2, fluffed = 3, styled = 4, done = 5 }) :: { [string]: number }

export type Cat = {
	id: number,
	stage: Stage,
	arrivedAt: number,
	strokes: number,
	lastStrokeAt: number,
	bow: string?,
	photoTaken: boolean, -- the photo was asked for and is waiting for MIN_VISIT_SECONDS to pass
	kind: string?, -- a customer's cat (CatRules.ROSTER name); nil for the prototype's anonymous cat
	stray: boolean, -- a stray: nobody pays for it and it moves into the display window once clean
	brushStrokes: number, -- strokes this cat's brushing takes: BRUSH_STROKES, fewer with the Pro Brush (#267)
	needs: { string }?, -- a customer's cat or stray: what it needs, rolled once (CatRules.rollNeeds, #267)
	mascot: boolean?, -- the opening's kitten (SudsRules, #285): no bows, and nobody pays for him
	dirt: number?, -- a customer's cat or stray: its dirt level, 1 to 4 (DirtRules, switch dirtLevels)
	early: boolean?, -- a customer's cat taken early in its heart bar (HeartRules, switch heartBar)
	heartLeft: number?, -- the share of its heart bar left when it was picked up, 0 to 1 (FiveStarRules, switch fiveStars)
	washFrom: number?, -- os.clock() when the cat went into the tub, for the wash grade (HeartRules)
	washSeconds: number?, -- the hand work: from the tub to the bow pick, which ends the last hand step
	firstStrokeAt: number?, -- server only (switch washTimeFloor): os.clock() of the first counted brush stroke
	rushed: boolean?, -- server only (switch washTimeFloor): a hop came faster than a hand can (WashTimingRules)
	tutorial: boolean?, -- one of a new spa's first customers: always 3 stars (HeartRules.TUTORIAL_STARS_CUSTOMERS)
	special: boolean?, -- a special visitor's cat (SpecialRules): its wash may leave a crate
	supply: string?, -- the spa supply on this wash from the tub on (SupplyRules.SOAP), spent when the wash pays
	shampooed: boolean?, -- server only (shampooGoal): a Bubble Shampoo use was spent on this wash's pay
	fluffedAt: number?, -- server only (switch perfumeBeat): os.clock() when the last brush stroke counted
	beat: { perfect: number, good: number }?, -- server only (switch perfumeBeat): the perfume's circles, taken once
}

function SpaRules.newCat(id: number, now: number): Cat
	return {
		id = id,
		stage = "dirty",
		arrivedAt = now,
		strokes = 0,
		lastStrokeAt = -math.huge,
		bow = nil,
		photoTaken = false,
		kind = nil,
		stray = false,
		brushStrokes = SpaRules.BRUSH_STROKES,
	}
end

-- The scrub is done. True when the cat moves from dirty to clean.
function SpaRules.scrubbed(cat: Cat): boolean
	if cat.stage ~= "dirty" then
		return false
	end
	cat.stage = "clean"
	return true
end

-- May the player's cat be swapped for a new one at `now`? Only once it is done, or once a whole visit's time
-- (MIN_VISIT_SECONDS) has passed since it arrived. A free swap mid-visit would let a script skip cheap cats and
-- serve only rare ones (issue #164); waiting a visit's time for a cat that pays nothing makes skipping a loss.
function SpaRules.canReplace(cat: Cat, now: number): boolean
	return cat.stage == "done" or now - cat.arrivedAt >= SpaRules.MIN_VISIT_SECONDS
end

-- Puts an unfinished cat back to dirty for the same visit: same id, kind and arrival time, so the photo still
-- waits from when it first arrived and nothing is rolled again. Used when the client asks for a cat too soon
-- (it lost its place, for example after the plot moved) and the cat may not be swapped yet.
function SpaRules.restart(cat: Cat)
	cat.stage = "dirty"
	cat.strokes = 0
	cat.lastStrokeAt = -math.huge
	cat.firstStrokeAt = nil
	cat.rushed = nil
	cat.fluffedAt, cat.beat = nil, nil
	cat.bow = nil
	cat.photoTaken = false
end

-- One brush stroke landed. Returns (counted, fluffed): counted is false for a stroke out of order; fluffed is
-- true on the stroke that finishes the brushing.
function SpaRules.brushStroke(cat: Cat, now: number): (boolean, boolean)
	if cat.stage ~= "clean" then
		return false, false
	end
	cat.strokes += 1
	cat.lastStrokeAt = now
	if cat.strokes >= cat.brushStrokes then
		-- The kitten skips the bows: his collar at the naming is his style moment, so he is ready for the photo.
		cat.stage = if cat.mascot then "styled" else "fluffed"
		return true, true
	end
	return true, false
end

function SpaRules.isBow(bowId: string): boolean
	return table.find(SpaRules.BOWS, bowId) ~= nil
end

-- The player picked a bow. True when it is a known bow and the cat is fluffed.
function SpaRules.pickBow(cat: Cat, bowId: string): boolean
	if cat.stage ~= "fluffed" or not SpaRules.isBow(bowId) then
		return false
	end
	cat.bow = bowId
	cat.stage = "styled"
	return true
end

-- The player asked for the photo of a styled cat. Returns the seconds until it may pay (0 means now), or nil
-- when the cat is not ready for a photo or one is already waiting.
-- (switch photoBeat, issue 3736) `beat`: a tutorial customer or Suds waits PhotoBeatRules' shorter visit.
local function minVisit(cat: Cat, beat: boolean?): number
	local PhotoBeatRules = require(script.Parent:WaitForChild("PhotoBeatRules"))
	return PhotoBeatRules.minVisit(
		beat == true,
		cat.tutorial == true or cat.mascot == true,
		SpaRules.MIN_VISIT_SECONDS
	)
end

function SpaRules.askPhoto(cat: Cat, now: number, beat: boolean?): number?
	if cat.stage ~= "styled" or cat.photoTaken then
		return nil
	end
	cat.photoTaken = true
	return math.max(0, cat.arrivedAt + minVisit(cat, beat) - now)
end

-- Pays the photo. Returns PHOTO_COINS once, for a styled cat whose photo was asked for and that arrived at least
-- MIN_VISIT_SECONDS ago; 0 otherwise.
function SpaRules.photo(cat: Cat, now: number, beat: boolean?): number
	if cat.stage ~= "styled" or not cat.photoTaken or now - cat.arrivedAt < minVisit(cat, beat) then
		return 0
	end
	cat.stage = "done"
	return SpaRules.PHOTO_COINS
end

-- (switch photoSure, issue 4440) Seconds a photo that was asked for still has to wait, or nil when none waits. The
-- held photo's timer can end a hair before the visit is long enough by the clock (rounding); photo() then pays
-- nothing and nothing asks again, so SpaService waits this long and pays then. Never under PHOTO_AGAIN, so a wait too
-- small to move the clock cannot come round again and again.
SpaRules.PHOTO_SURE_FLAG = "photoSure"
SpaRules.PHOTO_AGAIN = 0.05
function SpaRules.photoLeft(cat: Cat, now: number, beat: boolean?): number?
	if cat.stage ~= "styled" or not cat.photoTaken then
		return nil
	end
	return math.max(SpaRules.PHOTO_AGAIN, cat.arrivedAt + minVisit(cat, beat) - now)
end

-- Customers waiting at the door (SpaService keeps the line this long).
SpaRules.QUEUE_SIZE = 3
-- The longest the line can be (bench.size with every tub built, switch benchGrow): what a client takes from the server.
SpaRules.MAX_QUEUE = 6
SpaRules.BENCH_FLAG = "benchGrow"
-- (issue 1247, Derek 2026-11-30: "only 3 customers really show up max when it should be 6") Once the tutorial is over
-- the bench holds MAX_QUEUE, built tubs or not (tuning bench.size, Design 2026-11-30). It draws the line the way
-- benchGrow does, so either one turns the bigger bench on (SpaRules.benchOn).
SpaRules.SIX_FLAG = "benchSix"
SpaRules.BENCH_ATTRIBUTE = "BenchSize" -- Player attribute: the player's bench places now (switch benchGrow)

-- bench.tutorialSize (switch tutorialBench, Design-Agent 2026-11-26): until the tutorial ends the line holds 1
-- customer, then 2 from 2:00 of play; the tutorial ends at 2:45 with the Index tip (GDD first session timeline), and
-- the bench takes its own size from then. Play time, not the first serve: the first customer comes at about 1:00.
SpaRules.TUTORIAL_BENCH_FLAG = "tutorialBench"
SpaRules.TUTORIAL_TWO_AT = 2 * 60 -- seconds of play
SpaRules.TUTORIAL_ENDS_AT = 2 * 60 + 45

-- The tutorial's line after `played` seconds of play, or nil once the tutorial has ended.
function SpaRules.tutorialBench(played: number): number?
	if played >= SpaRules.TUTORIAL_ENDS_AT then
		return nil
	end
	return if played < SpaRules.TUTORIAL_TWO_AT then 1 else 2
end

-- Whether the bench can hold more than QUEUE_SIZE: benchGrow or benchSix on.
function SpaRules.benchOn(isOn: (string) -> boolean): boolean
	return isOn(SpaRules.BENCH_FLAG) or isOn(SpaRules.SIX_FLAG)
end

-- The bench's places as a client sees them: the server's BenchSize while benchGrow is on, else QUEUE_SIZE.
function SpaRules.benchSize(raw: unknown, benchOn: boolean): number
	if not benchOn or type(raw) ~= "number" or raw ~= raw then
		return SpaRules.QUEUE_SIZE
	end
	return math.clamp(math.floor(raw), 1, SpaRules.MAX_QUEUE)
end

-- Moves the customer at `index` to the front of the door line, keeping the others in order (switch queuePick).
-- Only a reorder: no customer is added, removed or rerolled. False for the front or an index outside the line.
-- Generic, so FigureService can move a customer's look the same way as their cat.
function SpaRules.pickNext<T>(queue: { T }, index: number): boolean
	if index < 2 or index > #queue or index ~= math.floor(index) then
		return false
	end
	local picked = table.remove(queue, index)
	table.insert(queue, 1, picked :: T)
	return true
end

-- How many of a cat's `total` tangles are gone after `strokes` brush strokes of `needed` (BRUSH_STROKES when
-- nil): an even share per stroke, and all of them on the last stroke.
function SpaRules.tanglesGone(strokes: number, total: number, needed: number?): number
	local all = math.max(1, needed or SpaRules.BRUSH_STROKES)
	local done = math.clamp(math.floor(strokes), 0, all)
	return math.ceil(math.max(total, 0) * done / all)
end

return table.freeze(SpaRules)
