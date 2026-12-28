--!strict
-- GrimeCoat: a dirty cat looks dirty all over, not only where its mud blobs sit (switch grimeCoat, issue 2600; Derek
-- 2026-12-09: "make it so cats show with more dirt as thats one of the main things we show in the ads/game a lot").
--
-- Every dirty cat model (root attribute `Dirty`, Model-Agent's dirty cats) gets a grimy film on its coat: each coat
-- part's colour is pulled toward a mud colour, most at the paws and belly and least on the head, a little more or less
-- part by part so it reads as smudges, and more the dirtier the cat (its dirt level 1 to 4). The film fades as the cat
-- is washed and is gone when it is clean:
--   * the cat in the tub: with each mud patch scrubbed off (Moments.MudPatchCleared) and all of it at the reveal
--     (Moments.CatClean). (switch scrubSpot, issue 3347; Derek 2026-12-16: "the dirt section should not just fully go
--     down whenever someone scrubs anywhere") with that switch on a part of the coat loses its film with the mud near
--     that part (ScrubSpotRules.filmShare), not with the mud left on the whole cat. BrushShine owns that coat's colours, so the film goes through BrushShine.setGrime;
--   * a helper's cat on a wash stand: as its WorkerProgress fills, over the same stretch its mud goes
--     (DirtRules.HELPER_FROM to HELPER_TO);
--   * any other copy (the line, the carrier, a held cat, a friend's tub): from the mud pieces it still has, so a copy
--     trimmed to a lower level, or losing its pieces, gets lighter with them.
-- Only colours change: no mud patch, step, timing or remote. Eyes, mud, tangles, fluff, claws, lather, props and
-- anything glowing or see-through keep their colours.
--
-- Client only and cosmetic. Phone budget: no new instances; one Workspace DescendantAdded watcher that looks at
-- Models only, and colour writes only when a cat appears or its share changes (a short fade loop runs only while a
-- tub cat's film is fading).
--
-- API
--   GrimeCoat.start()                                   watches Workspace (with the switch on)
--   GrimeCoat.cleared(cat, at, left) -> boolean, GrimeCoat.clean(cat)   the two moments of the tub's cat; the wash the
--                                                       owner watches (Spa/WashLookDraw, issue 4755) has no Moments
--   GrimeCoat.levelFrom(attribute, mudLeft, mudAt) -> number   pure: the dirt level to show (0 to 4)
--   GrimeCoat.filthy(level, on) -> boolean              pure: whether `level` wears the heavy film (switch `on`)
--   GrimeCoat.amount(level, height, jitter, filthy?, low?) -> number  pure: how far a part goes toward the mud colour
--   GrimeCoat.target(dry, filthy?) -> (Color3, number)  pure: the mud colour for fur `dry`, and its strength
--   GrimeCoat.mix(dry, amount, filthy?) -> Color3       pure: `dry` with `amount` (0 to 1) of its grime
--
-- (switch filthyFilm, issue 3129; Derek 2026-12-15: "also make it look dirtier") a filthy cat (dirt level 4) wears a
-- much heavier film than level 3: it goes FILTHY of the way at the paws (cap FILTHY_MOST) toward darker, wetter mud
-- swatches, and dark coats take a stronger dust. Levels 1 to 3 are unchanged, and the film still fades with the mud.
--   GrimeCoat.helperShare(progress) -> number           pure: the share of the film left at a helper's progress
--
-- (switch lowDirt, issue 3787; Derek 2026-12-21: "on the lower dirt levels its not showing as much") levels 1 and 2
-- take a little more film (LOW_LEVEL: 42% and 47% at the paws, from 34% and 42%), still under level 3's 50%, so the
-- order stays 1 < 2 < 3 < 4. The main fix is DirtRules.LOW_PIECES (more mud patches on those levels); the film is
-- kept light so the coat never reads as dyed.
--
-- (switch trueBrown, issue 4628; Derek 2026-12-25: "Sometimes the dirt brown looks like murky brown grayish instead of
-- actual brown.") the drab and dust shades that pale and dark fur took are nearly grey, on the mud pieces and in the
-- film, and brown mixed into grey or blue fur turns grey. With the switch on every mud piece wears a true brown
-- (PIECE_BROWN, by the shade it was built in), and the film (filmed) pulls toward a warm brown: all the way on warm
-- fur, and about a third to a half as far on white fur (never greyer than a light tan) and on every other coat, which
-- keep their own colour so the patches carry the dirt. Look sheet: library/areas/motion-fx/tools/true_brown_sheet.py (same numbers).
--
-- (switch deepBrown, issue 4899) on brown fur the true brown is the fur's own colour, so a dirty Cocoa or Hazel looked
-- clean. A cat whose main fur is one of BROWN_FUR wears its mud in two deep browns (PIECE_DEEP) instead; every other
-- cat keeps the true brown. Needs trueBrown on. The card pictures use the same shades and furs
-- (assets/clean-a-cat/blender/palette.py DEEP_BROWN and BROWN_FUR): change both together.
--
-- (switch dirtWhole, issue 4925) a cat the server puts on a helper's stand reaches the device as an empty model, its
-- pieces a moment later, so a coat done once met only the first few and the rest of the mud stayed grey. With the
-- switch on every later piece gets its brown and its film too, and the brown fur choice above is made again from the
-- fur that is here by then.
--   GrimeCoat.pieceBrown(color, deep?) -> Color3?       pure: the brown for a mud piece's built shade, else nil
--   GrimeCoat.brownFur(fur) -> boolean                  pure: whether mud on this main fur is drawn deep
--   GrimeCoat.mainFur(coat) -> Color3?                  pure: the colour that fills most of a coat's parts
--   GrimeCoat.filmed(dry, amount, filthy, brown) -> Color3  pure: fur `dry` under its whole film, `brown` the switch
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))

local BrushShine = require(script.Parent:WaitForChild("BrushShine"))

local GrimeCoat = {}

GrimeCoat.FLAG = "grimeCoat"
GrimeCoat.FILTHY_FLAG = "filthyFilm"
GrimeCoat.DIRTY_ATTRIBUTE = "Dirty" -- on the root of every dirty cat model
GrimeCoat.PROGRESS_ATTRIBUTE = "WorkerProgress" -- 0 to 1 on a helper's cat (WorkerRules.PROGRESS_ATTRIBUTE)

-- How far the paws and belly go toward the mud colour at each dirt level (1 to 4); the top of the head goes TOP of it.
GrimeCoat.LEVEL = table.freeze({ 0.34, 0.42, 0.5, 0.58 }) :: { number }
GrimeCoat.LOW_LEVEL = table.freeze({ 0.42, 0.47, 0.5, 0.58 }) :: { number } -- (lowDirt)
GrimeCoat.TOP = 0.5
GrimeCoat.JITTER = 0.25 -- each part 25% more or less, so the film reads as smudges, not a dyed coat
GrimeCoat.MOST = 0.7 -- never past this, so the cat's own colours still show

-- The mud colours, the same swatches as the mud pieces (assets/clean-a-cat/blender/palette.py, dirt.py _mud_for):
-- brown on most fur, the duller drab on pale fur (brown on white read as a brown coat, #155) and pale dust on dark fur,
-- where brown would vanish. Dark fur takes less, so a black cat looks dusty, not tan.
GrimeCoat.MUD = Color3.fromHex("5A4632")
GrimeCoat.DRAB = Color3.fromHex("6B6252")
GrimeCoat.DUST = Color3.fromHex("A39683")
GrimeCoat.PALE = 0.72 -- fur lighter than this takes the drab
GrimeCoat.DARK = 0.28 -- fur darker than this takes the dust
GrimeCoat.DARK_STRENGTH = 0.6
-- (filthyFilm) the heavy film on a level 4 cat: further, darker and with a stronger dust on dark coats
GrimeCoat.FILTHY = 0.75
GrimeCoat.FILTHY_MOST = 0.85
GrimeCoat.FILTHY_MUD = Color3.fromHex("3F2E20")
GrimeCoat.FILTHY_DRAB = Color3.fromHex("54493A")
GrimeCoat.FILTHY_DARK_STRENGTH = 0.85
-- (trueBrown) each shade the mud pieces are built in (palette.py mud, mud_wet, mud_drab, mud_drab_wet, mud_dust_wet) and
-- the true brown it wears instead; the wet shades stay the lighter ones, and dark fur keeps the lightest
GrimeCoat.BROWN_FLAG = "trueBrown"
GrimeCoat.PIECE_BROWN = table.freeze({
	table.freeze({ from = Color3.fromHex("5A4632"), to = Color3.fromHex("5E3D20") }),
	table.freeze({ from = Color3.fromHex("735A43"), to = Color3.fromHex("764E2A") }),
	table.freeze({ from = Color3.fromHex("6B6252"), to = Color3.fromHex("6B4626") }),
	table.freeze({ from = Color3.fromHex("7E735F"), to = Color3.fromHex("7D5631") }),
	table.freeze({ from = Color3.fromHex("877B6A"), to = Color3.fromHex("7A5432") }),
}) :: { { from: Color3, to: Color3 } }
-- (deepBrown) the same shades on a cat whose main fur is one of BROWN_FUR: Cocoa, Hazel, Fudge, Bramble, Acorn, Waffle
-- and Bean. The true browns are under 15 from these furs (CIE76), or under 12 once the film is on; these are 15 or more.
GrimeCoat.DEEP_FLAG = "deepBrown"
GrimeCoat.PIECE_DEEP = table.freeze({
	table.freeze({ from = Color3.fromHex("5A4632"), to = Color3.fromHex("3F2813") }),
	table.freeze({ from = Color3.fromHex("735A43"), to = Color3.fromHex("4A2F17") }),
	table.freeze({ from = Color3.fromHex("6B6252"), to = Color3.fromHex("3F2813") }),
	table.freeze({ from = Color3.fromHex("7E735F"), to = Color3.fromHex("4A2F17") }),
	table.freeze({ from = Color3.fromHex("877B6A"), to = Color3.fromHex("4A2F17") }),
}) :: { { from: Color3, to: Color3 } }
GrimeCoat.BROWN_FUR = table.freeze({
	Color3.fromHex("7A4F2E"),
	Color3.fromHex("7D5539"),
	Color3.fromHex("8C5F3C"),
	Color3.fromHex("6E5140"),
	Color3.fromHex("A0683A"),
	Color3.fromHex("A27A55"),
	Color3.fromHex("8E4A2C"),
}) :: { Color3 }
GrimeCoat.WHOLE_FLAG = "dirtWhole"
GrimeCoat.BROWN_FILM = Color3.fromHex("7A4C22")
GrimeCoat.BROWN_FILTHY = Color3.fromHex("55351A")
GrimeCoat.BROWN_DARK = Color3.fromHex("7A5432") -- on dark fur
GrimeCoat.WARM_FUR = 0.12 -- fur this much redder than it is blue is warm
GrimeCoat.WHITE_FUR = 0.09 -- pale fur less saturated than this is white; pale mint or lilac keeps its own colour
GrimeCoat.PALE_LESS = 0.35 -- white fur takes this much of the film; at 0.7 a dirty white cat read as a beige cat
GrimeCoat.COOL_LESS = 0.45 -- grey, blue, black, mint and lilac fur this much
GrimeCoat.TAN = 0.28 -- white and warm fur under the film is at least this saturated ...
GrimeCoat.TAN_AT = 0.35 -- ... from this much film on, less under less film
GrimeCoat.SKIP_DARK = 0.12 -- parts darker than this (pupils, noses) keep their colour

GrimeCoat.FADE_SECONDS = 0.35 -- the tub cat's film eases to each new share over this

-- Piece models whose parts are never grimed: the mud and tangles carry their own look, the rest are not fur.
local SKIP_PIECES =
	{ "_Mud%d*$", "_Tangle%d*$", "_Fluff%d*$", "_Claw%d*$", "_Lather%d*$", "_Eye%d*$", "_Prop" }
local SKIP_MATERIALS = {
	[Enum.Material.Neon] = true,
	[Enum.Material.Glass] = true,
	[Enum.Material.ForceField] = true,
}

local function luminance(c: Color3): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

function GrimeCoat.levelFrom(attribute: unknown, mudLeft: number, mudAt: { number? }): number
	local fixed = DirtRules.levelOf(attribute)
	if fixed then
		return fixed
	end
	if mudLeft <= 0 then
		return 0
	end
	for level = 1, DirtRules.LEVELS do
		local at = mudAt[level]
		if at ~= nil and mudLeft <= at then
			return level
		end
	end
	-- a model with no per-level counts (or more mud than they list) shows the middle look
	return if mudAt[1] == nil then 2 else DirtRules.LEVELS
end

function GrimeCoat.filthy(level: number, on: boolean): boolean
	return on and level >= DirtRules.LEVELS
end

function GrimeCoat.amount(
	level: number,
	height: number,
	jitter: number,
	filthy: boolean?,
	low: boolean?
): number
	local base = (if low then GrimeCoat.LOW_LEVEL else GrimeCoat.LEVEL)[math.clamp(
		math.floor(level),
		1,
		DirtRules.LEVELS
	)]
	if level < 1 then
		return 0
	end
	local most = GrimeCoat.MOST
	if filthy then
		base = GrimeCoat.FILTHY
		most = GrimeCoat.FILTHY_MOST
	end
	local h = math.clamp(height, 0, 1)
	local along = 1 - (1 - GrimeCoat.TOP) * h * h -- the lower half stays near full, the head eases off
	local j = 1 + GrimeCoat.JITTER * (2 * math.clamp(jitter, 0, 1) - 1)
	return math.clamp(base * along * j, 0, most)
end

function GrimeCoat.target(dry: Color3, filthy: boolean?): (Color3, number)
	local lum = luminance(dry)
	if lum < GrimeCoat.DARK then
		return GrimeCoat.DUST,
			if filthy then GrimeCoat.FILTHY_DARK_STRENGTH else GrimeCoat.DARK_STRENGTH
	elseif lum > GrimeCoat.PALE then
		return if filthy then GrimeCoat.FILTHY_DRAB else GrimeCoat.DRAB, 1
	end
	return if filthy then GrimeCoat.FILTHY_MUD else GrimeCoat.MUD, 1
end

function GrimeCoat.mix(dry: Color3, amount: number, filthy: boolean?): Color3
	if amount <= 0 then
		return dry
	end
	local mud, strength = GrimeCoat.target(dry, filthy)
	return dry:Lerp(mud, math.clamp(amount * strength, 0, 1))
end

-- The same colour, give or take the rounding the model files store it with.
local function same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) < 0.006
		and math.abs(a.G - b.G) < 0.006
		and math.abs(a.B - b.B) < 0.006
end

function GrimeCoat.pieceBrown(color: Color3, deep: boolean?): Color3?
	local pairsOf: { { from: Color3, to: Color3 } } = if deep
		then GrimeCoat.PIECE_DEEP
		else GrimeCoat.PIECE_BROWN
	for _, pair in pairsOf do
		if same(pair.from, color) then
			return pair.to
		end
	end
	return nil
end

function GrimeCoat.brownFur(fur: Color3): boolean
	for _, brown in GrimeCoat.BROWN_FUR do
		if same(brown, fur) then
			return true
		end
	end
	return false
end

export type Fur = { color: Color3, fill: number } -- one coat part: its own colour and how much room it takes

function GrimeCoat.mainFur(coat: { Fur }): Color3?
	local fills: { [string]: number } = {}
	local main: Color3? = nil
	local most = 0
	for _, part in coat do
		local key = part.color:ToHex()
		local fill = (fills[key] or 0) + part.fill
		fills[key] = fill
		if fill > most then
			main, most = part.color, fill
		end
	end
	return main
end

function GrimeCoat.filmed(dry: Color3, amount: number, filthy: boolean?, brown: boolean?): Color3
	if amount <= 0 or not brown then
		return GrimeCoat.mix(dry, amount, filthy)
	end
	local _, strength = GrimeCoat.target(dry, filthy)
	local lum = luminance(dry)
	local mud = if lum < GrimeCoat.DARK
		then GrimeCoat.BROWN_DARK
		elseif filthy then GrimeCoat.BROWN_FILTHY
		else GrimeCoat.BROWN_FILM
	local warm = dry.R - dry.B > GrimeCoat.WARM_FUR
	local _, own = dry:ToHSV()
	local pale = lum > GrimeCoat.PALE and own < GrimeCoat.WHITE_FUR
	local share = amount * strength
	if not warm then
		share *= if pale then GrimeCoat.PALE_LESS else GrimeCoat.COOL_LESS
	end
	local out = dry:Lerp(mud, math.clamp(share, 0, 1))
	if warm or pale then
		local _, saturation, value = out:ToHSV()
		local least = GrimeCoat.TAN * math.min(1, share / GrimeCoat.TAN_AT)
		if saturation < least then
			local hue = mud:ToHSV()
			return Color3.fromHSV(hue, least, value)
		end
	end
	return out
end

local function brownOn(): boolean
	return LiveFlags.isOn(GrimeCoat.BROWN_FLAG)
end

local function filthyAt(level: number): boolean
	return GrimeCoat.filthy(level, LiveFlags.isOn(GrimeCoat.FILTHY_FLAG))
end

function GrimeCoat.helperShare(progress: unknown): number
	local p = if type(progress) == "number" and progress == progress then progress else 0
	return 1
		- math.clamp(
			(p - DirtRules.HELPER_FROM) / (DirtRules.HELPER_TO - DirtRules.HELPER_FROM),
			0,
			1
		)
end

-- A stable 0 to 1 per part, so a cat's smudges sit in the same places each time it is drawn.
local function jitterOf(index: number): number
	return (index * 0.6180339887) % 1
end

local function skipped(part: BasePart, root: Instance): boolean
	if
		part.Transparency >= 0.5
		or SKIP_MATERIALS[part.Material]
		or string.sub(part.Name, 1, 3) == "PH_"
	then
		return true
	end
	if luminance(part.Color) < GrimeCoat.SKIP_DARK then
		return true
	end
	local node = part.Parent
	while node and node ~= root do
		for _, pattern in SKIP_PIECES do
			if string.find(node.Name, pattern) then
				return true
			end
		end
		node = node.Parent
	end
	return false
end

-- The colour that fills most of the coat of `model`, before any film: what the mud has to stand out from. `dry` has the
-- clean colour of the parts the film is already on.
local function mainFur(model: Model, dry: { [BasePart]: Color3 }?): Color3?
	local coat: { Fur } = {}
	for _, item in model:GetDescendants() do
		if not item:IsA("BasePart") then
			continue
		end
		local part = item :: BasePart
		local clean: Color3? = if dry then dry[part] else nil
		if clean or not skipped(part, model) then
			local size = part.Size
			table.insert(coat, { color = clean or part.Color, fill = size.X * size.Y * size.Z })
		end
	end
	return GrimeCoat.mainFur(coat)
end

-- (trueBrown) every mud piece of `model`, cakes and drips too, from its built shade to its true brown, or to its deep
-- brown on brown fur (deepBrown). Only a built shade changes, so a second pass does nothing. It runs before the film
-- goes on, so the fur still has its own colour, and the fur is looked at only when there is mud to paint. (dirtWhole)
-- `built` keeps each part's built shade and `dry` the clean fur, so a cat painted from its first few pieces is painted
-- right once the rest are here.
local function paintMud(model: Model, built: { [BasePart]: Color3 }?, dry: { [BasePart]: Color3 }?)
	local deep: boolean? = if LiveFlags.isOn(GrimeCoat.DEEP_FLAG) then nil else false
	for _, piece in model:GetDescendants() do
		if not piece:IsA("Model") or not string.find(piece.Name, "_Mud%d+$") then
			continue
		end
		for _, part in piece:GetDescendants() do
			if part:IsA("BasePart") then
				local block = part :: BasePart
				local shade: Color3 = (if built then built[block] else nil) or block.Color
				local to = GrimeCoat.pieceBrown(shade)
				if to and deep == nil then
					local fur = mainFur(model, dry)
					deep = fur ~= nil and GrimeCoat.brownFur(fur)
				end
				if to and deep then
					to = GrimeCoat.pieceBrown(shade, true)
				end
				if to then
					if built then
						built[block] = shade
					end
					block.Color = to
				end
			end
		end
	end
end

type Coat = {
	dry: { [BasePart]: Color3 },
	share: { [BasePart]: number }, -- each part's amount at the full film
	level: number,
	watch: { RBXScriptConnection },
}

local coats: { [Model]: Coat } = {}
local tubCleared: { [Model]: number } = {} -- the tub cat's patches scrubbed so far
-- (scrubSpot, issue 3347) the tub cat's mud for the film: each patch's middle in the cat's own frame (he turns in the
-- tub), the patches scrubbed, and for each part of the coat the patches near it
type Spots = { at: { Vector3 }, cleared: { [number]: boolean }, near: { [BasePart]: { number } } }
local tubSpots: { [Model]: Spots } = {}
-- cats washed clean in the tub: never grimed again, even when moved (to the window, the walk out)
local washed: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function mudLeft(model: Model): number
	local count = 0
	for _, item in model:GetDescendants() do
		if item:IsA("Model") and string.find(item.Name, "_Mud%d+$") then
			count += 1
		end
	end
	return count
end

local function levelOf(model: Model): number
	local mudAt: { number? } = {}
	local low = LiveFlags.isOn(DirtRules.LOW_FLAG) -- (lowDirt) levels 1 and 2 keep more pieces
	for level = 1, DirtRules.LEVELS do
		local at = model:GetAttribute(`MudAtLevel{level}`)
		mudAt[level] = if type(at) == "number"
			then at + (if low then DirtRules.LOW_EXTRA[level] else 0)
			else nil
	end
	return GrimeCoat.levelFrom(model:GetAttribute(DirtRules.ATTRIBUTE), mudLeft(model), mudAt)
end

-- The coat parts of `model` and each one's amount at `level`, from their height in the model's box.
local function measure(
	model: Model,
	level: number,
	dry: { [BasePart]: Color3 }?
): { [BasePart]: number }
	local box, size = model:GetBoundingBox()
	local tall = math.max(size.Y, 0.01)
	local out: { [BasePart]: number } = {}
	local index = 0
	local filthy = filthyAt(level)
	local low = LiveFlags.isOn(DirtRules.LOW_FLAG)
	for _, item in model:GetDescendants() do
		if not item:IsA("BasePart") then
			continue
		end
		local part = item :: BasePart
		index += 1
		if dry then
			local had: Color3? = dry[part]
			if had == nil then
				continue
			end
		end
		if dry == nil and skipped(part, model) then
			continue
		end
		local h = (box:PointToObjectSpace(part.Position).Y + tall / 2) / tall
		out[part] = GrimeCoat.amount(level, h, jitterOf(index), filthy, low)
	end
	return out
end

local function write(coat: Coat, share: number)
	local filthy = filthyAt(coat.level)
	local brown = brownOn()
	for part, dry in coat.dry do
		if not part.Parent then
			continue
		end
		local amount = coat.share[part] or 0
		if brown then
			part.Color = dry:Lerp(GrimeCoat.filmed(dry, amount, filthy, true), share)
		else
			part.Color = GrimeCoat.mix(dry, amount * share, filthy)
		end
	end
end

local function forget(model: Model)
	local coat = coats[model]
	coats[model] = nil
	tubCleared[model] = nil
	tubSpots[model] = nil
	if coat then
		for _, connection in coat.watch do
			connection:Disconnect()
		end
	end
end

-- (the tub) BrushShine owns this coat: hand it the film; the scrub's moments fade it.
local function giveTub(model: Model, coat: { [BasePart]: Color3 })
	local level = levelOf(model)
	local filthy = filthyAt(level)
	local amounts = measure(model, level, coat)
	local targets: { [BasePart]: Color3 } = {}
	local brown = brownOn()
	for part, amount in amounts do
		if brown then
			-- the film's own colour is the target, so it fades straight from there to the clean fur
			targets[part] = GrimeCoat.filmed(coat[part], amount, filthy, true)
			amounts[part] = 1
			continue
		end
		local mud, strength = GrimeCoat.target(coat[part], filthy)
		targets[part] = mud
		amounts[part] = amount * strength
	end
	tubCleared[model] = 0
	local Spot = require(Shared:WaitForChild("ScrubSpotRules"))
	if LiveFlags.isOn(Spot.FLAG) then
		local pivot = model:GetPivot()
		local world: { Vector3 } = {}
		local at: { Vector3 } = {}
		local spots: Spots = { at = at, cleared = {}, near = {} }
		for _, item in model:GetDescendants() do
			if item:IsA("Model") and string.find(item.Name, "_Mud%d+$") then
				local box: CFrame = (item :: Model):GetBoundingBox()
				local middle: Vector3 = box.Position
				table.insert(world, middle)
				local own: Vector3 = pivot:PointToObjectSpace(middle)
				table.insert(at, own)
			end
		end
		for part in amounts do
			local distances: { number } = {}
			for index, middle in world do
				distances[index] = Spot.gap(part.CFrame:PointToObjectSpace(middle), part.Size)
			end
			spots.near[part] = Spot.near(distances)
		end
		tubSpots[model] = spots
	end
	local gone: RBXScriptConnection? = nil
	gone = model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(game) then
			tubCleared[model] = nil
			tubSpots[model] = nil
			if gone then
				gone:Disconnect()
			end
		end
	end)
	BrushShine.setGrime(model, amounts, targets)
end

local function helperShareOf(model: Model): number
	local progress = model:GetAttribute(GrimeCoat.PROGRESS_ATTRIBUTE)
	return if progress == nil then 1 else GrimeCoat.helperShare(progress)
end

local function redraw(model: Model)
	local coat = coats[model]
	if coat == nil then
		return
	end
	if model:GetAttribute(GrimeCoat.PROGRESS_ATTRIBUTE) ~= nil then
		write(coat, helperShareOf(model))
		return
	end
	local level = levelOf(model)
	if level ~= coat.level then
		coat.level = level
		coat.share = measure(model, level, coat.dry)
	end
	write(coat, 1)
end

local function track(model: Model)
	if
		coats[model]
		or tubCleared[model]
		or washed[model]
		or not model:IsDescendantOf(Workspace)
	then
		return
	end
	local tubCoat = BrushShine.coatOf(model)
	if tubCoat then
		giveTub(model, tubCoat)
		return
	end
	local level = levelOf(model)
	local amounts = measure(model, level, nil)
	local dry: { [BasePart]: Color3 } = {}
	for part in amounts do
		dry[part] = part.Color
	end
	local coat: Coat = { dry = dry, share = amounts, level = level, watch = {} }
	coats[model] = coat
	local pending = false
	local function later()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if coats[model] == coat then
				redraw(model)
			end
		end)
	end
	table.insert(coat.watch, model.DescendantRemoving:Connect(later))
	table.insert(coat.watch, model:GetAttributeChangedSignal(DirtRules.ATTRIBUTE):Connect(later))
	table.insert(
		coat.watch,
		model:GetAttributeChangedSignal(GrimeCoat.PROGRESS_ATTRIBUTE):Connect(later)
	)
	table.insert(
		coat.watch,
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(game) then
				forget(model)
			end
		end)
	)
	table.insert(
		coat.watch,
		model.Destroying:Connect(function()
			forget(model)
		end)
	)
	redraw(model)
