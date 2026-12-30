--!strict
-- ClawGlow: claws easy to see on every cat (switch clawGlow, issue 3180). Round 4 of the wash loop polish
-- (docs/playtests/2026-12-15-wash-loop-timing-r4.md): in the claw step the camera looks down into the water, Inky's
-- claws are black on black, and with clawOne only the next claw is marked, so a child missed about one tap in eight.
--
-- With the switch on, every claw still to clip wears a glow in two tones, drawn over the water, the foam and the tub's
-- rim: a butter yellow core in a warm berry brown rim. The core is what reads on black fur, the rim is what reads on
-- white fur, and on orange fur the two together do. The next claw to clip (ScrubController's order: the first paw
-- with a long claw, its lowest numbered long claw) pulses: its core swells a little and warms toward pale butter and
-- back, once every PERIOD seconds. A snipped claw stops glowing at once (Moments.ClawSnipped), and the glow goes with
-- the step (Moments.ClawsDone), with the cat, or with a claw the game hides for any other reason.
--
-- Effects only listen: the claws are found on the cat Model by name (ScrubRules.pieceNumber, kind "Claw"), nothing in
-- the game is changed, and the marks live in one folder in the Workspace, never inside the cat, so a copy of the cat
-- (the photo, the walk out) never carries them. No Highlight is used (they are capped at 31 a client and may not draw
-- at the lowest graphics levels): each claw part gets two BoxHandleAdornments, which draw at every graphics level.
-- Sizes follow the claw's own thickness. A cat with 8 claws of one part each is 16 adornments; only the next claw's are written to each frame.
--
-- Comfort: with Reduced Motion (or Less screen shake, Less sparkle) the next claw does not pulse; it holds the bigger,
-- paler look so it still stands out from the rest. The pulse is under one a second, far below three flashes a second.
--
--   ClawGlow.start(isOn)                    hooks the Moments once; the effect runs only while isOn() is true
--   ClawGlow.show(cat) / ClawGlow.stop()    the glow for one cat's claw step; at most one cat at a time
--   ClawGlow.wave(t) -> number              pure: the pulse at t seconds, 0 to 1
--   ClawGlow.nextClaw(paws) -> (paw?, claw?)   pure: the next claw to clip, by ScrubController's order
--   ClawGlow.nearest(points, at) -> number? pure: the point nearest `at`
--   ClawGlow.look(isNext, wave, still) -> Look   pure: how one claw's glow is drawn
--   ClawGlow.contrast(a, b) -> number       pure: the contrast of two colours, 1 to 21 (the specs' fur check)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))

local ClawGlow = {}

ClawGlow.FLAG = "clawGlow"
ClawGlow.CORE = Color3.fromHex("FFD84D") -- the claw step's own yellow (ScrubController's DOT_COLOR)
ClawGlow.HOT = Color3.fromHex("FFF3C4") -- the pulse's peak: pale butter, never pure white (no flash)
ClawGlow.RIM = Color3.fromHex("662E37") -- the UI's warm berry brown ink (warmTheme)
-- Sizes are shares of the claw part's thinnest side, so the glow fits a small cat's claws and a big cat's alike.
-- A cat's claws are about 0.057 studs thick in the tub and 0.085 apart: the cores stay apart (a gap of a quarter of a
-- claw), the rims meet into one band behind them, and the next claw's swell stays inside its neighbours' rims.
ClawGlow.CORE_PAD = 0.2 -- the core is this much of the claw's thickness bigger than the claw, on every axis
ClawGlow.RIM_PAD = 0.6 -- the rim likewise: a dark line about a fifth of a claw wide all round the core
ClawGlow.SWELL = 0.3 -- the next claw's core and rim grow this much more at the pulse's peak
ClawGlow.PERIOD = 1.2 -- seconds from one pulse peak to the next
ClawGlow.CORE_SEE = 0.05 -- the core's Transparency; a waiting claw's is WAIT_SEE
ClawGlow.WAIT_SEE = 0.15
ClawGlow.RIM_SEE = 0.2
ClawGlow.HIDDEN = 0.99 -- a claw part at this Transparency or more is clipped or not in play
ClawGlow.LOOK_EVERY = 0.1 -- seconds between looks for a claw the game hid, or a cat that left

