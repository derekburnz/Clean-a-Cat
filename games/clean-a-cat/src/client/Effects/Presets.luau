--!strict
-- Presets: every effect as data, per device tier. Tune in Studio in the dev place, then copy the numbers here.
-- Every field must exist in both tiers (the spec checks), or the missing tier errors only on that device.
-- Rows mirror docs/vfx/clean-a-cat/effects-list.md. Colours are placeholders until the style guide's palette lands.

export type Tier = "low" | "high"

export type Emitter = {
	texture: string, -- "" uses Roblox's default particle (a soft dot)
	color: { Color3 }, -- 1 or 2 stops, start to end
	size: { number }, -- { start, end } in studs, or more stops, evenly spaced
	transparency: { number }, -- the same
	lifetime: { number }, -- { min, max } seconds
	speed: { number }, -- { min, max } studs per second
	spread: number, -- degrees
	acceleration: Vector3,
	drag: number,
	lightEmission: number,
	maxRate: number, -- steady stream at full speed (0 for burst-only presets)
	burst: number, -- particles per Emit (0 for stream-only presets)
	zOffset: number?, -- studs nearer the camera it is drawn, so what it lands on does not hide it
	brightness: number?,
}

local FOAM_WHITE = Color3.fromRGB(255, 255, 255)
local FOAM_BLUE = Color3.fromRGB(214, 236, 255)
local GOLD = Color3.fromRGB(255, 214, 120)
local GOLD_LIGHT = Color3.fromRGB(255, 240, 196)
local MUD = Color3.fromRGB(122, 88, 58)
local MUD_DARK = Color3.fromRGB(92, 64, 42)

local function foam(
	colorA: Color3,
	colorB: Color3,
	size: number,
	spread: number,
	rate: number
): Emitter
	return {
		texture = "",
		color = { colorA, colorB },
		size = { size, size * 1.3 },
		transparency = { 0.15, 1 },
		lifetime = { 0.5, 0.8 },
		speed = { 0.6, 1.4 },
		spread = spread,
		acceleration = Vector3.new(0, 1.5, 0),
		drag = 2,
		lightEmission = 0.1,
		maxRate = rate,
		burst = 0,
	}
end

local SPARKLE_A = Color3.fromRGB(255, 250, 220)
local SPARKLE_B = Color3.fromRGB(255, 214, 236)
local WATER = Color3.fromRGB(190, 225, 255)

local function sparkle(count: number): Emitter
	return {
		texture = "",
		color = { SPARKLE_A, SPARKLE_B },
		size = { 0.3, 0 },
		transparency = { 0, 1 },
		lifetime = { 0.5, 0.8 },
		speed = { 1.5, 3 },
		spread = 180,
		acceleration = Vector3.new(0, 1, 0),
		drag = 3,
		lightEmission = 0.6,
		maxRate = 0,
		burst = count,
	}
end

-- (firstEpic, issue 4834) The sparkle over a new player's Epic cat, seen from the tub some 20 studs away: `sparkle` is
-- too small there, and its glow washes a colour out to white against the white wall.
local function farSparkle(count: number): Emitter
	local out = sparkle(count)
	out.size = { 1.1, 0 }
	out.lifetime = { 0.9, 1.3 }
	out.lightEmission = 0
	return out
end

-- (cleanSparkle, issue 5054) The sparkles as a cat comes clean, from just in front of it (Effects/CleanSparkle): gold,
-- so they show on a pale coat and on the wall, and thrown wide enough to pass the cat's sides. They shrink away more
-- than they fade. `spread` stays under 90, so none flies back into the cat.
local function cleanSparkle(count: number, size: number): Emitter
	local out = sparkle(count)
	out.color = { GOLD_LIGHT, GOLD }
	out.size = { size, 0 }
	out.transparency = { 0, 0.3 }
	out.lifetime = { 0.7, 1 }
	out.speed = { 4, 7 }
	out.spread = 65
	out.lightEmission = 0
	return out
end

local function droplets(count: number): Emitter
	return {
		texture = "",
		color = { WATER, WATER },
		size = { 0.12, 0.06 },
		transparency = { 0.2, 1 },
		lifetime = { 0.35, 0.6 },
		speed = { 4, 7 },
		spread = 80,
		acceleration = Vector3.new(0, -25, 0),
		drag = 0.5,
		lightEmission = 0.1,
		maxRate = 0,
		burst = count,
	}
end

local FUR_DEFAULT = Color3.fromRGB(235, 230, 225)
local HEART = Color3.fromRGB(255, 140, 180)
local HEART_LIGHT = Color3.fromRGB(255, 200, 220)