end

-- (dirtWhole) The dirty cats whose later pieces are watched for, each with its mud's built shades.
type Arriving = { built: { [BasePart]: Color3 }, watch: { RBXScriptConnection } }
local arriving: { [Model]: Arriving } = {}

-- More of `model` is here: the new mud gets its brown and the new fur its film. The tub's cat is a copy made whole on
-- this device and BrushShine owns its coat, so it is left alone.
local function catchUp(model: Model, whole: Arriving)
	if tubCleared[model] or washed[model] or BrushShine.coatOf(model) then
		return
	end
	local coat = coats[model]
	if brownOn() then
		paintMud(model, whole.built, if coat then coat.dry else nil)
	end
	if coat == nil then
		return
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			local had: Color3? = coat.dry[part]
			if had == nil and not skipped(part, model) then
				coat.dry[part] = part.Color
			end
		end
	end
	coat.level = levelOf(model)
	coat.share = measure(model, coat.level, coat.dry)
	redraw(model)
end

local function watchArrivals(model: Model): Arriving
	local had: Arriving? = arriving[model]
	if had then
		return had
	end
	local whole: Arriving = { built = {}, watch = {} }
	arriving[model] = whole
	local pending = false
	table.insert(
		whole.watch,
		model.DescendantAdded:Connect(function(item: Instance)
			if pending or not item:IsA("BasePart") then
				return
			end
			pending = true
			-- once for all the pieces that came together
			task.defer(function()
				pending = false
				if arriving[model] == whole and model.Parent then
					catchUp(model, whole)
				end
			end)
		end)
	)
	table.insert(
		whole.watch,
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(game) then
				arriving[model] = nil
				for _, connection in whole.watch do
					connection:Disconnect()
				end
			end
		end)
	)
	return whole