-- (switch clawPick, issue 3324; Derek on dev, 2026-12-16, with a picture of eight gold bars under blue water: "the
-- nails still can't really be seen through water and should only highlight one at time but show all of them") With
-- clawGlow every claw wore the same yellow box, so the claws read as a row of bars and the next one barely differed.
-- With clawPick on (alone or with clawGlow) every claw still to clip is drawn over the water as a claw: pale ivory,
-- with a thin brown edge, wide at the paw and narrow at its tip. Only the next claw is yellow, bigger, and pulses.
ClawGlow.PICK_FLAG = "clawPick"
ClawGlow.PALE = Color3.fromHex("FFF6E6") -- a waiting claw: a clean claw's ivory, clearly not the yellow of "this one"
ClawGlow.PICK_RIM_PAD = 0.4 -- a waiting claw's brown edge: thinner than the next claw's, so the row stays light
ClawGlow.PICK_RIM_SEE = 0.3
ClawGlow.PICK_HEAT = 0.3 -- the next claw stays yellow at its peak (it only warms this far toward the pale butter)
ClawGlow.TIP_SHARE = 0.4 -- of a claw's length is its narrow tip
ClawGlow.TIP_WIDE = 0.5 -- the tip is this wide, of the claw's own width

-- (switch clawNails, issue 3498; Derek on dev, 2026-12-17, with a picture of the cream claws on a pink paw: "these
-- still look highlighted make the nails look more like nails and not white highlights the yellow highlighting is good
-- tho") clawPick's waiting claws were two flat cream boxes in a berry outline: unlit, square and the brightest thing
-- on the paw, so they read as UI stickers. With clawNails on, a waiting claw is a nail: a pointed cone in a warm horn
-- colour from the paw to the claw's tip, lit by the scene (so it has a light and a shaded side, like a real claw), and
-- coming out of a short pink sheath (the quick and the toe) at the paw.
--
-- (switch clawParts, issue 4598; Derek's iPhone, 2026-12-25: stuck on "All rinsed!", then a magenta screen and a crash)
-- The nails were ConeHandleAdornments with AdornShading.XRayShaded. Other developers report that this shading turns the
-- whole screen black or pink on iPhones and iPads and locks it up, and the claw step's first frame is where Derek's
-- game stopped each time. That drawing is gone for good and clawNails is read by nothing; never use XRay or
-- XRayShaded again (tools/vault-checks.sh). With clawParts on the step uses no adornment at all: a waiting claw is a
-- nail of two ordinary parts (a pointed horn and its pink sheath) and the next claw a glowing yellow part, each welded
-- to the claw, which hides under them on this screen. The close-up's water is nearly clear (clawPick), so they show.
ClawGlow.PARTS_FLAG = "clawParts"
ClawGlow.NAIL = Color3.fromHex("DCC2A8") -- a claw's horn: warm, a step darker than ivory, never a white
ClawGlow.QUICK = Color3.fromHex("E58E9E") -- the pink quick and toe the nail grows out of
ClawGlow.NAIL_WIDE = 0.65 -- the nail's base radius, of the claw part's thinnest side (0.5 is the part's own)
ClawGlow.NAIL_LONG = 1.25 -- the nail's length, of the claw part's longest side: it reaches a little past the part
ClawGlow.QUICK_WIDE = 1.2 -- the sheath's radius, of the nail's base radius: a collar round the nail's root
ClawGlow.QUICK_LONG = 0.35 -- the sheath's length, of the nail's: only the root is pink, the rest is horn

local FOLDER = "CleanACat_Fx_ClawGlow"

-- (clawParts) one ordinary part of a claw's look: its middle, and where its long side (Z) points, in the claw part's
-- own space
export type Piece = {
	name: string,
	middle: Vector3,
	dir: Vector3,
	up: Vector3,
	size: Vector3,
	round: boolean,
	neon: boolean,
	colour: Color3,
}
local pickOn: () -> boolean = function(): boolean
	return false
end
local function partsOn(): boolean
	local ok, on = pcall(function(): boolean
		local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
		return LiveFlags.isOn(ClawGlow.PARTS_FLAG) == true
	end)
	return ok and on == true
end

-- (calmTips, issue 5341) No claw is yellow: the next one looks like the rest, and any claw can be tapped.
local function calmOn(): boolean
	local ok, on = pcall(function(): boolean
		local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
		return LiveFlags.isOn("calmTips") == true
	end)
	return ok and on == true
end

export type Look = {
	see: number, -- the core's Transparency
	rimSee: number,
	grow: number, -- added to the core and the rim on every axis, as a share of the claw's thickness
	front: boolean, -- drawn over the other claws' glow (the next claw)
	heat: number, -- 0 the core's own yellow, 1 the pale peak
	pale: boolean?, -- (clawPick) a waiting claw: ivory, not yellow
	rimPad: number?, -- (clawPick) the rim's pad when it is not RIM_PAD
	nail: boolean?, -- (clawParts) a waiting claw drawn as a nail
}

-- The pulse at `t` seconds: 0 at rest, 1 at the peak, a smooth sine PERIOD long. Never NaN.
function ClawGlow.wave(t: number): number
	if t ~= t or t == math.huge or t == -math.huge then
		return 0
	end
	return 0.5 - 0.5 * math.cos(t / ClawGlow.PERIOD * 2 * math.pi)
end

-- How one claw's glow is drawn: `isNext` for the next claw to clip, `wave` the pulse now (0 to 1), `still` for
-- Reduced Motion. A waiting claw is steady. The next claw swells and warms with the pulse; when still it holds the
-- half way look, so it is the biggest and palest of them without moving.
function ClawGlow.look(
	isNext: boolean,
	wave: number,
	still: boolean,
	pick: boolean?,
	nail: boolean?
): Look
	if not isNext and nail then
		return {
			see = 0,
			rimSee = 1,
			grow = 0,
			heat = 0,
			front = false,
			nail = true,
		}
	end
	if not isNext and pick then
		return {
			see = 0,
			rimSee = ClawGlow.PICK_RIM_SEE,
			grow = 0,
			heat = 0,
			front = false,
			pale = true,
			rimPad = ClawGlow.PICK_RIM_PAD,
		}
	end
	if not isNext then
		return {
			see = ClawGlow.WAIT_SEE,
			rimSee = ClawGlow.RIM_SEE,
			grow = 0,
			heat = 0,
			front = false,
		}
	end
	local w = if still then 0.5 else math.clamp(if wave == wave then wave else 0, 0, 1)
	return {
		see = ClawGlow.CORE_SEE,
		rimSee = ClawGlow.RIM_SEE,
		grow = ClawGlow.SWELL * w,
		heat = if pick then w * ClawGlow.PICK_HEAT else w,
		front = true,
	}
end

-- (clawPick) A claw's two boxes, so it is wide at the paw and narrow at its tip. `size` is the claw part's, `toTip`
-- +1 or -1: which way along its longest side the tip is. Returns the base's size and offset in the part's own
-- space, then the tip's. The two meet end to end and together are as long as the claw.
function ClawGlow.taper(size: Vector3, toTip: number): (Vector3, Vector3, Vector3, Vector3)
	local long = math.max(size.X, size.Y, size.Z)
	local axis = if size.X >= long
		then Vector3.xAxis
		elseif size.Y >= long then Vector3.yAxis
		else Vector3.zAxis
	local way = if toTip < 0 then -1 else 1
	local tipLong = long * ClawGlow.TIP_SHARE
	local baseLong = long - tipLong
	local across = Vector3.one - axis
	local baseSize = size * across + axis * baseLong
	local tipSize = size * across * ClawGlow.TIP_WIDE + axis * tipLong
	return baseSize, axis * (-way * tipLong / 2), tipSize, axis * (way * baseLong / 2)
end

-- (clawParts) A claw part's nail and sheath, in the part's own space. `size` is the claw part's, `toTip` +1 or -1:
-- which way along its longest side the tip is. Both start at the paw end of the part and point to the tip. Returns
-- the nail's root and direction, an up for its frame, its radius and length, then the sheath's radius and length (it shares the nail's frame).
function ClawGlow.nail(
	size: Vector3,
	toTip: number
): (Vector3, Vector3, Vector3, number, number, number, number)
	local long = math.max(size.X, size.Y, size.Z)
	local thin = math.min(size.X, size.Y, size.Z)
	local axis = if size.X >= long
		then Vector3.xAxis
		elseif size.Y >= long then Vector3.yAxis
		else Vector3.zAxis
	local way = if toTip < 0 then -1 else 1
	local dir = axis * way
	local root = -dir * long / 2
	local up = if axis == Vector3.yAxis then Vector3.xAxis else Vector3.yAxis
	local radius = thin * ClawGlow.NAIL_WIDE
	local length = long * ClawGlow.NAIL_LONG
	return root, dir, up, radius, length, radius * ClawGlow.QUICK_WIDE, length * ClawGlow.QUICK_LONG
end

-- (clawParts) The three parts of a claw's look: the nail (a stretched egg from the paw to past the claw's tip), its
-- pink sheath over the root, and the yellow part the claw's own size for its turn.
function ClawGlow.pieces(size: Vector3, toTip: number): (Piece, Piece, Piece)
	local root, dir, up, radius, length, quickRadius, quickLength = ClawGlow.nail(size, toTip)
	local function egg(name: string, wide: number, long: number, colour: Color3): Piece
		return {
			name = name,
			middle = root + dir * (long / 2),
			dir = dir,
			up = up,
			size = Vector3.new(wide * 2, wide * 2, long),
			round = true,
			neon = false,
			colour = colour,
		}
	end
	return egg("ClawNail", radius, length, ClawGlow.NAIL),
		egg("ClawNailQuick", quickRadius, quickLength, ClawGlow.QUICK),
		{
			name = "ClawNext",
			middle = Vector3.zero,
			dir = Vector3.zAxis,
			up = Vector3.yAxis,
			size = size,
			round = false,
			neon = true,
			colour = ClawGlow.CORE,
		}
end

-- The next claw to clip. `paws` lists each front paw in order, and for each claw of it in order whether it is still
-- long. As ScrubController picks it: the first paw with a long claw, and its first long claw. Nil for none.
function ClawGlow.nextClaw(paws: { { boolean } }): (number?, number?)
	for pawIndex, claws in paws do
		for clawIndex, long in claws do
			if long then
				return pawIndex, clawIndex
			end
		end
	end
	return nil, nil
end

-- The index in `points` nearest `at`; nil for an empty list. `skip[index]` true leaves that point out.
function ClawGlow.nearest(points: { Vector3 }, at: Vector3, skip: { [number]: boolean }?): number?
	local best: number? = nil
	local bestDistance = math.huge
	for index, point in points do
		if skip and skip[index] then
			continue
		end
		local distance = (point - at).Magnitude
		if distance < bestDistance then
			best = index
			bestDistance = distance
		end
	end
	return best
end

local function channel(value: number): number
	return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
end

local function luminance(colour: Color3): number
	return 0.2126 * channel(colour.R) + 0.7152 * channel(colour.G) + 0.0722 * channel(colour.B)
end

-- The contrast of two colours as the web's WCAG rule counts it: 1 (the same) to 21 (black on white).
function ClawGlow.contrast(a: Color3, b: Color3): number
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- How many studs a glow layer is bigger than a claw part of `size`, on every axis: `pad` (CORE_PAD or RIM_PAD) plus
-- `grow`, as shares of the part's thinnest side.
function ClawGlow.padded(size: Vector3, pad: number, grow: number): number
	return math.min(size.X, size.Y, size.Z) * (pad + grow)
end

-- The better of the core's and the rim's contrast with `fur`: one of the two tones must stand out on any coat.
function ClawGlow.reads(fur: Color3): number
	return math.max(ClawGlow.contrast(ClawGlow.CORE, fur), ClawGlow.contrast(ClawGlow.RIM, fur))
end

type Mark = {
	part: BasePart,
	size: Vector3,
	core: BoxHandleAdornment?, -- nil with clawParts: no adornment is made
	rim: BoxHandleAdornment?,
	-- (clawPick) the narrow tip's two boxes, and the base's and the tip's sizes and places in the part's space
	tipCore: BoxHandleAdornment?,
	tipRim: BoxHandleAdornment?,
	baseSize: Vector3?,
	baseAt: Vector3?,
	tipSize: Vector3?,
	tipAt: Vector3?,
	-- (clawParts) the nail and its pink sheath, shown while the claw waits, and the yellow part shown when it is next
	nail: Part?,
	quick: Part?,
	lit: Part?,
}
type Claw = { paw: number, index: number, first: BasePart, marks: { Mark }, long: boolean }
type Shown = {
	cat: Model,
	claws: { Claw },
	paws: { { boolean } },
	next: Claw?,
	beat: RBXScriptConnection?,
	startedAt: number,
	lookedAt: number,
	pick: boolean, -- (clawPick) read once as the step starts
	parts: boolean, -- (clawParts) read once as the step starts
	calm: boolean, -- (calmTips) read once as the step starts
}

local shown: Shown? = nil
local comfort: any = nil

local function still(): boolean
	if comfort == nil then
		local effects: Instance? = script.Parent
		local client: Instance? = if effects then effects.Parent else nil
		local ui: Instance? = if client then client:FindFirstChild("UI") else nil
		local module: Instance? = if ui then ui:FindFirstChild("Comfort") else nil
		comfort = if module and module:IsA("ModuleScript") then require(module) :: any else false
	end
	return comfort ~= false and comfort.reducedMotion() == true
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

local function draw(mark: Mark, look: Look)
	local nail, quick, lit = mark.nail, mark.quick, mark.lit
	if nail and quick and lit then
		local waits = look.nail == true
		nail.Transparency = if waits then 0 else 1
		quick.Transparency = if waits then 0 else 1
		lit.Transparency = if waits then 1 else 0
		if not waits then
			local pad = ClawGlow.padded(mark.size, ClawGlow.CORE_PAD, look.grow)
			lit.Size = mark.size + Vector3.new(pad, pad, pad)
			lit.Color = ClawGlow.CORE:Lerp(ClawGlow.HOT, look.heat)
		end
		return
	end
	local coreBox, rimBox = mark.core, mark.rim
	if coreBox == nil or rimBox == nil then
		return
	end
	local core = ClawGlow.padded(mark.size, ClawGlow.CORE_PAD, look.grow)
	local rim = ClawGlow.padded(mark.size, look.rimPad or ClawGlow.RIM_PAD, look.grow)
	local colour = if look.pale then ClawGlow.PALE else ClawGlow.CORE:Lerp(ClawGlow.HOT, look.heat)
	local baseSize = mark.baseSize or mark.size
	coreBox.Size = baseSize + Vector3.new(core, core, core)
	coreBox.Color3 = colour
	coreBox.Transparency = look.see
	coreBox.ZIndex = if look.front then 7 else 4
	rimBox.Size = baseSize + Vector3.new(rim, rim, rim)
	rimBox.Transparency = look.rimSee
	rimBox.ZIndex = if look.front then 6 else 3
	local tipCore, tipRim, tipSize = mark.tipCore, mark.tipRim, mark.tipSize
	if tipCore and tipRim and tipSize then
		tipCore.Size = tipSize + Vector3.new(core, core, core)
		tipCore.Color3 = colour
		tipCore.Transparency = look.see
		tipCore.ZIndex = coreBox.ZIndex
		tipRim.Size = tipSize + Vector3.new(rim, rim, rim)
		tipRim.Transparency = look.rimSee
		tipRim.ZIndex = rimBox.ZIndex
	end
end

local function drop(claw: Claw)
	claw.long = false
	for _, mark in claw.marks do
		if mark.core then
			mark.core:Destroy()
		end
		if mark.rim then
			mark.rim:Destroy()
		end
		if mark.tipCore then
			mark.tipCore:Destroy()
		end
		if mark.tipRim then
			mark.tipRim:Destroy()
		end
		if mark.nail then
			mark.nail:Destroy()
		end
		if mark.quick then
			mark.quick:Destroy()
		end
		if mark.lit then
			mark.lit:Destroy()
			mark.part.LocalTransparencyModifier = 0 -- the claw itself again: a snip shortens and fades it
		end
	end
	claw.marks = {}
end

-- Picks the next claw again and draws every claw: the waiting ones steady, the next one as the pulse stands now.
local function retarget(s: Shown)
	for _, claw in s.claws do
		s.paws[claw.paw][claw.index] = claw.long
	end
	local pawIndex, clawIndex = ClawGlow.nextClaw(s.paws)
	s.next = nil
	local rest = ClawGlow.look(false, 0, false, s.pick, s.parts)
	for _, claw in s.claws do
		if not claw.long then
			continue
		end
		if not s.calm and claw.paw == pawIndex and claw.index == clawIndex then
			s.next = claw
			local look =
				ClawGlow.look(true, ClawGlow.wave(os.clock() - s.startedAt), still(), s.pick)
			for _, mark in claw.marks do
				draw(mark, look) -- at once, not a frame later
			end
		else
			for _, mark in claw.marks do
				draw(mark, rest)
			end
		end
	end
end

function ClawGlow.stop()
	local s = shown
	if s == nil then
		return
	end
	shown = nil
	if s.beat then
		s.beat:Disconnect()
	end
	for _, claw in s.claws do
		drop(claw)
	end
	local held = Workspace:FindFirstChild(FOLDER)
	if held then
		held:ClearAllChildren() -- nothing of an older cat is ever left behind
	end
end

local function step(s: Shown)
	local now = os.clock()
	if now - s.lookedAt >= ClawGlow.LOOK_EVERY then
		s.lookedAt = now
		if not s.cat:IsDescendantOf(Workspace) then
			ClawGlow.stop()
			return
		end
		local changed = false
		local left = 0
		for _, claw in s.claws do
			if
				claw.long
				and (claw.first.Parent == nil or claw.first.Transparency >= ClawGlow.HIDDEN)
			then
				drop(claw) -- hidden by the game (a roll back, a clip this module was not told of)
				changed = true
			end
			if claw.long then
				left += 1
			end
		end
		if left == 0 then
			ClawGlow.stop()
			return
		end
		if changed then
			retarget(s)
		end
	end
	local target = s.next
	if target then
		local look = ClawGlow.look(true, ClawGlow.wave(now - s.startedAt), still(), s.pick)
		for _, mark in target.marks do
			draw(mark, look)
		end
	end
end

-- (clawParts) One ordinary part riding on a claw, unseen until draw shows it.
local function rider(claw: BasePart, piece: Piece, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = piece.name
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false -- a tap still finds the paw
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.Material = if piece.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = piece.colour
	part.Transparency = 1
	part.Size = piece.size
	part.CFrame = claw.CFrame * CFrame.lookAt(piece.middle, piece.middle + piece.dir, piece.up)
	if piece.round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = claw
	weld.Part1 = part
	weld.Parent = part
	part.Parent = parent
	return part
end

-- (clawParts) A claw's nail, its pink sheath and its yellow part, with the claw itself hidden under them.
local function solid(part: BasePart, toTip: number, parent: Instance): Mark
	local nail, quick, lit = ClawGlow.pieces(part.Size, toTip)
	local mark: Mark = {
		part = part,
		size = part.Size,
		nail = rider(part, nail, parent),
		quick = rider(part, quick, parent),
		lit = rider(part, lit, parent),
	}
	part.LocalTransparencyModifier = 1
	return mark
end

-- Which way along its longest side a claw part's tip is: the end further from its paw (the leg Model's middle).
local function tipWay(part: BasePart, leg: Model): number
	local longest = math.max(part.Size.X, part.Size.Y, part.Size.Z)
	local along = if part.Size.X >= longest
		then part.CFrame.XVector
		elseif part.Size.Y >= longest then part.CFrame.YVector
		else part.CFrame.ZVector
	return if (part.Position - leg:GetBoundingBox().Position):Dot(along) < 0 then -1 else 1
end

-- The glow for `cat`'s claw step: every claw of it still long. Any other cat's glow goes first.
function ClawGlow.show(cat: Model)
	ClawGlow.stop()
	type Found = { order: number, model: Model }
	local found: { Found } = {}
	for _, descendant in cat:GetDescendants() do
		if descendant:IsA("Model") then
			local order = ScrubRules.pieceNumber(descendant.Name, "Claw")
			if order then
				table.insert(found, { order = order, model = descendant :: Model })
			end
		end
	end
	table.sort(found, function(a: Found, b: Found): boolean
		return a.order < b.order
	end)
	local calm = calmOn()
	local s: Shown = {
		cat = cat,
		claws = {},
		paws = {},
		next = nil,
		beat = nil,
		startedAt = os.clock(),
		lookedAt = os.clock(),
		pick = pickOn() or calm, -- (calmTips) a waiting claw without clawPick is yellow too
		calm = calm,
		parts = partsOn(),
	}
	local pawOf: { [Instance]: number } = {}
	local held: Folder? = nil
	for _, entry in found do
		local leg = entry.model.Parent
		if leg == nil or not leg:IsA("Model") then
			continue -- ScrubController leaves a claw outside a leg Model out of the step too
		end
		local paw: number = pawOf[leg] or 0
		if paw == 0 then
			local fresh: { boolean } = {}
			table.insert(s.paws, fresh)
			paw = #s.paws
			pawOf[leg] = paw
		end
		local parts: { BasePart } = {}
		for _, descendant in entry.model:GetDescendants() do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant :: BasePart)
			end
		end
		local first: BasePart? = parts[1]
		local long = first ~= nil and first.Transparency < ClawGlow.HIDDEN
		table.insert(s.paws[paw], long)
		if first == nil then
			continue
		end
		local claw: Claw =
			{ paw = paw, index = #s.paws[paw], first = first, marks = {}, long = long }
		if long then
			held = held or folder()
			for _, part in parts do
				if s.parts then
					table.insert(
						claw.marks,
						solid(part, tipWay(part, leg :: Model), held :: Folder)
					)
					continue
				end
				local rim = Instance.new("BoxHandleAdornment")
				rim.Name = "ClawGlowRim"
				rim.Adornee = part
				rim.Color3 = ClawGlow.RIM
				rim.AlwaysOnTop = true
				rim.ZIndex = 3 -- under every core; draw() lifts the next claw's two over the rest
				rim.Parent = held
				local core = Instance.new("BoxHandleAdornment")
				core.Name = "ClawGlowCore"
				core.Adornee = part
				core.AlwaysOnTop = true
				core.ZIndex = 4
				core.Parent = held
				local mark: Mark = { part = part, size = part.Size, core = core, rim = rim }
				if s.pick then
					local toTip = tipWay(part, leg :: Model)
					local baseSize, baseAt, tipSize, tipAt = ClawGlow.taper(part.Size, toTip)
					mark.baseSize, mark.baseAt, mark.tipSize, mark.tipAt =
						baseSize, baseAt, tipSize, tipAt
					rim.CFrame = CFrame.new(baseAt)
					core.CFrame = CFrame.new(baseAt)
					local tipRim = rim:Clone() :: BoxHandleAdornment
					tipRim.CFrame = CFrame.new(tipAt)
					tipRim.Parent = held
					local tipCore = core:Clone() :: BoxHandleAdornment
					tipCore.CFrame = CFrame.new(tipAt)
					tipCore.Parent = held
					mark.tipRim, mark.tipCore = tipRim, tipCore
				end
				table.insert(claw.marks, mark)
			end
		end
		table.insert(s.claws, claw)
	end
	if held == nil then
		return -- no long claw: nothing to show, no loop
	end
	shown = s
	retarget(s)
	s.beat = RunService.Heartbeat:Connect(function()
		if shown == s then
			step(s)
		end
	end)
end

-- A claw of `cat` was snipped at `at` (its tip): that claw stops glowing at once and the pulse moves on.
function ClawGlow.snipped(cat: Model, at: Vector3)
	local s = shown
	if s == nil or s.cat ~= cat then
		return
	end
	local points: { Vector3 } = {}
	local skip: { [number]: boolean } = {}
	for index, claw in s.claws do
		-- ScrubController's tip is the middle of the claw Model's box; for a hold it is the first part's place
		local model = claw.first.Parent
		points[index] = if model and model:IsA("Model")
			then (model :: Model):GetBoundingBox().Position
			else claw.first.Position
		skip[index] = not claw.long
	end
	local index = ClawGlow.nearest(points, at, skip)
	if index == nil then
		return
	end
	drop(s.claws[index])
	for _, claw in s.claws do
		if claw.long then
			retarget(s)
			return
		end
	end
	ClawGlow.stop()
end

local started = false

-- Hooks the Moments once. Every hook asks isOn() first, so with the switch off no claw is looked for and no loop runs.
function ClawGlow.start(isOn: () -> boolean, isPick: (() -> boolean)?)
	if started then
		return
	end
	started = true
	if isPick then
		pickOn = isPick -- (clawPick) EffectsController's read of the switch
	end
	local Moments = require(Shared:WaitForChild("Moments")) :: any
	Moments.ClawsStart:Connect(function(cat: Model)
		if isOn() then
			ClawGlow.show(cat)
		elseif shown then
			ClawGlow.stop() -- switched off since the last cat
		end
	end)
	Moments.ClawSnipped:Connect(function(cat: Model, at: Vector3)
		if shown then
			if isOn() then
				ClawGlow.snipped(cat, at)
			else
				ClawGlow.stop()
			end
		end
	end)
	local function done(cat: Model)
		local s = shown
		if s and s.cat == cat then
			ClawGlow.stop()
		end
	end
	Moments.ClawsDone:Connect(done)
	Moments.PhotoTaken:Connect(done)
end

return ClawGlow
