--!strict
-- BrushShine: how the coat looks while it is brushed (Derek's dev test 2026-11-24: "no need for that [the fur puffs]
-- just have it shine top to bottom then sparkle when done and show a gradual color change when brushing").
--
-- The coat goes from the wet look (darkened by the cat's WetDarken) back to its dry colour a share at a time, one
-- share each brush stroke. Each stroke also sends a soft shine down the coat from the top of the cat to the bottom,
-- and the last stroke ends in a sparkle. This module is the only writer of the coat's colours once a cat is tracked,
-- so the wet look and the shine never fight over a part's Color.
--
-- Client only, like every Effect. The shine and the sparkle sit behind the `fluffEffects` switch (the caller checks);
-- the wet look itself is part of the wash and always runs.
--
-- API
--   BrushShine.track(cat, coat, wetDarken, byShade?)  takes over the coat: `coat` maps each coat part to its dry
--                                           colour; with `byShade` (switch wetShade) a light part darkens less
--   BrushShine.setWet(cat, amount)          0 dry to 1 fully wet (the scrub sets 1, each stroke lowers it)
--   BrushShine.sweep(cat)                   one shine from the top of the coat to the bottom
--   BrushShine.done(cat)                    the last sweep and a sparkle over the coat
--   BrushShine.untrack(cat)                 puts the dry colours back and lets go
--   BrushShine.band(height, along)          the shine's strength on a part `height` (0 bottom, 1 top) of the way up
--                                           the coat, `along` (0 to 1) the sweep; pure, for the specs
--   BrushShine.tint(dry, keep, shine)       a part's colour: its dry colour darkened to `keep`, lifted by `shine`
--   BrushShine.wetDarken(dry, darken, byShade)  pure: how much a part darkens when fully wet
--
-- (issue 2489, switch wetShade) The wet look multiplied every part by 1 - WetDarken (0.3), so Marshmallow's cream
-- coat went tan after "Squeaky clean!", darker than her muddy self (the mud is spots on a bright coat). With the
-- switch on a part darkens by WetDarken times how dark it already is (1 - its brightness): a white or cream coat
-- stays near its card colour, a black coat keeps almost the whole wet look.
--
-- (switch grimeCoat, issue 2600) Effects/GrimeCoat lays a grimy film under the wet look, as the scrub takes it off:
--   BrushShine.coatOf(cat)                  the coat map handed to track (dry colours), or nil when not tracked
--   BrushShine.setGrime(cat, amounts, mud)  each part `amounts[part]` (0 to 1) of the way to `mud[part]` at full film
--   BrushShine.setGrimeShare(cat, share)    how much of the film is left (1 to 0); eases there over GRIME_SECONDS
--   BrushShine.setGrimeParts(cat, shares)   (scrubSpot, issue 3347) how much of its film each part keeps (1 to 0),
--                                           on top of the share; eases there over GRIME_SECONDS
--   BrushShine.grimeAt(from, to, since) -> number   pure: the share `since` seconds into an ease from `from` to `to`
--
-- (issue 1731, the Effects half; Derek 2026-12-04: "make it so the certain parts they brush do that shine and are done
-- until they do enough of them") Gameplay's brush rules pick the parts of the coat to brush and call these, behind
-- their own switch; nothing here runs until they do:
--   BrushShine.cue(cat, parts)              `parts` still to brush glimmer softly (a slow breathing lift toward the
--                                           shine colour), so a little kid sees where to go without reading
--   BrushShine.partDone(cat, parts)         those parts flash bright, keep a light gleam and stop glimmering, with a
--                                           sparkle at their middle
--   BrushShine.clearCue(cat)                no part glimmers (the step ended or moved on)
--   BrushShine.pulse(t, still) -> number    pure: the glimmer's lift t seconds in; Reduced Motion holds it steady
--   BrushShine.flash(since) -> number       pure: a done part's lift `since` seconds after it was brushed
--
-- (switch furRipple, issue 4176) Effects/FurRipple has the rules of the blow dry's gentle fur ripple and follows the
-- dryer; the ripple is drawn here, on top of everything else, because this module alone writes the coat's colours:
--   BrushShine.ripple(cat, origin, along, half)  the air stream now (the nozzle's mouth and the air's way); the
--                                           ripple fades in and runs until rippleStop
--   BrushShine.rippleStop(cat)              the ripple fades out, and the coat is as it was
--
-- (switch ownerSpectateDirt, issue 4755) the washer's device reads the coat for the owner who watches:
--   BrushShine.state(cat) -> State?         how wet it is, the parts to brush and done, and the shines and sparkles
--                                           so far; the tables are this module's own, only to be read
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent)
local FurRipple = require(script.Parent:WaitForChild("FurRipple"))

local BrushShine = {}

BrushShine.SWEEP = table.freeze({
	seconds = 0.55, -- top to bottom
	band = 0.35, -- the shine's width, as a share of the coat's height
	lift = 0.45, -- how far toward the shine colour a part goes at the band's middle
	color = Color3.fromRGB(255, 252, 240), -- a warm white
})
BrushShine.SPARKLE = "revealSparkle"
-- (issue 1731) the parts to brush and the parts brushed
BrushShine.CUE = table.freeze({
	low = 0.12, -- the glimmer's lift at its dimmest
	high = 0.5, -- and at its brightest
	still = 0.3, -- held steady with Reduced Motion
	seconds = 1.4, -- one breath
})
BrushShine.DONE = table.freeze({
	flash = 1.6, -- the lift at the moment a part is brushed (past 1 so it reaches the full shine colour)
	gleam = 0.25, -- the light gleam a brushed part keeps
	seconds = 0.45, -- the flash fades to the gleam over this
})

export type State = {
	wet: number,
	cue: { [BasePart]: boolean },
	doneAt: { [BasePart]: number },
	swept: number,
	sparkled: number,
}

type Entry = {
	coat: { [BasePart]: Color3 },
	darken: { [BasePart]: number }, -- how much each part darkens when fully wet
	wet: number,
	sweeps: { number }, -- start times of the sweeps still running
	dirty: boolean, -- colours to write this frame
	cue: { [BasePart]: boolean }, -- (issue 1731) parts still to brush, glimmering
	doneAt: { [BasePart]: number }, -- (issue 1731) parts brushed, and when
	grime: { [BasePart]: number }?, -- (grimeCoat) each part's share of the way to its mud colour at the full film
	grimeTo: { [BasePart]: Color3 }?,
	grimeFrom: number, -- the film's share easing from this
	grimeTarget: number, -- to this
	grimeSince: number, -- since this os.clock()
	-- (scrubSpot, issue 3347) the film each part keeps, by the mud near it: easing from, to, since
	grimePartFrom: { [BasePart]: number }?,
	grimePart: { [BasePart]: number }?,
	grimePartSince: number,
	-- (furRipple, issue 4176) the blow dry's ripple: the air stream, the cat's half size, its strength now (0 to 1)
	-- and where that is heading (1 while the dryer blows, 0 after)
	ripple: { origin: Vector3, along: Vector3, half: number, level: number, target: number }?,
	wrote: number, -- os.clock() of the last write
	swept: number, -- (ownerSpectateDirt) the shines and the sparkles over the whole coat so far
	sparkled: number,
	slow: boolean, -- only the ripple keeps the colours changing, on the low tier: written FurRipple.LOW_RATE a second
}

BrushShine.GRIME_SECONDS = 0.35

local entries: { [Model]: Entry } = {}
local connection: RBXScriptConnection? = nil

function BrushShine.band(height: number, along: number): number
	local band = BrushShine.SWEEP.band
	-- the band's middle starts just over the top and ends just under the bottom, so the whole coat is crossed
	local middle = 1 + band / 2 - math.clamp(along, 0, 1) * (1 + band)
	local k = 1 - math.abs(height - middle) / (band / 2)
	if k <= 0 then
		return 0
	end
	return k * k * (3 - 2 * k) -- soft edges
end

function BrushShine.pulse(t: number, still: boolean): number
	if still then
		return BrushShine.CUE.still
	end
	local breath = 0.5 - 0.5 * math.cos(2 * math.pi * t / BrushShine.CUE.seconds)
	return BrushShine.CUE.low + (BrushShine.CUE.high - BrushShine.CUE.low) * breath
end

function BrushShine.flash(since: number): number
	if since < 0 then
		return 0
	end
	if since >= BrushShine.DONE.seconds then
		return BrushShine.DONE.gleam
	end
	local u = since / BrushShine.DONE.seconds
	return BrushShine.DONE.gleam
		+ (BrushShine.DONE.flash - BrushShine.DONE.gleam) * (1 - u) * (1 - u)
end

function BrushShine.grimeAt(from: number, to: number, since: number): number
	if since >= BrushShine.GRIME_SECONDS or since < 0 then
		return to
	end
	local u = since / BrushShine.GRIME_SECONDS
	return from + (to - from) * (1 - (1 - u) * (1 - u))
end

function BrushShine.tint(dry: Color3, keep: number, shine: number): Color3
	local base = Color3.new(dry.R * keep, dry.G * keep, dry.B * keep)
	if shine <= 0 then
		return base
	end
	return base:Lerp(BrushShine.SWEEP.color, math.clamp(shine, 0, 1) * BrushShine.SWEEP.lift)
end

function BrushShine.wetDarken(dry: Color3, darken: number, byShade: boolean): number
	local d = math.clamp(darken, 0, 1)
	if not byShade then
		return d
	end
	local brightness = 0.299 * dry.R + 0.587 * dry.G + 0.114 * dry.B
	return d * math.clamp(1 - brightness, 0, 1)
end

local function write(cat: Model, entry: Entry, now: number)
	local running: { number } = {}
	for _, started in entry.sweeps do
		if now - started < BrushShine.SWEEP.seconds then
			table.insert(running, started)
		end
	end
	entry.sweeps = running
	local bottom, height = 0, 1
	if #running > 0 then
		local box, size = cat:GetBoundingBox()
		bottom, height = box.Position.Y - size.Y / 2, math.max(size.Y, 0.01)
	end
	local still = Effects.reducedMotion()
	local glimmer = if next(entry.cue) then BrushShine.pulse(now, still) else 0
	local flashing = false
	local grime, grimeTo = entry.grime, entry.grimeTo
	local film = 0
	if grime and grimeTo then
		local since = now - entry.grimeSince
		film = BrushShine.grimeAt(entry.grimeFrom, entry.grimeTarget, since)
		flashing = flashing or since < BrushShine.GRIME_SECONDS
	end
	local ripple = entry.ripple
	if ripple then
		ripple.level = FurRipple.ease(ripple.level, ripple.target, now - entry.wrote)
		if ripple.level <= 0 and ripple.target <= 0 then
			ripple = nil -- faded out: this write puts the coat back as it was
			entry.ripple = nil
		end
	end
	entry.wrote = now
	local partFrom, partTo = entry.grimePartFrom, entry.grimePart
	local partSince = now - entry.grimePartSince
	if partTo and film > 0 then
		flashing = flashing or partSince < BrushShine.GRIME_SECONDS
	end
	for part, coatColour in entry.coat do
		local dry = coatColour
		if film > 0 and grime and grimeTo then
			local amount = grime[part]
			local mud = grimeTo[part]
			if amount and mud then
				local keeps = 1
				if partTo then
					local to: number? = partTo[part]
					local from: number? = if partFrom then partFrom[part] else nil
					keeps = BrushShine.grimeAt(from or 1, to or 1, partSince)
				end
				dry = coatColour:Lerp(mud, math.clamp(amount * film * keeps, 0, 1))
			end
		end
		local shine = 0
		if #running > 0 then
			local h = (part.Position.Y - bottom) / height
			for _, started in running do
				shine =
					math.max(shine, BrushShine.band(h, (now - started) / BrushShine.SWEEP.seconds))
			end
		end
		if entry.cue[part] then
			shine = math.max(shine, glimmer)
		end
		local doneAt = entry.doneAt[part]
		if doneAt then
			local since = now - doneAt
			flashing = flashing or since < BrushShine.DONE.seconds
			shine = math.max(shine, BrushShine.flash(since))
		end
		local colour = BrushShine.tint(dry, 1 - (entry.darken[part] or 0) * entry.wet, shine)
		if ripple then
			local distance = FurRipple.away(part.Position, ripple.origin, ripple.along)
			colour =
				FurRipple.shade(colour, FurRipple.wave(distance, ripple.half, now) * ripple.level)
		end
		part.Color = colour
	end
	-- keep writing while a sweep runs, a part glimmers (unless it holds still) or a flash fades, and once more after
	local other = #running > 0 or flashing or (next(entry.cue) ~= nil and not still)
	entry.dirty = other or ripple ~= nil
	entry.slow = ripple ~= nil and not other and Effects.tier() == "low"
end

local function step()
	local now = os.clock()
	for cat, entry in entries do
		if not cat.Parent then
			entries[cat] = nil
		elseif entry.dirty and not (entry.slow and now - entry.wrote < 1 / FurRipple.LOW_RATE) then
			write(cat, entry, now)
		end
	end
	if next(entries) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function wake()
	if connection == nil then
		connection = RunService.RenderStepped:Connect(step)
	end
end

function BrushShine.track(
	cat: Model,
	coat: { [BasePart]: Color3 },
	wetDarken: number,
	byShade: boolean?
)
	local darken: { [BasePart]: number } = {}
	for part, dry in coat do
		darken[part] = BrushShine.wetDarken(dry, wetDarken, byShade == true)
	end
	entries[cat] = {
		coat = coat,
		darken = darken,
		wet = 0,
		sweeps = {},
		dirty = false,
		cue = {},
		doneAt = {},
		grime = nil,
		grimeTo = nil,
		grimeFrom = 0,
		grimeTarget = 0,
		grimeSince = 0,
		grimePartFrom = nil,
		grimePart = nil,
		grimePartSince = 0,
		ripple = nil,
		wrote = os.clock(),
		swept = 0,
		sparkled = 0,
		slow = false,
	}
end

function BrushShine.coatOf(cat: Model): { [BasePart]: Color3 }?
	local entry = entries[cat]
	return if entry then entry.coat else nil
end

function BrushShine.state(cat: Model): State?
	return entries[cat] :: any
end

function BrushShine.setGrime(
	cat: Model,
	amounts: { [BasePart]: number },
	mud: { [BasePart]: Color3 }
)
	local entry = entries[cat]
	if entry == nil then
		return
	end
	entry.grime, entry.grimeTo = amounts, mud
	-- the full film at once: the cat sits down already dirty
	entry.grimeFrom, entry.grimeTarget, entry.grimeSince = 1, 1, -math.huge
	entry.grimePartFrom, entry.grimePart, entry.grimePartSince = nil, nil, 0
	write(cat, entry, os.clock())
	if entry.dirty then
		wake()
	end
end

function BrushShine.setGrimeShare(cat: Model, share: number)
	local entry = entries[cat]
	if entry == nil or entry.grime == nil then
		return
	end
	local now = os.clock()
	local target = math.clamp(share, 0, 1)
	entry.grimeFrom = BrushShine.grimeAt(entry.grimeFrom, entry.grimeTarget, now - entry.grimeSince)
	entry.grimeTarget = target
	entry.grimeSince = if Effects.reducedMotion() then -math.huge else now
	entry.dirty = true
	wake()
end

-- (scrubSpot, issue 3347) Each part of the coat keeps `shares[part]` (1 to 0) of its film: the mud near it that is
-- still on. A part not named keeps all of it.
function BrushShine.setGrimeParts(cat: Model, shares: { [BasePart]: number })
	local entry = entries[cat]
	if entry == nil or entry.grime == nil then
		return
	end
	local now = os.clock()
	local wasFrom, wasTo = entry.grimePartFrom, entry.grimePart
	local since = now - entry.grimePartSince
	local from: { [BasePart]: number } = {}
	local to: { [BasePart]: number } = {}
	for part, share in shares do
		local a: number? = if wasFrom then wasFrom[part] else nil
		local b: number? = if wasTo then wasTo[part] else nil
		from[part] = BrushShine.grimeAt(a or 1, b or 1, since)
		to[part] = if share == share then math.clamp(share, 0, 1) else 1
	end
	entry.grimePartFrom, entry.grimePart = from, to
	entry.grimePartSince = if Effects.reducedMotion() then -math.huge else now
	entry.dirty = true
	wake()
end

function BrushShine.setWet(cat: Model, amount: number)
	local entry = entries[cat]
	if entry == nil then
		return
	end
	entry.wet = math.clamp(amount, 0, 1)
	-- written now (not next frame), so a caller that reads a colour straight after sees the new look
	write(cat, entry, os.clock())
	if entry.dirty then
		wake()
	end
end

-- (furRipple, issue 4176) The blow dry's ripple over the coat near the air stream: `origin` the nozzle's mouth,
-- `along` the air's way (unit), `half` half the cat's longest side. Called each frame the dryer blows.
function BrushShine.ripple(cat: Model, origin: Vector3, along: Vector3, half: number)
	local entry = entries[cat]
	if entry == nil or not cat:IsDescendantOf(Workspace) then
		return
	end
	local ripple = entry.ripple
	if ripple then
		ripple.origin, ripple.along, ripple.half, ripple.target = origin, along, half, 1
	else
		entry.ripple = { origin = origin, along = along, half = half, level = 0, target = 1 }
		entry.wrote = os.clock() -- the fade in starts now, not at the coat's last write
	end
	entry.dirty = true
	wake()
end

function BrushShine.rippleStop(cat: Model)
	local entry = entries[cat]
	local ripple = if entry then entry.ripple else nil
	if entry == nil or ripple == nil then
		return
	end
	ripple.target = 0
	entry.dirty = true
	wake()
end

function BrushShine.sweep(cat: Model)
	local entry = entries[cat]
	if entry == nil or not cat:IsDescendantOf(Workspace) then
		return
	end
	table.insert(entry.sweeps, os.clock())
	entry.swept += 1
	entry.dirty = true
	wake()
end

function BrushShine.done(cat: Model)
	BrushShine.sweep(cat)
	local entry = entries[cat]
	if entry then
		entry.sparkled += 1
	end
	if cat:IsDescendantOf(Workspace) then
		Effects.burst(BrushShine.SPARKLE, (cat:GetBoundingBox()).Position)
	end
end

function BrushShine.cue(cat: Model, parts: { BasePart })
	local entry = entries[cat]
	if entry == nil then
		return
	end
	for _, part in parts do
		if entry.coat[part] and entry.doneAt[part] == nil then
			entry.cue[part] = true
		end
	end
	write(cat, entry, os.clock())
	entry.dirty = true
	wake()
end

function BrushShine.partDone(cat: Model, parts: { BasePart })
	local entry = entries[cat]
	if entry == nil then
		return
	end
	local now = os.clock()
	local sum, count = Vector3.zero, 0
	for _, part in parts do
		if entry.coat[part] and entry.doneAt[part] == nil then
			entry.cue[part] = nil
			entry.doneAt[part] = now
			sum += part.Position
			count += 1
		end
	end
	if count == 0 then
		return
	end
	entry.dirty = true
	wake()
	if cat:IsDescendantOf(Workspace) then
		Effects.burst(BrushShine.SPARKLE, sum / count)
	end
end

function BrushShine.clearCue(cat: Model)
	local entry = entries[cat]
	if entry == nil or next(entry.cue) == nil then
		return
	end
	table.clear(entry.cue)
	entry.dirty = true
	wake()
end

function BrushShine.untrack(cat: Model)
	local entry = entries[cat]
	if entry == nil then
		return
	end
	entries[cat] = nil
	for part, dry in entry.coat do
		part.Color = dry
	end
end

return BrushShine
