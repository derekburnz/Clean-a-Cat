--!strict
-- GlobeOpenRules: the Snow Globe's opening (switch globeOpen, issue 3588). Derek, 2026-12-19: "add a gacha opening
-- animation and make it much more clear as to whats obtained". After a roll the server has already rolled and given
-- (bells, a free Christmas Pass roll or Robux), UI/GlobeOpen plays:
--   * Open: the snow globe shakes harder and harder in a glow of the best rarity in the roll, snow swirling, then
--     bursts in a flash of sparkles. The glow only tells what is already won: nothing is near a miss.
--   * Items: each item big, one at a time, in the order rolled: its picture on a glow in its rarity's colour, five
--     stars for its rarity, its name, what kind of thing it is in words and a picture ("Cat outfit", "Spa look",
--     "Pet"), its rarity pill and whether it is new ("New!") or turned into shards ("+10 shards"). A tap or Next
--     shows the next one once this one has popped in; it moves on by itself after a short look.
--   * Summary (rolls of more than one): every item at once in a grid, new ones marked, and the shards got in all.
-- A tap never skips an item before it shows; Skip (rolls of more than one) jumps to the summary, where every item is.
-- Reduced Motion: no shake, no swirl, each piece drawn at once. Pure, so tests/specs/GlobeOpenRules.spec.luau covers
-- it.
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local GiftRevealRules = require(script.Parent:WaitForChild("GiftRevealRules"))

local GlobeOpenRules = {}

GlobeOpenRules.FLAG = "globeOpen"

GlobeOpenRules.SHAKE = 1.1 -- seconds the globe shakes before it bursts
GlobeOpenRules.SHAKE_HURRY = 0.25 -- seconds left of the shake after a tap
GlobeOpenRules.SHAKE_MAX = 9 -- degrees: the widest tilt, at the end
GlobeOpenRules.SHAKE_TURNS = 7 -- back and forth swings over the whole shake
GlobeOpenRules.BURST = 0.3 -- seconds of the flash before the first item
GlobeOpenRules.MIN_LOOK = 0.45 -- seconds an item shows before a tap may move on
GlobeOpenRules.LOOK = 1.6 -- seconds an item shows before it moves on by itself (rolls of more than one)
GlobeOpenRules.LOOK_RARE = 2.4 -- for an Epic or a Legendary
GlobeOpenRules.CLOSE_AFTER = 0.5 -- seconds before a tap may close the last card
GlobeOpenRules.AUTO_CLOSE = 12 -- seconds the last card stays when nobody taps
GlobeOpenRules.MAX = 10 -- items shown: the biggest roll

GlobeOpenRules.SUMMARY_COLUMNS = 5

-- (switch globeChime, issue 3630) The opening's sounds, all cues the game already has (client/Audio/Cues.luau): a bell
-- jingle as the globe starts to shake, the crate pop as it bursts, a chime as each item shows and the claim sound on
-- the summary. The UI gate's still poses play nothing.
GlobeOpenRules.CHIME_FLAG = "globeChime"
GlobeOpenRules.SOUNDS = table.freeze({
	shake = "collarJingle",
	burst = "crateOpen",
	summary = "giftClaim",
}) :: { [string]: string }
-- The chime as an item shows, by rarity, and its pitch (a Legendary rings a little higher).
GlobeOpenRules.ITEM_SOUND = table.freeze({
	Rare = "revealChime",
	Epic = "petReveal",
	Legendary = "petReveal",
}) :: { [string]: string }
GlobeOpenRules.ITEM_PITCH = table.freeze({
	Rare = 1,
	Epic = 1,
	Legendary = 1.12,
}) :: { [string]: number }

local RANK: { [string]: number } = { Rare = 1, Epic = 2, Legendary = 3 }

export type Item = {
	id: string,
	icon: string,
	say: string,
	rarity: string,
	new: boolean,
	shards: number,
}

export type Kind = { text: string, icon: string }

-- What kind of thing an item is, in words and a picture, by its ChristmasRules kind.
GlobeOpenRules.KINDS = table.freeze({
	outfit = table.freeze({ text = "Cat outfit", icon = "Paw" }),
	theme = table.freeze({ text = "Spa look", icon = "TabDecor" }),
	pet = table.freeze({ text = "Pet", icon = "Pets" }),
	face = table.freeze({ text = "Pet accessory", icon = "Pets" }),
	back = table.freeze({ text = "Pet accessory", icon = "Pets" }),
}) :: { [string]: Kind }