end

local function consider(item: Instance)
	if not item:IsA("Model") or item:GetAttribute(GrimeCoat.DIRTY_ATTRIBUTE) ~= true then
		return
	end
	local model = item :: Model
	-- listening before the first look below, so no piece falls between the two
	-- (a model that is gone again by now would never be let go)
	local whole = if LiveFlags.isOn(GrimeCoat.WHOLE_FLAG) and model:IsDescendantOf(Workspace)
		then watchArrivals(model)
		else nil
	-- deferred: a copy is trimmed and handed to BrushShine in the same frame it is parented
	task.defer(function()
		if model.Parent == nil then
			return
		end
		if brownOn() then
			local coat = coats[model]
			paintMud(
				model,
				if whole then whole.built else nil,
				if whole and coat then coat.dry else nil
			)
		end
		if LiveFlags.isOn(GrimeCoat.FLAG) then
			track(model)
		end
	end)
end

-- A mud patch at `at` is off the cat in the tub, with `left` still on: his film thins there. True once it has; false
-- for a cat with no film of the tub's, or none yet (it is laid a moment after he comes).
function GrimeCoat.cleared(cat: Model, at: Vector3, left: number): boolean
	local cleared = tubCleared[cat]
	if cleared == nil then
		return false
	end
	cleared += 1
	tubCleared[cat] = cleared
	local overall = math.clamp(left / math.max(left + cleared, 1), 0, 1)
	local spots = tubSpots[cat]
	if spots == nil then
		BrushShine.setGrimeShare(cat, overall)
		return true
	end
	-- (scrubSpot, issue 3347) the film goes where the mud went: the patch scrubbed is the one nearest `at`
	local Spot = require(Shared:WaitForChild("ScrubSpotRules"))
	local here = cat:GetPivot():PointToObjectSpace(at)
	local nearest: number? = nil
	local best = math.huge
	for index, middle in spots.at do
		local d = (middle - here).Magnitude
		if spots.cleared[index] ~= true and d < best then
			nearest, best = index, d
		end
	end
	if nearest then
		spots.cleared[nearest] = true
	end
	local shares: { [BasePart]: number } = {}
	for part, near in spots.near do
		shares[part] = Spot.filmShare(near, spots.cleared, overall)
	end
	BrushShine.setGrimeParts(cat, shares)
	return true
end

-- The cat in the tub is clean: the rest of his film goes, and he never gets one again.
function GrimeCoat.clean(cat: Model)
	washed[cat] = true
	if tubCleared[cat] ~= nil then
		BrushShine.setGrimeShare(cat, 0)
		tubCleared[cat] = nil
		tubSpots[cat] = nil
	end
end

local started = false

function GrimeCoat.start()
	if started then
		return
	end
	started = true
	Workspace.DescendantAdded:Connect(consider)
	for _, item in Workspace:GetDescendants() do
		consider(item)
	end
	Moments.MudPatchCleared:Connect(function(cat: Model, at: Vector3, left: number)
		GrimeCoat.cleared(cat, at, left)
	end)
	Moments.CatClean:Connect(GrimeCoat.clean)
end

return GrimeCoat
