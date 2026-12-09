--!strict
-- RewardBurstRules: the lively reward pop-up (issue 2568, switch rewardBurst). Derek, 2026-12-09: "make the popups for
-- daily reward claims etc a little better and not such a stale popup vfx/animation". Pure, so
-- tests/specs/RewardBurstRules.spec.luau covers it; Effects/RewardBurst draws it and UI/RewardPop holds it.
--
-- One shared pop for every claim: a white card rimmed in pink bounces in, pink and white rays and a soft glow grow
-- behind the item, the item pops big and settles with a small wobble, sparkles and confetti burst out, the numbers
-- count up, a soft sound plays and any tap closes it. Every motion has settled by SETTLED seconds (under 1.5 s).
--
--   RewardBurstRules.cardScale(t)          the card's grow: 0.4 up past 1, a small dip, then 1
--   RewardBurstRules.itemScale(t)          the item's pop: hidden, then big, a dip, then 1
--   RewardBurstRules.itemTurn(t)           the item's wobble in degrees, 0 once settled
--   RewardBurstRules.raysScale(t)          the rays' grow from nothing, with a small overshoot
--   RewardBurstRules.raysTurn(t)           the rays' angle: a quick spin that slows to the slow turn
--   RewardBurstRules.countK(t)             0 to 1, how far the numbers have counted
--   RewardBurstRules.countUp(text, k)      the text with its reward numbers at k of their value
--   RewardBurstRules.isClaim(text, kind, tappedAgo)   true when a notice is a claim's reward
--   RewardBurstRules.popOf(text)           a claim notice's words: the reward big, where it came from under it
--   RewardBurstRules.popFor(text, toastPop) the words to show, the big popup's own when it has some
--   RewardBurstRules.soundOf(text)         the cue to play, or nil when the claim has its own sound already
local RewardBurstRules = {}

RewardBurstRules.FLAG = "rewardBurst"

-- timings, seconds from the pop's first frame
RewardBurstRules.CARD_PEAK_AT = 0.16
RewardBurstRules.CARD_DIP_AT = 0.24
RewardBurstRules.CARD_AT = 0.32
RewardBurstRules.CARD_FROM = 0.4
RewardBurstRules.CARD_PEAK = 1.1
RewardBurstRules.CARD_DIP = 0.97
RewardBurstRules.ITEM_FROM_AT = 0.08 -- the item waits for the card
RewardBurstRules.ITEM_PEAK_AT = 0.26
RewardBurstRules.ITEM_DIP_AT = 0.38
RewardBurstRules.ITEM_AT = 0.5
RewardBurstRules.ITEM_PEAK = 1.3
RewardBurstRules.ITEM_DIP = 0.92
RewardBurstRules.WOBBLE = 12 -- degrees at the item's first frame
RewardBurstRules.RAYS_AT = 0.4
RewardBurstRules.RAYS_PEAK = 1.08
RewardBurstRules.SPIN = 140 -- degrees the rays sweep as they open
RewardBurstRules.TURN = 18 -- degrees a second after that
RewardBurstRules.BURST_AT = 0.22 -- sparkles and confetti leave as the item peaks
RewardBurstRules.SPARKLE_LIFE = 0.6
RewardBurstRules.CONFETTI_LIFE = 0.85
RewardBurstRules.COUNT_FROM = 0.2
RewardBurstRules.COUNT_SECONDS = 0.5
RewardBurstRules.HINT_AT = 0.7 -- "Tap to close" fades in
RewardBurstRules.SETTLED = 1.1 -- every motion is done; kept under 1.5 s (Derek wants it short)

-- how long the pop holds before it closes by itself; a tap closes it at any time
RewardBurstRules.HOLD = 2.2
RewardBurstRules.HOLD_SHORT = 1.0 -- when more notices wait
RewardBurstRules.FADE = 0.15

