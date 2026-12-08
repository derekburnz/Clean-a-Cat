--!strict
-- FiveStarRules: the wash score out of 5 (switch fiveStars, issue 1751; Design-Agent's spec on the issue). Derek,
-- 2026-12-04: "make getting 5 stars actually difficult so that people want to chase the 5 stars and can give good
-- rewards for a 5 star clean not just always making it 5 stars and make the system like #/5 stars".
--
-- Five stars, each earned for one thing the server itself measures, each with a picture so a child sees what to try:
--   1 paw      the wash is finished (always)
--   2 clock    CLOCK_SECONDS or less a hand step on average
--   3 bolt     BOLT_SECONDS or less a step
--   4 heart    the cat was picked up with HEART_SHARE or more of its heart bar left
--   5 sparkle  stars 2, 3 and 4 all earned, and SPARKLE_SECONDS or less a step
-- The score is how many are earned, 1 to 5, never 0: a slow wash still pays and nothing ever says "fail".
-- Pay: the wash's coins times PAY_TIMES[score], and a 5 star wash doubles that customer's tip (TIP_TIMES).
-- Spa stars: the customer gives the score; a rarer cat's extra stars stay their own "+N" (RecapRules.starSplit).
-- Suds and a new spa's first two customers always get 5 of 5 (HeartRules.TUTORIAL_STARS_CUSTOMERS).
-- Not here: misses or mud left, which the server cannot verify yet (issue 1731 may add one).
-- Pure, so tests/specs/FiveStarRules.spec.luau covers it; SpaService runs it.
local HeartRules = require(script.Parent:WaitForChild("HeartRules"))

local FiveStarRules = {}

FiveStarRules.FLAG = "fiveStars"
FiveStarRules.MAX = 5
-- (issue 2065) A careful new player with the starter tools takes about 13 to 18 s a counted step: the slower starter
-- tools and the turns (starterSlow, washSides), the shake between steps and the bath's lather and rinse counted as
-- one step. At 20 and 12 s most full washes scored 1 or 2, so the first minute felt like failing. Now a careful wash
-- earns stars 1 to 4 and only the fifth is the chase.
FiveStarRules.CLOCK_SECONDS = 30 -- a hand step on average, for star 2 (was 20)
FiveStarRules.BOLT_SECONDS = 18 -- for star 3 (was 12)
FiveStarRules.SPARKLE_SECONDS = 8 -- for star 5; the first number to tune (about 1 wash in 8 with starting tools)
FiveStarRules.HEART_SHARE = 0.5 -- of the heart bar left at the pick-up, for star 4
-- By score (tuning pay.stars). With 4 now the usual score, 4 pays what the old usual score paid (x1.1), so the hand
-- wash coin rate of tuning section 7 holds; 5 stays about a sixth over 4, plus the doubled tip. Was 1, 1.05, 1.1,
-- 1.2, 1.4.
FiveStarRules.PAY_TIMES = table.freeze({ 1, 1.03, 1.06, 1.1, 1.3 }) :: { number }
FiveStarRules.TIP_TIMES = 2 -- a 5 star wash's tip
FiveStarRules.QUEST_SCORE = 3 -- "Get 3 stars" quests count a wash of this score or better
FiveStarRules.LIKE_SCORE = 5 -- the like ask's good moment

-- The five stars in order: its key, its picture (an Icons name) and what earns it, in plain words for the card.
export type Star = { key: string, icon: string, say: string }
FiveStarRules.STARS = table.freeze({
	table.freeze({ key = "paw", icon = "Paw", say = "Finish the wash" }),
	table.freeze({ key = "clock", icon = "Clock", say = "Wash at a steady pace" }),
	table.freeze({ key = "bolt", icon = "Bolt", say = "Wash quickly" }),
	table.freeze({
		key = "heart",
		icon = "Heart",
		say = "Pick the cat up while its heart is half full",
	}),
	table.freeze({ key = "sparkle", icon = "Sparkle", say = "Do all of it, super fast" }),
}) :: { Star }

-- Which stars a wash earned, as five booleans in the order of STARS. `seconds` of hand work over `steps` hand
-- steps; `heartLeft` is the share of the heart bar left at the pick-up (nil when the server has none: not earned).
-- A wash reported faster than HeartRules.MIN_STEP_SECONDS a step is not a hand wash and earns no speed star.
function FiveStarRules.earned(seconds: number, steps: number, heartLeft: number?): { boolean }
	local each = seconds / math.max(steps, 1)
	local real = each == each and each >= HeartRules.MIN_STEP_SECONDS
	local clock = real and each <= FiveStarRules.CLOCK_SECONDS
	local bolt = real and each <= FiveStarRules.BOLT_SECONDS
	local heart = heartLeft ~= nil
		and heartLeft == heartLeft
		and heartLeft >= FiveStarRules.HEART_SHARE
	local sparkle = clock and bolt and heart and each <= FiveStarRules.SPARKLE_SECONDS
	return { true, clock, bolt, heart, sparkle }
end

-- Every star: the tutorial's washes.
function FiveStarRules.all(): { boolean }
	return { true, true, true, true, true }
end

-- The score, 1 to 5: how many stars `earned` holds.
function FiveStarRules.score(earned: { boolean }): number
	local count = 0
	for index = 1, FiveStarRules.MAX do
		if earned[index] == true then
			count += 1
		end
	end
	return math.clamp(count, 1, FiveStarRules.MAX)
end

-- The earned stars as one whole number for the network (bit `index - 1` set for star `index`), and back. A number
-- that is not a real set of stars (no paw, a sparkle without the three before it, out of range) is nil.
function FiveStarRules.pack(earned: { boolean }): number
	local bits = 0
	for index = 1, FiveStarRules.MAX do
		if earned[index] == true then
			bits += 2 ^ (index - 1)
		end
	end
	return bits
end

function FiveStarRules.unpack(raw: unknown): { boolean }?
	if type(raw) ~= "number" or raw ~= raw or raw % 1 ~= 0 or raw < 1 or raw > 31 then
		return nil
	end
	local earned: { boolean } = {}
	for index = 1, FiveStarRules.MAX do
		earned[index] = (raw // 2 ^ (index - 1)) % 2 == 1
	end
	if not earned[1] or (earned[5] and not (earned[2] and earned[3] and earned[4])) then
		return nil
	end
	if earned[3] and not earned[2] then
		return nil -- quick is always steady too
	end
	return earned
end

-- The pay multiplier for `score`.
function FiveStarRules.payTimes(score: number): number
	return FiveStarRules.PAY_TIMES[math.clamp(math.floor(score), 1, FiveStarRules.MAX)]
end

-- The tip a customer leaves after a wash of `score`: doubled at 5.
function FiveStarRules.tip(tip: number, score: number): number
	return if score >= FiveStarRules.MAX then tip * FiveStarRules.TIP_TIMES else tip
end

-- The spa stars a customer gives: the score, plus the rarity's stars over a Common's 1 (as CatRules.gradeStars).
function FiveStarRules.spaStars(rarityStars: number, score: number): number
	return math.clamp(math.floor(score), 1, FiveStarRules.MAX) + math.max(rarityStars - 1, 0)
end

-- The card's words: "3/5".
function FiveStarRules.outOf(score: number): string
	return `{math.clamp(math.floor(score), 1, FiveStarRules.MAX)}/{FiveStarRules.MAX}`
end

return table.freeze(FiveStarRules)
