--!strict
-- PopSteadyRules: the reward pop-ups come in with one smooth move and stay still (switch popSteady, issue 4757). Derek,
-- 2026-12-27: "certain pop up rewards on screen look bad and can twitch a bit when popping up". What twitched, frame by
-- frame (tools/cloudcheck/uigate-scenes/PopSteady.luau measures it):
--   * the pet card sized itself round its rarity word, so the word's slam from 1.6 times its size blew the whole card
--     up by up to 40% in one frame and shrank it back over the next ten;
--   * the numbers counted up in centred words, so every new digit pushed the whole line left and right for half a second;
--   * words that wrap under a growing card are drawn at whole pixel sizes, so a line could break in two and join again;
--   * the card and the item each went over their size, under it and back, with a tilt, one after the other;
--   * an "Equip now" button that landed late made the card taller in one frame.
-- Here every row has a room of its own that no motion changes, the words are final from the first frame, their line
-- breaks are set once, and the card goes over its size once and settles.
-- Pure, so tests/specs/PopSteadyRules.spec.luau covers it; UI/RewardPop, Effects/RewardBurst, Effects/CrateReveal and
-- UI/ToastCard read it.
--
--   PopSteadyRules.cardScale(t)    the card's size: FROM, once past 1, then 1 by CARD_AT
--   PopSteadyRules.itemScale(t)    the item's, a touch later and larger; 1 by ITEM_AT
--   PopSteadyRules.raysScale(t)    the rays': grow once to 1, never past it
--   PopSteadyRules.raysTurn(t)     the rays' angle: the slow turn from the first frame
--   PopSteadyRules.wordScale(u)    the rarity word's, 0 to 1 of its landing: WORD_FROM down to 1
--   PopSteadyRules.open(t)         how far a late button's room has opened, 0 to 1
--   PopSteadyRules.measureSize(size, added)   the size to measure words at so their breaks hold all through the grow
--   PopSteadyRules.lines(text, room, measure)   the words with their line breaks set: as few lines as fit, evenly full
--   PopSteadyRules.pictureSide(side, tall, room, share)   the picture's side, smaller when the card would not fit the screen
local PopSteadyRules = {}

PopSteadyRules.FLAG = "popSteady"

-- seconds from the pop's first frame
PopSteadyRules.FROM = 0.8
PopSteadyRules.PEAK = 1.04
PopSteadyRules.PEAK_AT = 0.13
PopSteadyRules.CARD_AT = 0.24
PopSteadyRules.ITEM_FROM = 0.6
PopSteadyRules.ITEM_PEAK = 1.12
PopSteadyRules.ITEM_PEAK_AT = 0.2
PopSteadyRules.ITEM_AT = 0.36
PopSteadyRules.RAYS_FROM = 0.6
PopSteadyRules.RAYS_AT = 0.36
PopSteadyRules.TURN = 18 -- degrees a second
PopSteadyRules.WORD_FROM = 1.25
PopSteadyRules.OPEN = 0.18 -- seconds a late button's room takes to open

PopSteadyRules.SPARE = 1.05 -- words are measured this much wider than drawn, so a pixel never moves a break
PopSteadyRules.LINE = 1.08 -- a line's height against its words' size
local LEAST_PICTURE = 0.55 -- the picture never goes under this share of its side

local function easeOut(k: number): number
	local c = math.clamp(k, 0, 1)
	return 1 - (1 - c) * (1 - c)
end

local function easeInOut(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

-- `from` up to `peak` by `peakAt`, then down to 1 by `at` and never under it
local function once(t: number, from: number, peakAt: number, peak: number, at: number): number
	if t >= at then
		return 1
	elseif t <= peakAt then
		return from + (peak - from) * easeOut(t / peakAt)
	end
	return peak + (1 - peak) * easeInOut((t - peakAt) / (at - peakAt))
end

function PopSteadyRules.cardScale(t: number): number
	local R = PopSteadyRules
	return once(t, R.FROM, R.PEAK_AT, R.PEAK, R.CARD_AT)
end

function PopSteadyRules.itemScale(t: number): number
	local R = PopSteadyRules
	return once(t, R.ITEM_FROM, R.ITEM_PEAK_AT, R.ITEM_PEAK, R.ITEM_AT)
end

function PopSteadyRules.raysScale(t: number): number
	local R = PopSteadyRules
	return R.RAYS_FROM + (1 - R.RAYS_FROM) * easeOut(t / R.RAYS_AT)
end

function PopSteadyRules.raysTurn(t: number): number
	return (math.max(t, 0) * PopSteadyRules.TURN) % 360
end

function PopSteadyRules.wordScale(u: number): number
	return PopSteadyRules.WORD_FROM + (1 - PopSteadyRules.WORD_FROM) * easeOut(u)
end

function PopSteadyRules.open(t: number): number
	return easeInOut(t / PopSteadyRules.OPEN)
end

-- `size` px words draw at size + `added` (Roblox's bigger text adds screen px after every UIScale), so against a card
-- still at FROM they are at their widest: words that fit there fit at every size after it.
function PopSteadyRules.measureSize(size: number, added: number): number
	return math.ceil((size + added / PopSteadyRules.FROM) * PopSteadyRules.SPARE)
end

local function fill(words: { string }, room: number, measure: (string) -> number): { string }
	local lines: { string } = {}
	local line = ""
	for _, word in words do
		local longer = if line == "" then word else `{line} {word}`
		if line ~= "" and measure(longer) > room then
			table.insert(lines, line)
			line = word
		else
			line = longer
		end
	end
	table.insert(lines, line)
	return lines
end

-- The lines `text` takes in `room` px. Two lines or more are made about as long as each other, so no word is left alone
-- on the last one ("+1500 coins and" over "2 Bubble Shampoo!").
function PopSteadyRules.lines(text: string, room: number, measure: (string) -> number): { string }
	local words: { string } = {}
	for word in string.gmatch(text, "%S+") do
		local last = words[#words]
		if last and string.match(last, "^[%d,]+$") then
			words[#words] = `{last} {word}` -- a count stays with its thing: never "2" over "Bubble Shampoo"
		else
			table.insert(words, word)
		end
	end
	if #words == 0 then
		return {}
	end
	local best = fill(words, room, measure)
	if #best == 1 then
		return best
	end
	local low, high = 0, room
	for _ = 1, 8 do
		local middle = (low + high) / 2
		local tried = fill(words, middle, measure)
		local widest = 0
		for _, line in tried do
			widest = math.max(widest, measure(line))
		end
		if #tried <= #best and widest <= room then
			best = tried
			high = middle
		else
			low = middle
		end
	end
	return best
end

-- `side` px, or less when the card is taller than the screen's `room`: `tall` is the card's height with that picture, of
-- which `share` px go for each px of its side.
function PopSteadyRules.pictureSide(side: number, tall: number, room: number, share: number): number
	local over = math.max(0, tall - room)
	return math.floor(math.max(side * LEAST_PICTURE, side - over / math.max(share, 0.01)))
end

return table.freeze(PopSteadyRules)
