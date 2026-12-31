--!strict
-- FoamCoat: the Foam up step as a thick lather coat all over the cat (switch foamCoat, issue 2075). Derek, 2026-12-08:
-- "change the foam in our game to work more like this, not over face, lots all over, can see fur under a little bit".
-- Before, the step's foam was ScrubController's 14 puffs (PH_Suds) dropped at the rub spot, which read as bubbles
-- growing on top of the cat and its face.
--
-- With the switch on, a cat that carries Model-Agent's lather areas (twelve Models with LatherArea and LatherOrder,
-- PR 2083: backs, rumps, haunches, chest, front legs, a cap behind the face and a tail tuft) gets a coat of many
-- small white clumps laid over those areas' outer faces, close enough to overlap into lumpy foam, with a few gaps
-- left so a little fur shows. The areas themselves are flat slices, so they stay hidden and only carry the clumps
-- (no new model needed). Nothing is laid on the head's front: the head (ears and face) is a no-go box for every area
-- but the cap, and the cap keeps to its top face, inset so no clump hangs over the brow.
--
--   lather   the puffs still come as the player rubs (they are the step's bar), but stay hidden; each new one pops
--            in clumps round where it landed first and then the next areas in LatherOrder, so the coat spreads from
--            the soap over the whole body and is full when the bar is (BathFoamy shows any left)
--   bubbles  a tiny bubble drifts up from the coat now and then and pops, at most BUBBLES at once (phones too);
--            none with Reduced Motion
--   rinse    each puff the rinse pops (SudsPopped) washes the coat down to the share of puffs left, the highest
--            clumps first, the ones nearest the water before others at the same height, so it clears top to bottom;
--            the shake at the end and the photo clear what is left
--
-- A cat without the areas (Suds the kitten, a placeholder) keeps the old puffs. Client only and cosmetic: the clumps
-- never collide, catch a ray or touch, live in one Workspace folder (not in the cat, so its box never changes) and
-- are welded to the area slabs, so they turn with the cat. Only the client's own puffs are hidden; their count and
-- the rinse stay ScrubController's.
--
-- (switch foamWrap, issue 3336) Derek, 2026-12-16: "the foam always missing the same places and looks ugly". With
-- the switch on the coat no longer follows the twelve area slabs: Effects/FoamWrap scatters puffs of mixed sizes
-- over the cat's own blocks (body, head sides, top and back, legs, the whole tail), keeps them off the face with one
-- exact rule and off the ears, and trims for the part budget by size, never at random. The clumps ride the cat's own
-- parts. The layout is worked out in slices over a few frames (FoamWrap.plan's pause), so it never holds a frame;
-- puffs that land meanwhile are counted and shown the moment it is ready. Growing, bubbles and the rinse are the
-- same code as before. The why and the old coat's faults are at the top of Effects/FoamWrap.
--
--   FoamCoat.on() -> boolean
--   FoamCoat.wrap() -> boolean                   (foamWrap) the coat wraps the whole cat (Effects/FoamWrap)
--   FoamCoat.lift(r, sunk) -> number             pure: how far a clump's middle sits out from its slab's face
--   FoamCoat.tone(u, mint?) -> Color3            pure: the clump's off-white for a roll in [0, 1), or its mint
--   FoamCoat.fits(cat) -> boolean                 the cat has lather areas (the old foam stays off for it)
--   FoamCoat.start(cat)                           the Foam up step started (BathStart): watch for its puffs
--   FoamCoat.clearOf(cat) -> (world) -> number    (spotsFoam) studs from a place on him to where no foam is drawn:
--                                                 face, ears, props; 0 or less on one
--   FoamCoat.follow(cat, sides)                   (spotsFoam) before the step: the coat goes on and off spot by spot,
--   FoamCoat.spot(cat, side, index, on, at)       as told here: every clump belongs to one side, and to its nearest spot and those it lies on
--   FoamCoat.full(cat)                            he is covered (BathFoamy): every clump left pops in
--   FoamCoat.popped(cat, at, left)                one puff rinsed off (SudsPopped)
--   FoamCoat.clear(cat, now?)                     the shake or the end: the coat goes top first; `now`: this frame
--   FoamCoat.each(cat, fn)                        (ownerSpectateDirt, issue 4755) fn(key, part, at, size) for every
--                                                 clump on `cat` now: the part it rides, its place in that part's
--                                                 space, its size; `key` is the same table for as long as it is on
--   FoamCoat.clump(part, at, size, holder, who?)  one clump pops in on `part`; FoamCoat.melt(clump, delay) takes it.
--                                                 `who` washes (else this device's player): (shampooOn, issue 5159)
--                                                 mint while their Bubble Shampoo is on
--   FoamCoat.cells(length, spacing) -> number     pure: clumps along one side of a face
--   FoamCoat.shownFor(puffs, total) -> number     pure: clumps shown once `puffs` of PUFFS puffs are on
--   FoamCoat.keptFor(left, peak, total) -> number pure: clumps kept once the rinse leaves `left` of `peak` puffs
--   FoamCoat.washScore(height, gap) -> number     pure: the rinse takes the highest score first
--   FoamCoat.cascade(heights) -> { number }       pure: each clump's delay when the coat goes top first
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FoamTurnRules = require(Shared:WaitForChild("FoamTurnRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShampooOnRules = require(Shared:WaitForChild("ShampooOnRules"))
local WashThoroughRules = require(Shared:WaitForChild("WashThoroughRules"))

local FoamWrap = require(script.Parent:WaitForChild("FoamWrap"))

local FoamCoat = {}

FoamCoat.FLAG = "foamCoat"
FoamCoat.ORDER = "LatherOrder" -- the area Models' attribute (1 to 12, the growing order)
FoamCoat.AREA = "LatherArea" -- "Cap", "Tuft", "LegL", ... on the same Models
FoamCoat.PUFFS = 14 -- ScrubController's LATHER.count: the puffs that fill the Foam up bar
FoamCoat.PUFF_NAME = "^PH_Suds%d+$"
FoamCoat.ON_NEAR = 0.15 -- (follow) studs from a clump's edge to a spot it counts as lying on
-- (switch sprayClears, issue 5404) In the rinse a clump goes with the first of its spots that is done, not the last, so
-- the water always takes the foam where it hits. A spot still to do keeps its nearest clump.
FoamCoat.SPRAY_FLAG = "sprayClears"
FoamCoat.OFF_NEAR = 0.02 -- (clearOf) of the cat's width: a place this near an ear or a prop is on it
-- Spacing between clumps, as a share of the cat's width, by device tier; a clump is SOFT_ROUND times that across, so
-- neighbours overlap into lumps. SOFT_KEEP of the grid gets a clump, so a few gaps show fur.
FoamCoat.SPACING = table.freeze({ low = 0.27, high = 0.2 })
FoamCoat.MAX = table.freeze({ low = 110, high = 260 }) -- clump parts on one cat at most
FoamCoat.CAP_SIZE = 0.7 -- cap clumps are smaller, so the head keeps its shape
FoamCoat.NEAR = 0.6 -- share of each new puff's clumps that pop in round it; the rest follow LatherOrder
FoamCoat.CASCADE = 0.45 -- seconds the shake's clear takes from the top clump to the lowest
FoamCoat.BUBBLES = 6
-- (switch foamTidy, issue 2599) Derek on dev, 2026-12-09: "make the foam bubbles a little smaller for the minigame"
-- and "because their is more foam now adjust it so the minigame takes a proper amount of time/cleaning each side and
-- the water gun actually clears better". With the switch on each clump and drifting bubble is TIDY_SIZE as big,
-- the clumps a touch closer (TIDY_SPACING) so the coat still reads full, and the rinse washes off the clumps nearest
-- where the water hits now (FoamCoat.sprayed) before any others, so the foam goes where the player aims.
-- ScrubController's side of it: a wider spray and its pace (RinseRules.TIDY_*).
FoamCoat.TIDY_FLAG = "foamTidy"
FoamCoat.TIDY_SIZE = 0.8
FoamCoat.TIDY_SPACING = 0.9
-- (issue 2774) Derek, 2026-12-10: "honestly the foam part of the wash still looks pretty bad". The
-- coat read as white plastic balls stuck on the cat: bright smooth spheres, flat white under the tub light, mostly
-- sitting on top of the fur with bald gaps between. So each clump is a soft dome instead: its middle
-- sunk SOFT_SINK of its radius into the fur so only a low cap shows, bigger (SOFT_ROUND) so neighbours melt into one
-- lumpy coat, a little further apart (SOFT_SPACING) so the part count stays about the same, fewer gaps (SOFT_KEEP),
-- and three white tones (SOFT_TONES) with a faint cool shade so it keeps some depth. The lump on top of a clump
-- stays round and sits higher, for a fluffy edge. First capture on dev (2026-12-10, Legendary Glacier): the Snow
-- material read grey under the tub light, so the clumps are SmoothPlastic and brighter again; and the cheek clumps,
-- sunk into the head's flat sides, showed as flat dots on it, so cheeks sit out on the head as round puffs.
FoamCoat.SOFT_SINK = 0.35
FoamCoat.SOFT_ROUND = table.freeze({ 1.45, 2.05 })
FoamCoat.SOFT_SPACING = 1.15
FoamCoat.SOFT_KEEP = 0.94
FoamCoat.SOFT_LUMP = table.freeze({ low = 0.15, high = 0.6 }) -- chance a clump gets a second, smaller ball on it
FoamCoat.SOFT_MATERIAL = Enum.Material.SmoothPlastic
FoamCoat.SOFT_TONES = table.freeze({
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(249, 251, 255),
	Color3.fromRGB(240, 245, 252),
})
FoamCoat.SOFT_SHARE = table.freeze({ 0.5, 0.35, 0.15 }) -- how often each tone is picked
FoamCoat.BUBBLE_EVERY = 0.4
FoamCoat.BUBBLE_SECONDS = 1.2
local FOLDER = "CleanACat_Fx_FoamCoat"
local CLUMP_NAME = "CleanACat_Fx_FoamClump" -- the CleanACat_Fx prefix: the wash screen counts it as a wash effect
local BUBBLE_NAME = "CleanACat_Fx_LatherBubble"
local POP_SECONDS = 0.18
local WASH_SECONDS = 0.3

function FoamCoat.on(): boolean
	return LiveFlags.isOn(FoamCoat.FLAG)
end

FoamCoat.WRAP_FLAG = FoamWrap.FLAG
FoamCoat.WRAP_SLICE = 0.004 -- seconds of layout work a frame at most
FoamCoat.WRAP_SMALL = 0.11 -- a part under this share of the body's width, cubed, is a marking and carries no foam

function FoamCoat.wrap(): boolean
	return LiveFlags.isOn(FoamCoat.WRAP_FLAG)
end

-- How far a clump of radius `r` sits out from its slab's face: a little out (the cheeks' puffs) or, sunk,
-- sunk into it so only a low dome shows.
function FoamCoat.lift(r: number, sunk: boolean): number
	return if sunk then -FoamCoat.SOFT_SINK * r else 0.15 * r
end

-- The tone for a roll `u` in [0, 1): the shares in SOFT_SHARE pick from SOFT_TONES.
function FoamCoat.tone(u: number, mint: boolean?): Color3
	local tones = if mint then ShampooOnRules.TONES else FoamCoat.SOFT_TONES
	local sum = 0
	for i, share in FoamCoat.SOFT_SHARE do
		sum += share
		if u < sum then
			return tones[i]
		end
	end
	return tones[#tones]
end

function FoamCoat.cells(length: number, spacing: number): number
	if spacing <= 0 then
		return 1
	end
	return math.max(1, math.floor(length / spacing + 0.5))
end

-- `count` is the puffs that make a full coat, PUFFS when nil (washThorough: the cat's WashPuffs).
function FoamCoat.shownFor(puffs: number, total: number, count: number?): number
	return math.ceil(math.clamp(puffs / (count or FoamCoat.PUFFS), 0, 1) * total)
end

function FoamCoat.keptFor(left: number, peak: number, total: number): number
	if peak <= 0 then
		return 0
	end
	return math.floor(math.clamp(left / peak, 0, 1) * total)
end

function FoamCoat.washScore(height: number, gap: number): number
	return height - 0.5 * gap
end

-- (foamTidy) The rinse's order with the switch on: the clump nearest the water first (`dist` studs from the spray's
-- last hit, in 3D), the higher of two as near first, so the foam clears where it is aimed and runs down from there.
function FoamCoat.tidyScore(height: number, dist: number): number
	return 0.15 * height - dist
end

function FoamCoat.cascade(heights: { number }): { number }
	local top, low = -math.huge, math.huge
	for _, y in heights do
		top = math.max(top, y)
		low = math.min(low, y)
	end
	local span = top - low
	local out: { number } = {}
	for i, y in heights do
		out[i] = if span > 1e-6 then (top - y) / span * FoamCoat.CASCADE else 0
	end
	return out
end

type Ball = { at: CFrame, size: number } -- in the slab's own space
type Spot = {
	slab: BasePart,
	order: number,
	balls: { Ball },
	parts: { BasePart },
	shown: boolean,
	side: number?, -- (follow) the side of the cat it is on
	keys: { string }?, -- and the spots of that side it goes with
	over: { string }?, -- (sprayClears) the spots of any side it lies right on
	holds: { string }, -- and the ones of its own side it is the nearest clump of
}
type Coat = {
	spots: { Spot },
	shown: number,
	seen: number, -- puffs seen this step
	peak: number,
	width: number,
	bubbles: number,
	bubbling: boolean,
	links: { RBXScriptConnection },
	watch: RBXScriptConnection?,
	-- (foamWrap) the layout is still being worked out; what was asked of the coat meanwhile
	ready: boolean,
	wantFull: boolean,
	lastAt: Vector3?,
	left: number?,
}
local coats: { [Model]: Coat } = {}
-- (follow) the longer wash's spots by side, filled in as he turns, and the ones that wear their foam now
type Follow = {
	sides: { [number]: { WashThoroughRules.Spot } },
	on: { [string]: boolean },
	rinse: boolean,
}
local follows: { [Model]: Follow } = setmetatable({}, { __mode = "k" }) :: any
local fitsCache: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local sprays: { [Model]: { point: Vector3, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function effects(): any
	return require(script.Parent) :: any -- here, not at load, so the specs can require this module
end

local function folder(): Folder
	local found = Workspace:FindFirstChild(FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = Workspace
	return made
end

local function areaModels(cat: Model): { Model }
	local list: { Model } = {}
	for _, d in cat:GetDescendants() do
		if d:IsA("Model") and type(d:GetAttribute(FoamCoat.ORDER)) == "number" then
			table.insert(list, d :: Model)
		end
	end
	return list
end

function FoamCoat.fits(cat: Model): boolean
	local known = fitsCache[cat]
	if known == nil then
		known = #areaModels(cat) > 0
		fitsCache[cat] = known
	end
	return known == true
end

-- The area's slab: its biggest box part (the round sud beside it stays hidden).
local function slabOf(area: Model): BasePart?
	local best: BasePart? = nil
	local most = 0
	for _, d in area:GetChildren() do
		if d:IsA("Part") and (d :: Part).Shape == Enum.PartType.Ball then
			continue
		end
		if d:IsA("BasePart") then
			local part = d :: BasePart
			local volume = part.Size.X * part.Size.Y * part.Size.Z
			if volume > most then
				best, most = part, volume
			end
		end
	end
	return best
end

type Box = { cf: CFrame, half: Vector3 }

local function boxOf(part: BasePart, grow: number): Box
	return { cf = part.CFrame, half = part.Size / 2 + Vector3.one * grow }
end

-- How far `point` is outside `box` (0 inside).
local function outside(box: Box, point: Vector3): number
	local p = box.cf:PointToObjectSpace(point)
	local h = box.half
	local d = Vector3.new(
		math.max(math.abs(p.X) - h.X, 0),
		math.max(math.abs(p.Y) - h.Y, 0),
		math.max(math.abs(p.Z) - h.Z, 0)
	)
	return d.Magnitude
end

local function inArea(part: Instance, cat: Model): boolean
	local at: Instance? = part.Parent
	while at and at ~= (cat :: Instance) do
		if at:IsA("Model") and type(at:GetAttribute(FoamCoat.ORDER)) == "number" then
			return true
		end
		at = at.Parent
	end
	return false
end

-- The head's own parts (ears and face included), and in the cat's own space (he faces -Z) the head's lowest point
-- and its back: no clump but the cap's may sit in front of the head's back at or above its chin, so nothing shows
-- over or round the face from the front. Clumps behind the head's back are hidden by it or show over the shoulders.
type Head = { boxes: { Box }, low: number, back: number }
local function headOf(cat: Model, pivot: CFrame): Head
	local head: Head = { boxes = {}, low = math.huge, back = -math.huge }
	for _, d in cat:GetDescendants() do
		if d:IsA("Model") and string.match(d.Name, "_Head$") then
			for _, p in d:GetDescendants() do
				if p:IsA("BasePart") and not inArea(p, cat) then
					local part = p :: BasePart
					table.insert(head.boxes, boxOf(part, 0.03))
					local at = pivot:PointToObjectSpace(part.Position)
					local reach = part.Size.Magnitude / 2
					head.low = math.min(head.low, at.Y - reach * 0.6)
					head.back = math.max(head.back, at.Z)
				end
			end
		end
	end
	return head
end

-- Whether a clump of radius `r` at `world` stays clear of the face: not in any head part, and not in front of the
-- head's back at or above its chin.
local function clearOfFace(head: Head, pivot: CFrame, world: Vector3, r: number): boolean
	if #head.boxes == 0 then
		return true
	end
	local at = pivot:PointToObjectSpace(world)
	if at.Y + r * 0.5 > head.low and at.Z < head.back then
		return false
	end
	for _, box in head.boxes do
		if outside(box, world) < r then
			return false
		end
	end
	return true
end

local FACES = table.freeze({
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
})

-- Whether a slab face (world normal `n`) faces out of the cat. Bottoms never; the cap only its top; legs and the
-- tuft every side; the body's slabs their top and the sides facing away from the body's middle.
local function facesOut(kind: string, n: Vector3, fromMiddle: Vector3): boolean
	if n.Y < -0.5 then
		return false
	elseif kind == "Cap" then
		return n.Y > 0.7
	elseif kind == "Tuft" or kind == "Leg" then
		return true
	end
	return n.Y > 0.7 or n:Dot(fromMiddle) > 1e-3
end

-- (issue 2599) Derek on dev, 2026-12-09: "can make foam go on the cheeks/side of cats heads when
-- foaming it up it looks a little odd going on the top but not side just not the front face is my only ask". So
-- clumps also go on both sides of the head's biggest part (in the cat's own space, he faces -Z): from
-- CHEEK_LOW to CHEEK_HIGH of its height and from CHEEK_FRONT of its depth in front of its middle to its back, so the
-- eyes, nose and mouth on its front stay clear. They are welded to the cap's slab, so they turn with the head's area
-- and come and go with the cap in LatherOrder.
FoamCoat.CHEEK_LOW = 0.15
FoamCoat.CHEEK_HIGH = 0.85
FoamCoat.CHEEK_FRONT = 0.1

local function cheeks(
	cat: Model,
	slabs: { [Model]: BasePart },
	pivot: CFrame,
	spacing: number,
	rng: Random,
	spots: { any }
)
	local cap: BasePart? = nil
	local order = 1
	for area, slab in slabs do
		if area:GetAttribute(FoamCoat.AREA) == "Cap" then
			cap = slab
			local o = area:GetAttribute(FoamCoat.ORDER)
			order = if type(o) == "number" then o else 1
		end
	end
	local main: BasePart? = nil
	for _, d in cat:GetDescendants() do
		if d:IsA("Model") and string.match(d.Name, "_Head$") then
			for _, p in d:GetChildren() do
				if p:IsA("BasePart") then
					local part = p :: BasePart
					local have = main
					if
						have == nil
						or part.Size.X * part.Size.Y * part.Size.Z
							> have.Size.X * have.Size.Y * have.Size.Z
					then
						main = part
					end
				end
			end
		end
	end
	local slab, head = cap, main
	if slab == nil or head == nil then
		return
	end
	local frame = pivot:ToObjectSpace(head.CFrame)
	local half = head.Size / 2
	local step = spacing * FoamCoat.CAP_SIZE
	local round = FoamCoat.SOFT_ROUND
	local r0 = step
		* (round[1] + round[2])
		/ 4
		* (
			if LiveFlags.isOn(FoamCoat.TIDY_FLAG)
				then FoamCoat.TIDY_SIZE / FoamCoat.TIDY_SPACING
				else 1
		)
	local y1 = -half.Y + head.Size.Y * FoamCoat.CHEEK_LOW
	local y2 = -half.Y + head.Size.Y * FoamCoat.CHEEK_HIGH
	local z1 = -head.Size.Z * FoamCoat.CHEEK_FRONT -- the front is -Z: a little in front of the middle
	local z2 = half.Z
	local ny = FoamCoat.cells(y2 - y1, step)
	local nz = FoamCoat.cells(z2 - z1, step)
	for _, sideSign in { -1, 1 } do
		for i = 1, ny do
			for j = 1, nz do
				if rng:NextNumber() > FoamCoat.SOFT_KEEP then
					continue
				end
				local r = r0 * rng:NextNumber(0.85, 1.15)
				local y = y1 + (i - 0.5) / ny * (y2 - y1)
				local z = z1 + (j - 0.5) / nz * (z2 - z1)
				-- never sunk here: a dome sunk into the head's flat side reads as a flat dot on it
				local inHead = Vector3.new(sideSign * (half.X + FoamCoat.lift(r, false)), y, z)
				local world = pivot:PointToWorldSpace(frame:PointToWorldSpace(inHead))
				local here = slab.CFrame:PointToObjectSpace(world)
				table.insert(spots, {
					slab = slab,
					order = order,
					balls = { { at = CFrame.new(here), size = r * 2 } },
					parts = {},
					shown = false,
					holds = {},
				})
			end
		end
	end
end

local function slabsOf(cat: Model): { [Model]: BasePart }
	local slabs: { [Model]: BasePart } = {}
	for _, area in areaModels(cat) do
		local slab = slabOf(area)
		if slab then
			slabs[area] = slab
		end
	end
	return slabs
end

-- The body's width: the narrower side of the body areas' slabs together, in the cat's own space (the cat's whole
-- box counts the head and tail and made the clumps too big).
function FoamCoat.bodyWidth(cat: Model, slabs: { [Model]: BasePart }): number
	local pivot = cat:GetPivot()
	local lo = Vector3.one * math.huge
	local hi = -Vector3.one * math.huge
	for area, slab in slabs do
		if area.Parent == cat then
			local at = pivot:PointToObjectSpace(slab.Position)
			local half = slab.Size / 2
			lo = lo:Min(at - half)
			hi = hi:Max(at + half)
		end
	end
	if lo.X > hi.X then
		local size = cat:GetExtentsSize()
		return math.min(size.X, size.Z)
	end
	return math.min(hi.X - lo.X, hi.Z - lo.Z)
end

local function layout(cat: Model): { Spot }
	local tier = effects().tier()
	local high = tier ~= "low"
	local lump = if high then FoamCoat.SOFT_LUMP.high else FoamCoat.SOFT_LUMP.low
	local round = FoamCoat.SOFT_ROUND
	local rng = Random.new()
	local slabs = slabsOf(cat)
	local middle = Vector3.zero
	local bodyCount = 0
	for area, slab in slabs do
		if area.Parent == cat then
			middle += slab.Position
			bodyCount += 1
		end
	end
	middle = if bodyCount > 0 then middle / bodyCount else cat:GetPivot().Position
	local width = FoamCoat.bodyWidth(cat, slabs)
	local tidy = LiveFlags.isOn(FoamCoat.TIDY_FLAG)
	local spacing = width
		* (if high then FoamCoat.SPACING.high else FoamCoat.SPACING.low)
		* (if tidy then FoamCoat.TIDY_SPACING else 1)
		* FoamCoat.SOFT_SPACING
	local others: { [BasePart]: Box } = {}
	for _, slab in slabs do
		others[slab] = boxOf(slab, -0.04) -- a little inside, so clumps on a shared edge stay
	end
	local pivot = cat:GetPivot()
	local head = headOf(cat, pivot)
	local spots: { Spot } = {}
	for area, slab in slabs do
		local name = area:GetAttribute(FoamCoat.AREA)
		local kind = if name == "Cap"
			then "Cap"
			elseif name == "Tuft" then "Tuft"
			elseif type(name) == "string" and string.sub(name, 1, 3) == "Leg" then "Leg"
			else "Body"
		local order = area:GetAttribute(FoamCoat.ORDER) :: number
		local fromMiddle = slab.Position - middle
		fromMiddle = Vector3.new(fromMiddle.X, 0, fromMiddle.Z)
		local scale = if kind == "Cap" then FoamCoat.CAP_SIZE else 1
		for _, axis in FACES do
			local n = slab.CFrame:VectorToWorldSpace(axis)
			if not facesOut(kind, n, fromMiddle) then
				continue
			end
			-- the face's two sides, in the slab's space
			local u = if math.abs(axis.X) > 0.5 then Vector3.new(0, 1, 0) else Vector3.new(1, 0, 0)
			local v = axis:Cross(u)
			local half = slab.Size / 2
			local reachU = math.abs(u:Dot(half))
			local reachV = math.abs(v:Dot(half))
			local depth = math.abs(axis:Dot(half))
			local step = spacing * scale
			local nu = FoamCoat.cells(reachU * 2, step)
			local nv = FoamCoat.cells(reachV * 2, step)
			for i = 1, nu do
				for j = 1, nv do
					if rng:NextNumber() > FoamCoat.SOFT_KEEP then
						continue -- a gap: fur shows here
					end
					local r = step
						* rng:NextNumber(round[1], round[2])
						/ 2
						* (if tidy then FoamCoat.TIDY_SIZE / FoamCoat.TIDY_SPACING else 1)
					-- (the cap) inset, so no clump hangs over the brow or an ear's edge
					local insetU = if kind == "Cap" then math.min(r, reachU * 0.5) else 0
					local insetV = if kind == "Cap" then math.min(r, reachV * 0.5) else 0
					local a = ((i - 0.5) / nu * 2 - 1) * (reachU - insetU)
						+ rng:NextNumber(-0.3, 0.3) * step
					local b = ((j - 0.5) / nv * 2 - 1) * (reachV - insetV)
						+ rng:NextNumber(-0.3, 0.3) * step
					a = math.clamp(a, -(reachU - insetU), reachU - insetU)
					b = math.clamp(b, -(reachV - insetV), reachV - insetV)
					local here = u * a + v * b + axis * (depth + FoamCoat.lift(r, true))
					local world = slab.CFrame:PointToWorldSpace(here)
					local clear = true
					for other, box in others do
						if other ~= slab and outside(box, world) <= 0 then
							clear = false -- under another area's coat: it would never be seen
							break
						end
					end
					if clear and kind ~= "Cap" then
						clear = clearOfFace(head, pivot, world, r) -- over or round the face, or the ears
					end
					if not clear then
						continue
					end
					local balls: { Ball } = { { at = CFrame.new(here), size = r * 2 } }
					if rng:NextNumber() < lump then
						local side = (u * rng:NextNumber(-1, 1) + v * rng:NextNumber(-1, 1))
						side = if side.Magnitude > 1e-3 then side.Unit else u
						local small = r * rng:NextNumber(0.55, 0.8)
						local at = here + side * r * 0.7 + axis * r * 0.45
						table.insert(balls, { at = CFrame.new(at), size = small * 2 })
					end
					local spot: Spot = {
						slab = slab,
						order = order,
						balls = balls,
						parts = {},
						shown = false,
						holds = {},
					}
					table.insert(spots, spot)
				end
			end
		end
	end
	-- (issue 2599) the cheeks and the sides of the head take foam too, behind the face
	cheeks(cat, slabs, pivot, spacing, rng, spots)
	-- the phone budget: drop clumps at random until the parts fit
	local max = if high then FoamCoat.MAX.high else FoamCoat.MAX.low
	local parts = 0
	for _, spot in spots do
		parts += #spot.balls
	end
	while parts > max and #spots > 0 do
		local gone = table.remove(spots, rng:NextInteger(1, #spots)) :: Spot
		parts -= #gone.balls
	end
	return spots
end

-- (foamWrap) What a part of the cat is to the wrap: a block that carries foam ("body", "head", "leg", "tail"), an
-- "ear" the foam keeps off, a "block" (a hat or a prop) that hides foam, or nothing (mud, tangles, fluff, claws, the
-- lather slabs, eyes, the step's own puffs). The cat's own blocks are the Body parts right under the cat and the
-- parts right under its Head, Tail and front leg Models.
local function roleOf(part: BasePart, cat: Model): string?
	local parent = part.Parent
	if parent == cat then
		return if string.match(part.Name, "_Body$") then "body" else nil
	end
	local at: Instance? = parent
	while at and at ~= (cat :: Instance) do
		if at:IsA("Model") then
			if string.match(at.Name, "_Prop%d*$") then
				return "block"
			elseif string.match(at.Name, "_Ear[LR]$") then
				return "ear"
			end
		end
		at = at.Parent
	end
	if at == nil or parent == nil or parent.Parent ~= cat or not parent:IsA("Model") then
		return nil
	end
	if string.match(parent.Name, "_Head$") then
		return "head"
	elseif string.match(parent.Name, "_Tail$") then
		return "tail"
	elseif string.match(parent.Name, "_LegF%d+$") then
		return "leg"
	end
	return nil
end

local function boxOfPart(part: BasePart, pivot: CFrame, kind: string?): FoamWrap.Box
	local rel = pivot:ToObjectSpace(part.CFrame)
	return {
		at = rel.Position,
		x = rel.XVector,
		y = rel.YVector,
		z = rel.ZVector,
		half = part.Size / 2,
		kind = kind,
	}
end

-- (foamWrap) The cat as FoamWrap's boxes, read in one pass, and the part behind each carrier.
local function wrapInput(cat: Model, tier: string, width: number): (FoamWrap.Input, { BasePart })
	local pivot = cat:GetPivot()
	local small = (FoamCoat.WRAP_SMALL * width) ^ 3
	local carriers: { FoamWrap.Box } = {}
	local carrierParts: { BasePart } = {}
	local blocks: { FoamWrap.Box } = {}
	local ears: { FoamWrap.Box } = {}
	local head: BasePart? = nil
	local headVolume = 0
	for _, d in cat:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local part = d :: BasePart
		if part.Transparency >= 1 then
			continue -- hidden: the fluff, the lather slabs, mud the scrub took off
		end
		local role = roleOf(part, cat)
		if role == nil then
			continue
		end
		local volume = part.Size.X * part.Size.Y * part.Size.Z
		if role == "ear" then
			table.insert(ears, boxOfPart(part, pivot, nil))
		elseif volume < small then
			continue
		elseif role == "block" then
			table.insert(blocks, boxOfPart(part, pivot, nil))
		else
			table.insert(carriers, boxOfPart(part, pivot, role))
			table.insert(carrierParts, part)
			if role == "head" and volume > headVolume then
				head, headVolume = part, volume
			end
		end
	end
	local input: FoamWrap.Input = {
		carriers = carriers,
		blocks = blocks,
		ears = ears,
		head = if head then boxOfPart(head, pivot, "head") else nil,
		width = width,
		tier = tier,
		max = if tier ~= "low" then FoamCoat.MAX.high else FoamCoat.MAX.low,
	}
	return input, carrierParts
end

-- (switch spotsFoam, issue 5391) For the longer wash's spots: how far a place in the world on `cat`, as he stands now, is
-- from where the coat lays no foam: 0 on his face, by the wrap's own rule, and up from his ears and what he wears. And from
-- the foam he has on, which other sides got: a spot under it would look done.
function FoamCoat.clearOf(cat: Model): (Vector3) -> number
	local pivot = cat:GetPivot()
	local width = FoamCoat.bodyWidth(cat, slabsOf(cat))
	local input = wrapInput(cat, "low", width)
	local guard = if input.head then FoamWrap.guardOf(input.head, width) else nil
	local foam: { { at: Vector3, r: number } } = {}
	local coat = coats[cat]
	local on: { Spot } = if coat then coat.spots else {}
	for _, spot in on do
		if spot.shown then -- also one that has yet to pop in
			local p: Vector3 = spot.slab.CFrame:PointToWorldSpace(spot.balls[1].at.Position)
			table.insert(foam, { at = p, r = spot.balls[1].size / 2 })
		end
	end
	return function(world: Vector3): number
		local at = pivot:PointToObjectSpace(world)
		if guard and FoamWrap.inFace(guard, at, 0) then
			return 0
		end
		local gap = math.huge
		for _, list in { input.ears, input.blocks } do
			for _, box in list do
				gap = math.min(gap, FoamWrap.outside(box, at) - FoamCoat.OFF_NEAR * width)
			end
		end
		for _, clump in foam do
			gap = math.min(gap, (world - clump.at).Magnitude - clump.r)
		end
		return gap
	end
end

-- (foamWrap) The puffs as the coat's spots, each riding the cat's own part.
local function wrapSpots(puffs: { FoamWrap.Puff }, carrierParts: { BasePart }): { Spot }
	local spots: { Spot } = {}
	for _, puff in puffs do
		local part: BasePart? = carrierParts[puff.on]
		if part == nil then
			continue
		end
		local balls: { Ball } = { { at = CFrame.new(puff.at), size = puff.r * 2 } }
		local lump = puff.lump
		if lump then
			table.insert(balls, { at = CFrame.new(lump.at), size = lump.r * 2 })
		end
		local spot: Spot = {
			slab = part,
			order = puff.order,
			balls = balls,
			parts = {},
			shown = false,
			holds = {},
		}
		table.insert(spots, spot)
	end
	return spots
end

-- A pause for FoamWrap.plan: yields to the next frame once this frame's slice of work is used up.
local function slicer(): () -> ()
	local from = os.clock()
	return function()
		if os.clock() - from > FoamCoat.WRAP_SLICE then
			task.wait()
			from = os.clock()
		end
	end
end

local function spotAt(spot: Spot): Vector3
	local at: Vector3 = spot.slab.CFrame:PointToWorldSpace(spot.balls[1].at.Position)
	return at
end

-- Still wanted, and the cat it rides is still here.
local function live(spot: Spot): boolean
	return spot.shown and spot.slab.Parent ~= nil
end

function FoamCoat.clump(
	on: BasePart,
	at: CFrame,
	size: number,
	holder: Instance,
	who: Player?
): BasePart
	local part = Instance.new("Part")
	part.Name = CLUMP_NAME
	part.Shape = Enum.PartType.Ball
	part.Material = FoamCoat.SOFT_MATERIAL
	part.Color = FoamCoat.tone(math.random(), ShampooOnRules.wears(who or Players.LocalPlayer))
	part.CastShadow = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
	part.Size = Vector3.one * size * 0.2
	part.CFrame = on.CFrame * at
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = on
	weld.Part1 = part
	weld.Parent = part
	part.Parent = holder
	TweenService:Create(
		part,
		TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = Vector3.one * size }
	):Play()
	return part
end

-- Washes one clump off, now that its turn has come.
local function melt(part: BasePart)
	if part.Parent then
		local tween = TweenService:Create(
			part,
			TweenInfo.new(WASH_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = part.Size * 0.3, Transparency = 1 }
		)
		tween.Completed:Connect(function()
			part:Destroy()
		end)
		tween:Play()
	end
end

function FoamCoat.melt(part: BasePart, delay: number)
	task.delay(delay, melt, part)
end

function FoamCoat.each(cat: Model, fn: (any, BasePart, Vector3, number) -> ())
	local coat = coats[cat]
	if coat == nil then
		return
	end
	for _, spot in coat.spots do
		if spot.shown and #spot.parts > 0 then -- one that waits for its turn to pop in is not on him yet
			for _, ball in spot.balls do
				fn(ball, spot.slab, ball.at.Position, ball.size)
			end
		end
	end
end

local function show(spot: Spot, delay: number)
	if spot.shown then
		return
	end
	spot.shown = true
	local function pop()
		if not live(spot) then
			return
		end
		local holder = folder()
		for _, ball in spot.balls do
			table.insert(spot.parts, FoamCoat.clump(spot.slab, ball.at, ball.size, holder))
		end
	end
	if delay > 0 then
		task.delay(delay, pop)
	else
		pop()
	end
end

local function wash(spot: Spot, delay: number, now: boolean?)
	if not spot.shown then
		return
	end
	spot.shown = false
	local parts = spot.parts
	spot.parts = {}
	if now then
		for _, part in parts do
			part:Destroy()
		end
		return
	end
	task.delay(delay, function()
		for _, part in parts do
			melt(part)
		end
	end)
end

local function bubble(coat: Coat)
	local list: { Spot } = {}
	for _, spot in coat.spots do
		if spot.shown and #spot.parts > 0 then
			table.insert(list, spot)
		end
	end
	if #list == 0 then
		return
	end
	local from = spotAt(list[math.random(#list)])
	local size = coat.width
		* (0.05 + math.random() * 0.05)
		* (if LiveFlags.isOn(FoamCoat.TIDY_FLAG) then FoamCoat.TIDY_SIZE else 1)
	local ball = Instance.new("Part")
	ball.Name = BUBBLE_NAME
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Glass
	ball.Color = if ShampooOnRules.wears(Players.LocalPlayer)
		then ShampooOnRules.BUBBLE
		else Color3.fromRGB(235, 248, 255)
	ball.Transparency = 0.4
	ball.Size = Vector3.one * size
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.CFrame = CFrame.new(from)
	ball.Parent = folder()
	coat.bubbles += 1
	local drift = Vector3.new(
		(math.random() - 0.5) * coat.width * 0.3,
		coat.width * 0.7,
		(math.random() - 0.5) * coat.width * 0.3
	)
	TweenService:Create(
		ball,
		TweenInfo.new(FoamCoat.BUBBLE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ CFrame = CFrame.new(from + drift) }
	):Play()
	task.delay(FoamCoat.BUBBLE_SECONDS * 0.8, function()
		if ball.Parent then
			TweenService
				:Create(
					ball,
					TweenInfo.new(0.2),
					{ Transparency = 1, Size = Vector3.one * size * 1.5 }
				)
				:Play()
		end
	end)
	task.delay(FoamCoat.BUBBLE_SECONDS + 0.25, function()
		ball:Destroy()
		coat.bubbles = math.max(coat.bubbles - 1, 0)
	end)
end

-- One bubble each BUBBLE_EVERY while the coat is on, at most BUBBLES at once; none with Reduced Motion.
local function bubbling(cat: Model, coat: Coat)
	if coat.bubbling then
		return
	end
	coat.bubbling = true
	local function tick()
		if coats[cat] ~= coat or coat.shown <= 0 then
			coat.bubbling = false
			return
		end
		if coat.bubbles < FoamCoat.BUBBLES and not effects().reducedMotion() then
			bubble(coat)
		end
		task.delay(FoamCoat.BUBBLE_EVERY, tick)
	end
	task.delay(FoamCoat.BUBBLE_EVERY, tick)
end

local function hidePuff(puff: Instance)
	for _, d in puff:GetDescendants() do
		if d:IsA("BasePart") then
			(d :: BasePart).Transparency = 1
		elseif d:IsA("Decal") then
			(d :: Decal).Transparency = 1
		end
	end
	if puff:IsA("BasePart") then
		(puff :: BasePart).Transparency = 1
	end
end

-- Brings the coat up to `want` clumps: the ones round `at` first, then the next in the growing order.
local function reveal(cat: Model, coat: Coat, at: Vector3, want: number)
	local need = want - coat.shown
	if need <= 0 then
		return
	end
	local hidden: { Spot } = {}
	for _, spot in coat.spots do
		if not spot.shown then
			table.insert(hidden, spot)
		end
	end
	-- (washThorough, issue 5160) each puff is one spot of the side in hand: its foam goes round it, and the spots still
	-- to do stay bare so the player sees where to rub
	local share = if cat:GetAttribute("WashPuffs") ~= nil then 1 else FoamCoat.NEAR
	local near = math.min(math.ceil(need * share), #hidden)
	local gaps: { [Spot]: number } = {}
	for _, spot in hidden do
		gaps[spot] = (spotAt(spot) - at).Magnitude
	end
	table.sort(hidden, function(a: Spot, b: Spot): boolean
		return gaps[a] < gaps[b]
	end)
	local delay = 0
	for i = 1, near do
		show(hidden[i], delay)
		delay += 0.012
		coat.shown += 1
	end
	local rest: { Spot } = {}
	for i = near + 1, #hidden do
		table.insert(rest, hidden[i])
	end
	local camera = Workspace.CurrentCamera
	if LiveFlags.isOn(FoamTurnRules.FLAG) and camera then
		-- (switch foamTurn, issue 3736) the side facing the camera first, so no foam pops in where he is not seen
		local middle = cat:GetPivot().Position
		local toCamera = camera.CFrame.Position - middle
		local face: { [Spot]: number } = {}
		for _, spot in rest do
			face[spot] = FoamTurnRules.facing(spotAt(spot) - middle, toCamera)
		end
		table.sort(rest, function(a: Spot, b: Spot): boolean
			if face[a] ~= face[b] then
				return face[a] > face[b]
			end
			return a.order < b.order
		end)
	else
		table.sort(rest, function(a: Spot, b: Spot): boolean
			return a.order < b.order
		end)
	end
	for i = 1, math.min(need - near, #rest) do
		show(rest[i], delay)
		delay += 0.012
		coat.shown += 1
	end
	bubbling(cat, coat)
end

local function puffsOf(cat: Model): number?
	local count = cat:GetAttribute("WashPuffs")
	return if type(count) == "number" and count > 0 then count else nil
end

-- (follow) The way a clump's face looks, in its cat's space: out of the side of its part that it sits nearest to.
local function outOf(spot: Spot, pivot: CFrame): Vector3
	local at, half = spot.balls[1].at.Position, spot.slab.Size / 2
	local x, y, z = math.abs(at.X) - half.X, math.abs(at.Y) - half.Y, math.abs(at.Z) - half.Z
	local n = if x >= y and x >= z
		then Vector3.new(math.sign(at.X), 0, 0)
		elseif y >= z then Vector3.new(0, math.sign(at.Y), 0)
		else Vector3.new(0, 0, math.sign(at.Z))
	local out: Vector3 = pivot:VectorToObjectSpace(spot.slab.CFrame:VectorToWorldSpace(n))
	return out
end

-- (follow) Which spots each clump of side `side` goes with: the nearest, and every one it lies on, so none is covered before
-- its turn in Foam up or bare before it in the rinse. And each spot has a clump: its nearest.
local function assign(coat: Coat, side: number, places: { WashThoroughRules.Spot }, pivot: CFrame)
	local best: { Spot } = {}
	local least: { number } = {}
	for _, spot in coat.spots do
		if spot.side ~= side then
			continue
		end
		local at = pivot:PointToObjectSpace(spotAt(spot))
		local keys: { string } = {}
		local near, gap = 1, math.huge
		for index, place in places do
			local d = (place.at - at).Magnitude
			if d < gap then
				near, gap = index, d
			end
			if d < (least[index] or math.huge) then
				best[index], least[index] = spot, d
			end
		end
		for index, place in places do
			local on = (place.at - at).Magnitude - spot.balls[1].size / 2 < FoamCoat.ON_NEAR
			if index == near or on then
				table.insert(keys, `{side}_{index}`)
			end
		end
		spot.keys = keys
	end
	for index, spot in best do
		local keys = spot.keys
		if keys and not table.find(keys, `{side}_{index}`) then
			table.insert(keys, `{side}_{index}`)
		end
		table.insert(spot.holds, `{side}_{index}`)
	end
end

-- (sprayClears) The spots a clump lies right on, those of the sides beside its own too.
local function overOf(spot: Spot, follow: Follow, pivot: CFrame): { string }
	local at = pivot:PointToObjectSpace(spotAt(spot))
	local out: { string } = {}
	for side, places in follow.sides do
		for index, place in places do
			if (place.at - at).Magnitude < spot.balls[1].size / 2 + FoamCoat.ON_NEAR then
				table.insert(out, `{side}_{index}`)
			end
		end
	end
	return out
end

-- (follow) In Foam up a clump comes on once all its spots are done, in the rinse it goes once all are, or
-- (sprayClears) once one it lies on is: the ones nearest `from` first.
local function sync(cat: Model, coat: Coat, follow: Follow, from: Vector3)
	local pivot = cat:GetPivot()
	local fresh: { [number]: boolean } = {}
	for _, spot in coat.spots do
		local side: number = spot.side
			or WashThoroughRules.sideOf(pivot:PointToObjectSpace(spotAt(spot)), outOf(spot, pivot))
		spot.side = side
		if spot.keys == nil and follow.sides[side] then
			fresh[side] = true
		end
	end
	for side in fresh do
		assign(coat, side, follow.sides[side], pivot)
	end
	local clears = follow.rinse and LiveFlags.isOn(FoamCoat.SPRAY_FLAG)
	local change: { Spot } = {}
	local gaps: { [Spot]: number } = {}
	for _, spot in coat.spots do
		local on = 0
		local keys: { string } = spot.keys or {}
		for _, key in keys do
			if follow.on[key] then
				on += 1
			end
		end
		local want = on > 0 and (on == #keys or (follow.rinse and not clears))
		if clears and want then
			local over: { string } = spot.over or overOf(spot, follow, pivot)
			spot.over = over
			for _, key in over do
				want = want and follow.on[key] == true
			end
		end
		if clears and not want then
			for _, key in spot.holds do
				want = want or follow.on[key] == true
			end
		end
		if want ~= spot.shown then
			table.insert(change, spot)
			gaps[spot] = (spotAt(spot) - from).Magnitude
		end
	end
	table.sort(change, function(a: Spot, b: Spot): boolean
		return gaps[a] < gaps[b]
	end)
	for i, spot in change do
		local delay = (i - 1) * 0.012
		if spot.shown then
			wash(spot, delay)
			coat.shown -= 1
		else
			show(spot, delay)
			coat.shown += 1
		end
	end
	if coat.shown > 0 then
		bubbling(cat, coat)
	end
end

function FoamCoat.follow(cat: Model, sides: { [number]: { WashThoroughRules.Spot } }?)
	if sides then
		follows[cat] = { sides = sides, on = {}, rinse = false }
	else
		follows[cat] = nil
	end
end

function FoamCoat.spot(cat: Model, side: number, index: number, on: boolean, at: Vector3)
	local follow: Follow? = follows[cat]
	if follow == nil then
		return
	end
	follow.on[`{side}_{index}`] = on
	follow.rinse = not on
	local coat = coats[cat]
	if coat and coat.ready then
		sync(cat, coat, follow, at)
	end
end

-- A new puff landed at `at`: clumps round it first, then the next areas in LatherOrder, up to the bar's share.
local function grow(cat: Model, coat: Coat, at: Vector3)
	coat.seen += 1
	coat.peak = math.max(coat.peak, coat.seen)
	coat.lastAt = at
	if follows[cat] then
		return -- (spotsFoam) FoamCoat.spot says which clumps
	end
	if not coat.ready then
		return -- (foamWrap) counted; shown when the layout is ready
	end
	reveal(cat, coat, at, FoamCoat.shownFor(coat.seen, #coat.spots, puffsOf(cat)))
end

local function forget(cat: Model)
	local coat = coats[cat]
	coats[cat] = nil
	if coat == nil then
		return
	end
	if coat.watch then
		coat.watch:Disconnect()
	end
	for _, link in coat.links do
		link:Disconnect()
	end
	for _, spot in coat.spots do
		wash(spot, 0, true)
	end
end

function FoamCoat.start(cat: Model)
	if not FoamCoat.on() or not FoamCoat.fits(cat) or not cat:IsDescendantOf(Workspace) then
		return
	end
	forget(cat)
	local wrapped = FoamCoat.wrap()
	local coat: Coat = {
		spots = if wrapped then {} else layout(cat),
		shown = 0,
		seen = 0,
		peak = 0,
		width = 1,
		bubbles = 0,
		bubbling = false,
		links = {},
		watch = nil,
		ready = not wrapped,
		wantFull = false,
		lastAt = nil,
		left = nil,
	}
	if coat.ready and #coat.spots == 0 then
		return
	end
	coat.width = FoamCoat.bodyWidth(cat, slabsOf(cat))
	coats[cat] = coat
	if wrapped then
		-- the cat is read now, in this frame; the layout is worked out in slices over the next few
		local input, carrierParts = wrapInput(cat, effects().tier(), coat.width)
		task.spawn(function()
			local rng = Random.new()
			local puffs = FoamWrap.plan(input, function(): number
				return rng:NextNumber()
			end, slicer())
			if coats[cat] ~= coat then
				return -- the step ended or the cat left meanwhile
			end
			local spots = wrapSpots(puffs, carrierParts)
			if #spots == 0 then
				spots = layout(cat) -- a cat the wrap cannot read keeps the coat of its lather areas
			end
			coat.spots = spots
			coat.ready = true
			if #spots == 0 then
				forget(cat)
				return
			end
			-- what was asked of the coat while it was worked out
			local follow: Follow? = follows[cat]
			if follow ~= nil then
				sync(cat, coat, follow, coat.lastAt or cat:GetPivot().Position)
				return
			end
			local left = coat.left
			local want = if left
				then FoamCoat.keptFor(left, coat.peak, #spots)
				elseif coat.wantFull then #spots
				else FoamCoat.shownFor(coat.seen, #spots, puffsOf(cat))
			reveal(cat, coat, coat.lastAt or cat:GetPivot().Position, want)
		end)
	end
	table.insert(
		coat.links,
		cat.Destroying:Connect(function()
			forget(cat)
		end)
	)
	table.insert(
		coat.links,
		cat.AncestryChanged:Connect(function()
			if not cat:IsDescendantOf(Workspace) then
				forget(cat)
			end
		end)
	)
	local function puff(child: Instance)
		if coats[cat] ~= coat or not string.match(child.Name, FoamCoat.PUFF_NAME) then
			return
		end
		hidePuff(child)
		local at = if child:IsA("Model")
			then (child :: Model):GetPivot().Position
			elseif child:IsA("BasePart") then (child :: BasePart).Position
			else cat:GetPivot().Position
		grow(cat, coat, at)
	end
	coat.watch = cat.ChildAdded:Connect(puff)
	for _, child in cat:GetChildren() do
		puff(child) -- the ring of puffs some baths put on before the step starts
	end
end

function FoamCoat.full(cat: Model)
	local coat = coats[cat]
	if coat == nil then
		return
	end
	if not coat.ready then
		coat.wantFull = true -- (foamWrap) shown in full when the layout is ready
		return
	end
	local delay = 0
	for _, spot in coat.spots do
		if not spot.shown then
			show(spot, delay)
			delay += 0.008
			coat.shown += 1
		end
	end
	bubbling(cat, coat)
end

-- (foamTidy) The shower's water hit `cat` at `point` (RinseSpray): the next clumps the rinse washes off are the ones
-- nearest there.
function FoamCoat.sprayed(cat: Model, point: Vector3)
	sprays[cat] = { point = point, at = os.clock() }
end

function FoamCoat.popped(cat: Model, at: Vector3, left: number)
	local coat = coats[cat]
	if coat == nil or follows[cat] then
		return
	end
	if not coat.ready then
		coat.left = left -- (foamWrap) the rinse began before the layout was ready: it starts at this share
		return
	end
	local keep = FoamCoat.keptFor(left, coat.peak, #coat.spots)
	if coat.shown <= keep then
		return
	end
	local shown: { Spot } = {}
	local scores: { [Spot]: number } = {}
	-- (foamTidy) where the water hits now, when it hit this cat in the last moment
	local hit = sprays[cat]
	local water: Vector3? = if hit
			and LiveFlags.isOn(FoamCoat.TIDY_FLAG)
			and os.clock() - hit.at < 0.5
		then hit.point
		else nil
	for _, spot in coat.spots do
		if spot.shown then
			table.insert(shown, spot)
			local p = spotAt(spot)
			if water then
				scores[spot] = FoamCoat.tidyScore(p.Y, (p - water).Magnitude)
			else
				local gap = Vector3.new(p.X - at.X, 0, p.Z - at.Z).Magnitude
				scores[spot] = FoamCoat.washScore(p.Y, gap)
			end
		end
	end
	table.sort(shown, function(a: Spot, b: Spot): boolean
		return scores[a] > scores[b]
	end)
	local delay = 0
	for i = 1, math.min(coat.shown - keep, #shown) do
		wash(shown[i], delay)
		delay += 0.01
	end
	coat.shown = keep
end

function FoamCoat.clear(cat: Model, now: boolean?)
	local coat = coats[cat]
	if coat == nil then
		return
	end
	if now or not coat.ready then
		forget(cat) -- (foamWrap) or nothing is on yet: the layout's result is dropped
		return
	end
	local shown: { Spot } = {}
	local heights: { number } = {}
	for _, spot in coat.spots do
		if spot.shown then
			table.insert(shown, spot)
			table.insert(heights, spotAt(spot).Y)
		end
	end
	local delays = FoamCoat.cascade(heights)
	for i, spot in shown do
		wash(spot, delays[i])
	end
	coat.shown = 0
	-- the watch and links go once the coat has washed off
	task.delay(FoamCoat.CASCADE + WASH_SECONDS + 0.1, function()
		if coats[cat] == coat and coat.shown == 0 then
			forget(cat)
		end
	end)
end

return FoamCoat