-- a notice that arrives this soon after a tap on a Claim or Claim all button is that claim's reward
RewardBurstRules.CLAIM_WINDOW = 3

-- budgets: phone and PC are the same, these are UI frames, not particles
RewardBurstRules.SPARKLES = 8
RewardBurstRules.CONFETTI = 14
RewardBurstRules.SPARKLES_LESS = 4 -- Less sparkle (Comfort): fewer sparkles, no confetti

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function easeOut(k: number): number
	local c = math.clamp(k, 0, 1)
	return 1 - (1 - c) * (1 - c)
end

local function easeInOut(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

-- from `from` up to `peak` by `peakAt`, down to `dip` by `dipAt`, then to 1 by `at`
local function bounce(
	t: number,
	startAt: number,
	from: number,
	peakAt: number,
	peak: number,
	dipAt: number,
	dip: number,
	at: number
): number
	if t >= at then
		return 1
	end
	if t <= startAt then
		return from
	end
	if t <= peakAt then
		return lerp(from, peak, easeOut((t - startAt) / (peakAt - startAt)))
	end
	if t <= dipAt then
		return lerp(peak, dip, easeInOut((t - peakAt) / (dipAt - peakAt)))
	end
	return lerp(dip, 1, easeInOut((t - dipAt) / (at - dipAt)))
end

function RewardBurstRules.cardScale(t: number): number
	local R = RewardBurstRules
	return bounce(
		t,
		0,
		R.CARD_FROM,
		R.CARD_PEAK_AT,
		R.CARD_PEAK,
		R.CARD_DIP_AT,
		R.CARD_DIP,
		R.CARD_AT
	)
end

function RewardBurstRules.itemScale(t: number): number
	local R = RewardBurstRules
	return bounce(
		t,
		R.ITEM_FROM_AT,
		0,
		R.ITEM_PEAK_AT,
		R.ITEM_PEAK,
		R.ITEM_DIP_AT,
		R.ITEM_DIP,
		R.ITEM_AT
	)
end

function RewardBurstRules.itemTurn(t: number): number
	local R = RewardBurstRules
	if t <= R.ITEM_FROM_AT then
		return -R.WOBBLE
	end
	if t >= R.ITEM_AT then
		return 0
	end
	-- one swing past upright and back, shrinking to nothing
	local k = (t - R.ITEM_FROM_AT) / (R.ITEM_AT - R.ITEM_FROM_AT)
	return -R.WOBBLE * math.cos(k * math.pi * 1.5) * (1 - k)
end

function RewardBurstRules.raysScale(t: number): number
	local R = RewardBurstRules
	if t >= R.RAYS_AT then
		return 1
	end
	local peakAt = R.RAYS_AT * 0.7
	if t <= peakAt then
		return lerp(0, R.RAYS_PEAK, easeOut(t / peakAt))
	end
	return lerp(R.RAYS_PEAK, 1, easeInOut((t - peakAt) / (R.RAYS_AT - peakAt)))
end

function RewardBurstRules.raysTurn(t: number): number
	local R = RewardBurstRules
	local sweep = R.SPIN * easeOut(t / R.RAYS_AT)
	return (sweep + math.max(t, 0) * R.TURN) % 360
end

function RewardBurstRules.countK(t: number): number
	local R = RewardBurstRules
	return easeOut((t - R.COUNT_FROM) / R.COUNT_SECONDS)
end

-- numbers that name a step or a total, not an amount, never count ("Day 3", "level 4", "star 2", "(3 of 12)")
local NOT_AMOUNT = { "day ", "level ", "star ", "tier ", "(", " of " }

local function isAmount(before: string): boolean
	local lower = string.lower(before)
	for _, word in NOT_AMOUNT do
		if string.sub(lower, -#word) == word then
			return false
		end
	end
	return true
end

function RewardBurstRules.countUp(text: string, k: number): string
	if k >= 1 then
		return text
	end
	local parts: { string } = {}
	local from = 1
	while true do
		local at, stop = string.find(text, "%d+", from)
		if at == nil or stop == nil then
			break
		end
		local digits = string.sub(text, at, stop)
		local value = tonumber(digits) or 0
		table.insert(parts, string.sub(text, from, at - 1))
		if value < 2 or not isAmount(string.sub(text, math.max(1, at - 6), at - 1)) then
			table.insert(parts, digits)
		else
			table.insert(parts, tostring(math.floor(value * math.clamp(k, 0, 1))))
		end
		from = stop + 1
	end
	table.insert(parts, string.sub(text, from))
	return table.concat(parts)
end

-- notice shapes that are always a claim's reward, tap or not (the server's own words)
local CLAIM_SHAPES = {
	"^Day %d+:", -- the daily check-in (CheckinService)
	"^Play gift:", -- a Play gift (PlayGiftService)
	"^Cat Index reward:", -- an Index milestone (IndexService)
	"^Cat Index bonus", -- an Index milestone for good
	"New title:", -- an achievement with a title (AchievementService)
	"Thank you for playing!", -- a Free Reward (FreeRewardService)
	"^CatPass:", -- CatPass rewards from a season or a purchase
	"^Claimed", -- the Claim all summary (issue 2549) may start so
	"^Claim all", -- or so
}

-- True when `text` is the reward of a claim the player made: one of the claim shapes, or any reward notice that came
-- within CLAIM_WINDOW seconds of their tap on a Claim or Claim all button (`tappedAgo`, math.huge when none).
-- A warning is never a claim.
function RewardBurstRules.isClaim(
	text: string,
	kind: ("info" | "warning")?,
	tappedAgo: number
): boolean
	if kind == "warning" then
		return false
	end
	local lower = string.lower(text)
	if
		string.find(lower, "can't", 1, true) ~= nil
		or string.find(lower, "not yet", 1, true) ~= nil
		or string.find(lower, "more coins to", 1, true) ~= nil
	then
		return false
	end
	for _, shape in CLAIM_SHAPES do
		if string.find(text, shape) ~= nil then
			return true
		end
	end
	return tappedAgo >= 0 and tappedAgo <= RewardBurstRules.CLAIM_WINDOW
end

export type Pop = { title: string, sub: string }

local function trim(s: string): string
	return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

-- A claim notice's words: the reward big, and where it came from under it. "Play gift: +50 coins!" is "+50 coins!"
-- over "Play gift"; "+80 coins! New title: Bubble Pro" is "+80 coins!" over "New title: Bubble Pro".
function RewardBurstRules.popOf(text: string): Pop
	local first, rest = string.match(text, "^(.-[!%.])%s+(.+)$")
	if first ~= nil and rest ~= nil and string.find(first, ":", 1, true) == nil then
		return { title = trim(first), sub = trim(rest) }
	end
	local from, what = string.match(text, "^([^:]+):%s*(.+)$")
	if from ~= nil and what ~= nil then
		return { title = trim(what), sub = trim(from) }
	end
	return { title = trim(text), sub = "" }
end

-- The words a claim's pop shows, given the big popup's own words for it (`toastPop`, ToastRules.popOf, or nil). The
-- big popup's words win (a crate keeps "It's waiting on your spa floor"), except for a notice led by where it came
-- from ("Day 3: 120 coins!"), which shows the reward big.
function RewardBurstRules.popFor(text: string, toastPop: Pop?): Pop
	if toastPop ~= nil and string.match(text, "^[^!%.]-:") == nil then
		return toastPop
	end
	return RewardBurstRules.popOf(text)
end

-- The soft sound for a claim's pop, or nil when the claim already plays its own (the check-in's own cue).
function RewardBurstRules.soundOf(text: string): string?
	if string.match(text, "^Day %d+:") then
		return nil
	end
	return "giftClaim"
end

return table.freeze(RewardBurstRules)