-- Short names to show big (BellViewRules.NAMES is what a screen reader says, "Jingle, an Epic pet").
GlobeOpenRules.SHORT = table.freeze({
	Jingle = "Jingle",
}) :: { [string]: string }

-- The kind of item `id`, or nil when ChristmasRules does not know it.
function GlobeOpenRules.kind(id: string): Kind?
	for _, entry in ChristmasRules.ITEMS do
		if entry.id == id then
			return GlobeOpenRules.KINDS[entry.kind]
		end
	end
	return nil
end

-- The name to show big.
function GlobeOpenRules.name(item: Item): string
	return GlobeOpenRules.SHORT[item.id] or item.say
end

-- How many of the five stars a rarity lights (the town gift's scale: Rare 3, Epic 4, Legendary 5).
function GlobeOpenRules.stars(rarity: string): number
	return GiftRevealRules.stars(rarity)
end

-- The best rarity among `items` (the glow's colour while the globe shakes), "Rare" for none.
function GlobeOpenRules.best(items: { Item }): string
	local top = "Rare"
	for _, item in items do
		if (RANK[item.rarity] or 0) > (RANK[top] or 0) then
			top = item.rarity
		end
	end
	return top
end

-- "New!" for an item the player did not have; "+10 shards" for one that turned into shards.
function GlobeOpenRules.status(item: Item): string
	if item.new then
		return "New!"
	end
	return `+{math.max(0, math.floor(item.shards))} shards`
end

-- The shards all of `items` gave.
function GlobeOpenRules.shards(items: { Item }): number
	local total = 0
	for _, item in items do
		if not item.new then
			total += math.max(0, math.floor(item.shards))
		end
	end
	return total
end

-- How many of `items` are new.
function GlobeOpenRules.newCount(items: { Item }): number
	local count = 0
	for _, item in items do
		if item.new then
			count += 1
		end
	end
	return count
end

-- "3 of 10" over an item of a roll of more than one; "" for a single roll.
function GlobeOpenRules.counter(index: number, count: number): string
	if count <= 1 then
		return ""
	end
	return `{index} of {count}`
end

-- Seconds item `item` shows before it moves on by itself.
function GlobeOpenRules.look(item: Item): number
	return if (RANK[item.rarity] or 0) >= RANK.Epic
		then GlobeOpenRules.LOOK_RARE
		else GlobeOpenRules.LOOK
end

-- Whether a roll of `count` items ends on the summary.
function GlobeOpenRules.hasSummary(count: number): boolean
	return count > 1
end

-- The summary grid: columns and rows for `count` items.
function GlobeOpenRules.grid(count: number): (number, number)
	local n = math.clamp(count, 1, GlobeOpenRules.MAX)
	local columns = math.min(n, GlobeOpenRules.SUMMARY_COLUMNS)
	return columns, math.ceil(n / columns)
end

-- The globe's tilt in degrees `t` seconds into the shake: back and forth, growing to SHAKE_MAX.
function GlobeOpenRules.tilt(t: number): number
	local k = math.clamp(t / GlobeOpenRules.SHAKE, 0, 1)
	local grow = 0.25 + 0.75 * k * k
	return GlobeOpenRules.SHAKE_MAX * grow * math.sin(k * GlobeOpenRules.SHAKE_TURNS * math.pi * 2)
end

-- How strong the glow behind the shaking globe is, 0 to 1.
function GlobeOpenRules.glow(t: number): number
	local k = math.clamp(t / GlobeOpenRules.SHAKE, 0, 1)
	return k * k
end

-- The globe's size `t` seconds into the burst: it swells to 1.3 as it fades.
function GlobeOpenRules.burst(t: number): (number, number)
	local k = math.clamp(t / GlobeOpenRules.BURST, 0, 1)
	return 1 + 0.3 * (1 - (1 - k) ^ 2), k
end

-- (globeChime) The cue and pitch as an item of `rarity` shows; the Rare chime for a rarity it does not know.
function GlobeOpenRules.itemSound(rarity: string): (string, number)
	return GlobeOpenRules.ITEM_SOUND[rarity] or GlobeOpenRules.ITEM_SOUND.Rare,
		GlobeOpenRules.ITEM_PITCH[rarity] or 1
end

-- The cleaned items: at most MAX, in the order rolled.
function GlobeOpenRules.clean(items: { Item }): { Item }
	local out = {}
	for _, item in items do
		if #out >= GlobeOpenRules.MAX then
			break
		end
		table.insert(out, item)
	end
	return out
end

return table.freeze(GlobeOpenRules)
