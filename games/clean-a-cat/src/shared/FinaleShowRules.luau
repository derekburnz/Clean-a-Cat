--!strict
-- FinaleShowRules (switch finaleShow, issue 5136; needs questFinale). Derek, 2026-12-29: "make it show a quick scene
-- of the spa upgrading and going to tier 3 with the text make the best spa (only showing tier 3 and busy with tons of
-- cosmetics for the scene their actual spa doesn't change to that stage) so they can see what they are trying to go
-- for". The final scene after Main Quest 10 then shows a dream spa in place of the player's own: the same building at
-- Level 3 with every build, a full set of looks, three helpers, customers and cats. This module says what stands in it
-- and what the server and the player's device call it; Pure, so tests/specs/FinaleShowRules.spec.luau covers it.
local FinaleShowRules = {}

FinaleShowRules.FLAG = "finaleShow"
FinaleShowRules.GUI = "FinaleShow" -- the ScreenGui in the player's own PlayerGui the dream spa comes in (theirs alone)
FinaleShowRules.MODEL = "FinaleShowSpa"
FinaleShowRules.PARTS = "Parts" -- on the ScreenGui: how many parts it holds, so the device knows it has them all
FinaleShowRules.WAVE = "Wave" -- on a piece: which wave of the upgrade it comes in with; none: there from the start
FinaleShowRules.WAS = "Was" -- on a painted part: its plain colour, before the looks
FinaleShowRules.HOP = "Hop" -- on a cat that hops for joy, one after the other
FinaleShowRules.UP = 900 -- studs over the town its stage is: nothing real is near its cameras
FinaleShowRules.WAIT = 6 -- seconds the scene waits for the dream spa to arrive before it shows the real one
FinaleShowRules.PER_FRAME = 60 -- parts put on the stage, or thrown away, in one frame (a piece is never split)
FinaleShowRules.KEEP = 60 -- seconds the server keeps it after the scene began, so a slow device is not cut off

-- The waves of the upgrade, first to last: Level 2's pieces, Level 3's, the sign over the door.
FinaleShowRules.WAVES = 3
FinaleShowRules.SIGN_WAVE = 3

-- The street part of the scene, in seconds from its start: when each wave starts to fall, how long a piece falls, and
-- how far. The paint comes with the second wave: Level 3's.
FinaleShowRules.FIRST = 0.3
FinaleShowRules.EVERY = 0.45
FinaleShowRules.DROP = 0.35
FinaleShowRules.FALL = 7 -- studs
FinaleShowRules.PAINT_WAVE = 2
FinaleShowRules.STREET = 1.9 -- then the cut to the inside
FinaleShowRules.ROOM = 3.3

-- Where the spa's own frame is on the stage.
function FinaleShowRules.stage(): CFrame
	return CFrame.new(0, FinaleShowRules.UP, 0)
end

-- How far through its fall (0 to 1) wave `wave` is `t` seconds in; nil before it comes.
function FinaleShowRules.fall(wave: number, t: number): number?
	local into = t - FinaleShowRules.FIRST - (wave - 1) * FinaleShowRules.EVERY
	return if into < 0 then nil else math.min(into / FinaleShowRules.DROP, 1)
end

-- How high a hopping cat is, 0 to 1, `t` seconds in; cat number `index` starts a little after the one before.
function FinaleShowRules.hop(index: number, t: number): number
	local u = (t * 0.9 + index * 0.37) % 1 -- a hop, then a rest of the same length
	return if u < 0.5 then math.sin(u * 2 * math.pi) else 0
end

-- The camera's way in each shot: where it stands and what it looks at, from the start to the end of the shot, in the
-- spa's own frame.
export type Way = { from: Vector3, to: Vector3, look: Vector3, lookTo: Vector3 }
FinaleShowRules.WAYS = table.freeze({
	street = table.freeze({
		from = Vector3.new(-12, 8, -45),
		to = Vector3.new(-8, 7.5, -42),
		look = Vector3.new(0, 7.5, -17),
		lookTo = Vector3.new(0, 7.5, -17),
	}) :: Way,
	room = table.freeze({
		from = Vector3.new(16, 12, -9),
		to = Vector3.new(9, 11, -11),
		look = Vector3.new(-3, 4.5, 14),
		lookTo = Vector3.new(-3, 4.5, 14),
	}) :: Way,
}) :: { [string]: Way }

-- The camera `u` (0 to 1) along `shot`, on the stage.
function FinaleShowRules.pose(shot: string, u: number): CFrame
	local way = FinaleShowRules.WAYS[shot]
	return FinaleShowRules.stage()
		* CFrame.lookAt(way.from:Lerp(way.to, u), way.look:Lerp(way.lookTo, u))
end

-- The ground round the spa: size, middle and colours (summer, winter), under the plot's own floor.
export type Slab = { size: Vector3, at: Vector3, color: Color3, winter: Color3 }
FinaleShowRules.GROUND = table.freeze({
	table.freeze({
		size = Vector3.new(500, 1, 500),
		at = Vector3.new(0, -0.7, 0),
		color = Color3.fromRGB(127, 196, 110),
		winter = Color3.fromRGB(238, 244, 250),
	}) :: Slab,
	table.freeze({
		size = Vector3.new(500, 1, 14),
		at = Vector3.new(0, -0.6, -30),
		color = Color3.fromRGB(226, 214, 196),
		winter = Color3.fromRGB(226, 220, 214),
	}) :: Slab,
}) :: { Slab }

-- The wave a show piece that first stands at `tier` comes in with; nil for one that stands from Level 1.
function FinaleShowRules.waveOf(tier: number?): number?
	if tier == nil or tier <= 1 then
		return nil
	end
	return math.min(tier - 1, FinaleShowRules.SIGN_WAVE - 1)
end

-- The looks it wears, all from the Looks window. Royal hangs its own crown, lanterns and banners.
FinaleShowRules.LOOKS = table.freeze({ "Royal" }) :: { string }

FinaleShowRules.TUB = "CleanACat_Station_Tub_Gold"
FinaleShowRules.DOOR = "CleanACat_Area_BackDoorShut"
FinaleShowRules.HELPERS = 3

-- Who stands at the counter, each with their cat on it: the plot's counter place, the customer, the cat.
export type Guest = { place: number, who: string, cat: string }
FinaleShowRules.GUESTS = table.freeze({
	table.freeze({ place = 1, who = "Bea", cat = "Ginger" }) :: Guest,
	table.freeze({ place = 2, who = "Theo", cat = "Galaxy" }) :: Guest,
	table.freeze({ place = 3, who = "Juno", cat = "Bubblegum" }) :: Guest,
	table.freeze({ place = 4, who = "Mo", cat = "Frosty" }) :: Guest,
	table.freeze({ place = 5, who = "Pearl", cat = "Honeycomb" }) :: Guest,
}) :: { Guest }
FinaleShowRules.TUB_CAT = "Aurora"
FinaleShowRules.WINDOW_CATS = table.freeze({ "Cotton", "Peanut", "Blueberry" }) :: { string } -- on the waiting seats
FinaleShowRules.STAND_CATS = table.freeze({ "Cherry", "Lavender", "Comet" }) :: { string }

-- The cats on the wash floor, in the plot's own frame (the front door looks along -Z), each turned `yaw` degrees.
export type Floor = { model: string, x: number, z: number, yaw: number }
local function floor(model: string, x: number, z: number, yaw: number): Floor
	return table.freeze({ model = model, x = x, z = z, yaw = yaw }) :: Floor
end
FinaleShowRules.FLOOR_SCALE = 1.3
FinaleShowRules.FLOOR = table.freeze({
	floor("CleanACat_Pet_King", -4, 11, -12),
	floor("CleanACat_Cat_Sunbeam_Loaf_Lite", -10.5, 7, 25),
	floor("CleanACat_Cat_Cotton_Loaf_Lite", -15, 14, -30),
	floor("CleanACat_Cat_Sapphire_Loaf_Lite", 13, 9, 20),
	floor("CleanACat_Cat_Cherry_Loaf_Lite", -18.5, 5, -15),
}) :: { Floor }

return table.freeze(FinaleShowRules)