-- Fur puffs take the coat colour at play time; FUR_DEFAULT is used when the cat has no Body part.
local function fur(count: number): Emitter
	return {
		texture = "",
		color = { FUR_DEFAULT },
		size = { 0.25, 0.4 },
		transparency = { 0.2, 1 },
		lifetime = { 0.4, 0.7 },
		speed = { 0.8, 1.8 },
		spread = 70,
		acceleration = Vector3.new(0, 0.5, 0),
		drag = 4,
		lightEmission = 0,
		maxRate = 0,
		burst = count,
	}
end

local function hearts(count: number): Emitter
	return {
		texture = "",
		color = { HEART, HEART_LIGHT },
		size = { 0.28, 0.1 },
		transparency = { 0, 1 },
		lifetime = { 0.6, 0.9 },
		speed = { 1, 1.8 },
		spread = 30,
		acceleration = Vector3.new(0, 1.2, 0),
		drag = 2,
		lightEmission = 0.3,
		maxRate = 0,
		burst = count,
	}
end

local function mud(count: number): Emitter
	return {
		texture = "",
		color = { MUD, MUD_DARK },
		size = { 0.18, 0.08 },
		transparency = { 0, 1 },
		lifetime = { 0.4, 0.7 },
		speed = { 2, 4 },
		spread = 60,
		acceleration = Vector3.new(0, -18, 0),
		drag = 0.5,
		lightEmission = 0,
		maxRate = 0,
		burst = count,
	}
end

-- The wet-dog shake when a wash bar fills (ShakeOff, switch washMeter): flecks fly out sideways all round the coat
-- and fall. Mud for the scrub, water for the rinse, tinted at play time.
local function flecks(count: number): Emitter
	return {
		texture = "",
		color = { MUD, MUD_DARK },
		size = { 0.16, 0.06 },
		transparency = { 0, 1 },
		lifetime = { 0.35, 0.6 },
		speed = { 5, 8 },
		spread = 180,
		acceleration = Vector3.new(0, -22, 0),
		drag = 1,
		lightEmission = 0,
		maxRate = 0,
		burst = count,
	}
end

-- The Shower tool's spray where it meets the fur (RinseSpray, switch washMeter): a short fan of water drops that
-- bounce off along the fur's normal and fall. Rate from how fast the finger moves, like the foam.
local function spray(rate: number): Emitter
	return {
		texture = "",
		color = { WATER, FOAM_WHITE },
		size = { 0.14, 0.05 },
		transparency = { 0.15, 1 },
		lifetime = { 0.3, 0.5 },
		speed = { 3, 5 },
		spread = 40,
		acceleration = Vector3.new(0, -20, 0),
		drag = 1,
		lightEmission = 0.1,
		maxRate = rate,
		burst = 0,
	}
end

-- (switch showerAim, issue 899) The shower's own stream from its nozzle into the fur: fast, tight and short lived, so
-- the drops end about where the fur is (the nozzle is held about 1.2 studs out). Effects/ShowerStream draws the line.
local function stream(rate: number): Emitter
	return {
		texture = "",
		color = { WATER, FOAM_WHITE },
		size = { 0.1, 0.07 },
		transparency = { 0.1, 0.5 },
		lifetime = { 0.1, 0.13 },
		speed = { 11, 13 },
		spread = 5,
		acceleration = Vector3.zero,
		drag = 0,
		lightEmission = 0.2,
		maxRate = rate,
		burst = 0,
	}
end

local DUST = Color3.fromRGB(214, 200, 178)
local DUST_PALE = Color3.fromRGB(236, 230, 220)

-- A small puff of road dust where the truck's wheels hit the bump in the opening scene (#281), and under the box
-- when it lands. Soft, slow and short.
local function dust(count: number): Emitter
	return {
		texture = "",
		color = { DUST, DUST_PALE },
		size = { 0.35, 0.9 },
		transparency = { 0.35, 1 },
		lifetime = { 0.45, 0.7 },
		speed = { 2, 4 },
		spread = 70,
		acceleration = Vector3.new(0, 1, 0),
		drag = 4,
		lightEmission = 0,
		maxRate = 0,
		burst = count,
	}
end

local AIR = Color3.fromRGB(240, 248, 255)

-- Warm air from the dryer nozzle: faint wisps that blow down onto the cat and spread out. Fast and short, so
-- they reach the ears (about 0.4 studs under the nozzle at CatScale 1.5) and fade there.
local function air(rate: number): Emitter
	return {
		texture = "",
		color = { AIR },
		size = { 0.12, 0.35 },
		transparency = { 0.55, 1 },
		lifetime = { 0.25, 0.4 },
		speed = { 2.5, 4 },
		spread = 30,
		acceleration = Vector3.zero,
		drag = 3,
		lightEmission = 0.05,
		maxRate = rate,
		burst = 0,
	}
