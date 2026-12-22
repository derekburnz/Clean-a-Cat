--!strict
-- GiftRevealRules: the end of the town gift's roll pop-up (switch giftReveal, issue 3303). Derek, 2026-12-16: "make
-- the ending bit of the random gift open animation better". With the switch on, once the strip has stopped on the
-- reward the server already rolled and paid (UI/TownGiftRoll):
--   * the prize lifts out of the strip from where its card stopped, pops a little past its size and settles;
--   * a soft glow and one ring in its rarity's colour open behind it, and the rays fade in;
--   * a row of five stars shows the rarity without words (1 Common to 5 Legendary), the won ones popping in one by one;
--   * then its name, its rarity pill and the green tick pop in, one after another.
-- A tap cannot close the pop-up before CLOSE_AFTER, so a tap that sped the roll never skips the prize. Nothing here
-- is random, nothing blinks (each piece appears once and stays) and there is no near miss: the reward was fixed before
-- the roll began. The odds button is never covered. Reduced Motion draws it all still at once.
-- Switch giftTick (issue 3896, Derek 2026-12-22: "presents around map should pop up the checkmark to clear it faster"):
-- the roll is shorter at the same card speed, and the tick comes in with the prize instead of after the stars, name and
-- pill, which still play; the tick closes from its first frame. With no tap the tick is in under 3 s, not 5 to 6.
-- A tap skips the animation ("making tapping/clicking in gift menu skip animation", Derek 2026-12-22): from the roll
-- straight to the prize with every piece in, and the next tap closes.
-- Pure, so tests/specs/GiftRevealRules.spec.luau covers it.
local GiftRevealRules = {}

GiftRevealRules.FLAG = "giftReveal"

GiftRevealRules.TICK_FLAG = "giftTick"
GiftRevealRules.TICK_ROLL = 2.2 -- (giftTick) seconds the strip rolls
GiftRevealRules.TICK_HOLD = 0.25 -- (giftTick) seconds the won card stays under the marker before the reveal
GiftRevealRules.TICK_AT = 0.2 -- (giftTick) seconds after the lift starts: the tick, whatever the rarity

GiftRevealRules.HOLD = 0.4 -- seconds the won card stays big under the marker before the lift
GiftRevealRules.LIFT = 0.3 -- seconds the prize takes from the strip's row up to its place
GiftRevealRules.POP_FROM = 0.6 -- the prize starts at the size of its picture in the strip
GiftRevealRules.POP_PEAK = 1.16
GiftRevealRules.POP_PEAK_AT = 0.22 -- seconds
GiftRevealRules.POP_SECONDS = 0.42 -- settled at 1
GiftRevealRules.RING_SECONDS = 0.55 -- the one ring's life
GiftRevealRules.STARS_AT = 0.3 -- seconds after the lift starts: the first star
GiftRevealRules.STAR_EVERY = 0.09 -- seconds between stars
GiftRevealRules.STAR_SLOTS = 5
GiftRevealRules.NAME_AFTER = 0.08 -- seconds after the last star: the name
GiftRevealRules.CHIP_AFTER = 0.2 -- seconds after the name: the rarity pill
GiftRevealRules.OK_AFTER = 0.2 -- seconds after the pill: the tick button
GiftRevealRules.PIECE_POP = 0.22 -- seconds a name, pill, star or button takes to pop in
GiftRevealRules.BREATH = 0.025 -- how far the settled prize grows and shrinks
GiftRevealRules.BREATH_SECONDS = 2.4 -- one slow breath
GiftRevealRules.TWINKLE_RANK = 4 -- Epic and Legendary also get slow twinkles round the prize
GiftRevealRules.TWINKLE_SECONDS = 2.4 -- one twinkle grows and goes; three of them, so about one a second

local RANK: { [string]: number } = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 }

-- How many of the five stars a rarity lights: 1 for Common (and for a rarity it does not know) up to 5.
function GiftRevealRules.stars(rarity: string): number
	return RANK[rarity] or 1
end

