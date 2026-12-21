--!strict
-- CrateFlowRules: a cat crate opening as one smooth moment (switch crateFlow, issue 3741). Derek, 2026-12-21: "start
-- of cat crate spin is a little laggy", "add better sound / vfx for cat crate opens and it feels almost repititive
-- with the cat popping up twice after landing on it like 2 seperate animations", "have better vfx for rarer pets".
--
-- With the switch on, UI/PetRoll:
--   start   builds the strip, grows the band in over INTRO seconds and starts the clock only once the strip has
--           drawn and its first pictures are in (WAIT_MAX at most); the strip eases in over ACCEL of the roll, not
--           at top speed from its first frame; a slow frame moves the clock at most MAX_STEP, so a hitch never
--           jumps the strip by cards
--   sound   the crate opening sound as it starts, a soft tick as each card passes the gold marker (the same for
--           every pet), and a chime as it lands, higher and fuller for a rarer pet
--   landing the burst behind the won card takes the pet's rarity colour, with more rays, a wider glow and more
--           sparkles for a rarer pet; from Epic up the band flashes once and from Legendary up it gives a small
--           shake. All of it after the stop: nothing rarer shows or sounds before it (monetization-policy, no
--           near-miss build-up; RollRules keeps the roll the same length for every pet)
--   skip     a tap skips every opening, the first included (Derek: "cant click to skip pet crate opening for first
--           crate fix that")
--   hand-off the roll fades out into the pet card, and the card after a roll shows the pet at once: no crate shake,
--           no burst and no second pop (Effects/CrateReveal.wordOnly), only the rarity word lands
-- Pure, so tests/specs/CrateFlowRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))

local CrateFlowRules = {}

CrateFlowRules.FLAG = "crateFlow"
CrateFlowRules.INTRO = 0.18 -- seconds the band grows in before the strip moves
CrateFlowRules.WAIT_MAX = 0.35 -- the most the strip waits for its first pictures
CrateFlowRules.FIRST_CARDS = 7 -- the cards on screen as it starts (from 3, a few each side)
CrateFlowRules.ACCEL = 0.1 -- share of the roll spent speeding up from still
CrateFlowRules.MAX_STEP = 1 / 30 -- the most the roll's clock moves in one frame
CrateFlowRules.HOLD = 0.75 -- seconds the won card stays before the roll fades into the pet card
CrateFlowRules.FADE = 0.22 -- seconds the roll takes to fade out
CrateFlowRules.TICK_PITCH = 1.25 -- the tick's pitch (UI click, a little brighter)
CrateFlowRules.ROLLED_FOR = 4 -- seconds after a roll lands that a pet card counts as its card

-- A rarity's place, 1 (Common) to 5 (Legendary); unknown counts as Common.
function CrateFlowRules.tier(rarity: string?): number
	if rarity == nil then
		return 1
	end
	return table.find(CatRules.RARITIES, rarity) or 1
end

-- How far along the strip the roll is at `t` of `seconds`, 0 to 1: speeding up from still over ACCEL of the roll,
-- then easing out to a stop as RollRules.at does. Smooth (no jump in speed) where the two parts meet.
function CrateFlowRules.at(t: number, seconds: number): number
	if seconds <= 0 then
		return 1
	end
	local s = math.clamp(t / seconds, 0, 1)
	local p = CrateFlowRules.ACCEL
	-- ease-out part (1 - (1 - w)^3) * b starts at speed 3b / (1 - p); the ease-in part reaches it at s = p
	local b = 1 / (1 + 3 * p / (2 * (1 - p)))
	local a = 1 - b
	if s < p then
		local v = 3 * b / (1 - p)
		return v * s * s / (2 * p)
	end
	local w = (s - p) / (1 - p)
	return a + b * (1 - (1 - w) ^ 3)
end

-- The roll clock's step for a frame that took `dt` seconds.
function CrateFlowRules.step(dt: number): number
	return math.clamp(dt, 0, CrateFlowRules.MAX_STEP)
end

-- The card under the marker when the strip is at `at` (a float, cards counted from 1).
function CrateFlowRules.cardAt(at: number): number
	return math.floor(at + 0.5)
end

export type Burst = {
	rays: number, -- rays behind the card
	reach: number, -- the rays' length, times RollBurst.RAY_LENGTH
	glow: number, -- the glow rings' reach, times RollBurst.RINGS
	sparkles: number, -- stars popping round the card
	flash: boolean, -- the band flashes once (Epic up)
	shake: boolean, -- the band gives a small shake (Legendary up)
	pitch: number, -- the landing chime's pitch
	chime: string, -- the landing chime's cue: revealChime, from Rare the warmer petReveal chord
	extra: string?, -- a second cue with it: the star up sparkle for a Legendary
}

-- The landing for a pet of `rarity`: bigger and fuller the rarer it is.
function CrateFlowRules.burst(rarity: string?): Burst
	return CrateFlowRules.burstAt(CrateFlowRules.tier(rarity))
end

-- The same by tier (1 Common to 5 Legendary; out of range is held to it).
function CrateFlowRules.burstAt(tierIn: number): Burst
	local tier = math.clamp(math.floor(tierIn), 1, #CatRules.RARITIES)
	return {
		rays = 10 + 4 * tier,
		reach = 0.85 + 0.15 * tier,
		glow = 0.9 + 0.15 * (tier - 1),
		sparkles = 2 + tier,
		flash = tier >= 4,
		shake = tier >= 5,
		pitch = 0.94 + 0.06 * tier,
		chime = if tier >= 3 then "petReveal" else "revealChime",
		extra = if tier >= 5 then "starUp" else nil,
	}
end

-- The band's sideways nudge in design px `t` seconds into a Legendary's shake: dies away over SHAKE seconds.
CrateFlowRules.SHAKE = 0.35
CrateFlowRules.SHAKE_PX = 7
function CrateFlowRules.shake(t: number): number
	if t <= 0 or t >= CrateFlowRules.SHAKE then
		return 0
	end
	return CrateFlowRules.SHAKE_PX * math.sin(t * 55) * (1 - t / CrateFlowRules.SHAKE)
end

-- The band's flash (0 clear to FLASH_SEEN) `t` seconds after the stop: one quick flash, never more.
CrateFlowRules.FLASH = 0.3
CrateFlowRules.FLASH_SEEN = 0.55
function CrateFlowRules.flash(t: number): number
	if t <= 0 or t >= CrateFlowRules.FLASH then
		return 0
	end
	return CrateFlowRules.FLASH_SEEN * (1 - t / CrateFlowRules.FLASH)
end

return table.freeze(CrateFlowRules)