end

local MIST = Color3.fromRGB(255, 196, 226)
local MIST_PALE = Color3.fromRGB(255, 236, 246)
local JET = Color3.fromRGB(255, 110, 180)
local JET_PALE = Color3.fromRGB(255, 165, 212)

-- (switch stepCues, issue 1721's perfume) a puff of pink perfume mist where the finger holds on the cat: soft round
-- puffs that swell a little, drift up and fade. One burst each PerfumeSpritz (about every 0.4 s).
local function mist(count: number): Emitter
	return {
		texture = "",
		color = { MIST, MIST_PALE },
		size = { 0.25, 0.7 },
		transparency = { 0.35, 1 },
		lifetime = { 0.5, 0.8 },
		speed = { 0.8, 1.8 },
		spread = 60,
		acceleration = Vector3.new(0, 0.8, 0),
		drag = 3,
		lightEmission = 0.1,
		maxRate = 0,
		burst = count,
	}
end

-- (switch perfumeJet, issue 5213) the jet from the perfume bottle's nozzle to the tapped circle: tight at the nozzle,
-- wider where it lands. PerfumeJet sets its speed by the distance; the drag (PerfumeJetRules.DRAG) stops it there.
-- Seen on a phone (issue 5355, tuned in Studio): soft smoke puffs, not the default thin sparkle; a pink deeper than
-- `mist`, so it shows on the pale wall; drawn in front of the cat, who hid it; there a moment longer than the circle.
-- `clear`: how see-through, thinner where more puffs lie over his eyes.
local function jet(count: number, clear: { number }): Emitter
	return {
		texture = "rbxasset://textures/particles/smoke_main.dds",
		color = { JET, JET_PALE },
		size = { 0.25, 0.7, 0.9 },
		transparency = clear,
		lifetime = { 0.35, 0.45 },
		speed = { 8, 24 },
		spread = 12,
		acceleration = Vector3.zero,
		drag = 10,
		lightEmission = 0,
		maxRate = 0,
		burst = count,
		zOffset = 1,
		brightness = 1.6,
	}
end

local Presets: { [Tier]: { [string]: Emitter } } = {
	low = {
		foamTrail = foam(FOAM_WHITE, FOAM_BLUE, 0.22, 25, 8),
		foamTrailWide = foam(FOAM_WHITE, FOAM_BLUE, 0.26, 55, 8),
		foamTrailGold = foam(GOLD_LIGHT, GOLD, 0.22, 25, 8),
		mudChunks = mud(4),
		revealSparkle = sparkle(6),
		epicSparkle = farSparkle(6),
		cleanSparkle = cleanSparkle(6, 0.5),
		cleanSparkleFar = cleanSparkle(6, 1),
		shakeDroplets = droplets(6),
		furPuff = fur(4),
		bowHearts = hearts(3),
		dryerAir = air(6),
		roadDust = dust(5),
		shakeFlecks = flecks(8),
		rinseSpray = spray(8),
		showerStream = stream(8),
		perfumeMist = mist(4),
		perfumeJet = jet(12, { 0.15, 0.35, 1 }),
	},
	high = {
		foamTrail = foam(FOAM_WHITE, FOAM_BLUE, 0.22, 25, 16),
		foamTrailWide = foam(FOAM_WHITE, FOAM_BLUE, 0.26, 55, 16),
		foamTrailGold = foam(GOLD_LIGHT, GOLD, 0.22, 25, 16),
		mudChunks = mud(6),
		revealSparkle = sparkle(8),
		epicSparkle = farSparkle(8),
		cleanSparkle = cleanSparkle(8, 0.5),
		cleanSparkleFar = cleanSparkle(8, 1),
		shakeDroplets = droplets(10),
		furPuff = fur(6),
		bowHearts = hearts(3),
		dryerAir = air(12),
		roadDust = dust(9),
		shakeFlecks = flecks(14),
		rinseSpray = spray(16),
		perfumeMist = mist(7),
		perfumeJet = jet(24, { 0.4, 0.63, 1 }),
		showerStream = stream(16),
	},
}

-- Budget caps from the animation-vfx skill, section 7. The spec holds every preset under them.
local Budgets: { [Tier]: { maxRate: number, maxBurst: number, maxLifetime: number, maxHighlights: number } } =
	{
		low = { maxRate = 8, maxBurst = 12, maxLifetime = 1.5, maxHighlights = 2 },
		high = { maxRate = 16, maxBurst = 24, maxLifetime = 1.5, maxHighlights = 4 },
	}

return {
	emitters = Presets,
	budgets = Budgets,
}