-- The prize's size `t` seconds after the lift starts: POP_FROM, eased up to POP_PEAK, then down to 1.
function GiftRevealRules.prizeScale(t: number): number
	if t >= GiftRevealRules.POP_SECONDS then
		return 1
	end
	if t <= GiftRevealRules.POP_PEAK_AT then
		local k = math.max(t, 0) / GiftRevealRules.POP_PEAK_AT
		local eased = 1 - (1 - k) * (1 - k)
		return GiftRevealRules.POP_FROM
			+ (GiftRevealRules.POP_PEAK - GiftRevealRules.POP_FROM) * eased
	end
	local k = (t - GiftRevealRules.POP_PEAK_AT)
		/ (GiftRevealRules.POP_SECONDS - GiftRevealRules.POP_PEAK_AT)
	local eased = k * k * (3 - 2 * k)
	return GiftRevealRules.POP_PEAK + (1 - GiftRevealRules.POP_PEAK) * eased
end

-- The settled prize's slow breath `t` seconds after it settled: within BREATH of 1.
function GiftRevealRules.breath(t: number): number
	return 1 + GiftRevealRules.BREATH * math.sin(t / GiftRevealRules.BREATH_SECONDS * math.pi * 2)
end

-- How far the prize has risen from the strip's row to its place, 0 to 1.
function GiftRevealRules.lift(t: number): number
	local k = math.clamp(t / GiftRevealRules.LIFT, 0, 1)
	return 1 - (1 - k) ^ 3
end

-- The ring `t` seconds in: its size from 0 (the prize's own) to 1 (full), and how see-through its line is.
function GiftRevealRules.ring(t: number): (number, number)
	local k = math.clamp(t / GiftRevealRules.RING_SECONDS, 0, 1)
	return 1 - (1 - k) * (1 - k), k
end

-- When star `index` (from 1) pops in, in seconds after the lift starts.
function GiftRevealRules.starAt(index: number): number
	return GiftRevealRules.STARS_AT + (math.max(index, 1) - 1) * GiftRevealRules.STAR_EVERY
end

-- When the name, the rarity pill and the tick button pop in for a rarity, in seconds after the lift starts.
function GiftRevealRules.nameAt(rarity: string): number
	return GiftRevealRules.starAt(GiftRevealRules.stars(rarity)) + GiftRevealRules.NAME_AFTER
end

function GiftRevealRules.chipAt(rarity: string): number
	return GiftRevealRules.nameAt(rarity) + GiftRevealRules.CHIP_AFTER
end

function GiftRevealRules.okAt(rarity: string): number
	return GiftRevealRules.chipAt(rarity) + GiftRevealRules.OK_AFTER
end

-- Whether a tap may close the pop-up `t` seconds after the lift started: only once the tick button is in.
function GiftRevealRules.mayClose(rarity: string, t: number): boolean
	return t >= GiftRevealRules.okAt(rarity) + GiftRevealRules.PIECE_POP
end

-- (giftTick) Whether a tap may close the pop-up `t` seconds after the lift started. The tick itself works from the
-- frame it shows; a tap on the dim waits until the tick has popped in, so taps that sped the roll do not skip the prize.
-- After a skip (`skipped`) the tick is in at once.
function GiftRevealRules.tickMayClose(t: number, onTick: boolean, skipped: boolean?): boolean
	if onTick and skipped then
		return true
	end
	return t >= GiftRevealRules.TICK_AT + (if onTick then 0 else GiftRevealRules.PIECE_POP)
end

-- (giftTick) Seconds after the lift starts by which every piece of the reveal is in: where a skip jumps to.
function GiftRevealRules.settledAt(rarity: string): number
	return GiftRevealRules.okAt(rarity) + GiftRevealRules.PIECE_POP
end

-- (giftTick) How far along the strip a roll of `seconds` starts, so it moves as fast as one of `full` seconds that
-- starts at `first`: a shorter roll passes fewer cards, never faster ones.
function GiftRevealRules.rollFrom(
	first: number,
	stop: number,
	seconds: number,
	full: number
): number
	return stop - (stop - first) * math.clamp(seconds / full, 0, 1)
end

-- A piece's size `t` seconds after its own start: 0.5, a little past 1, then 1.
function GiftRevealRules.piece(t: number): number
	local k = math.clamp(t / GiftRevealRules.PIECE_POP, 0, 1)
	if k >= 1 then
		return 1
	end
	if k < 0.6 then
		local e = k / 0.6
		return 0.5 + 0.6 * (1 - (1 - e) * (1 - e))
	end
	return 1.1 - 0.1 * ((k - 0.6) / 0.4)
end

return GiftRevealRules
