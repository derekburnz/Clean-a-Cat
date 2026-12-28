--!strict
-- CollectionRules: the cosmetics collection bonus (switch collectionBonus, issue 2191). Derek, 2026-12-08: "every
-- skin you own giving luck instead of individual skins actually doing anything. That way we can just make cosmetics
-- just cosmetic, but unlocking a bunch of them gives permanent rewards like in the index."
--
-- With the switch on:
--   * no cosmetic has a buff of its own: the Winter Bells items' buffs (ChristmasRules.buffs) are no longer read,
--     their shop tiles show the collection share instead, and every item keeps its look;
--   * every cosmetic that COUNTS adds PER_ITEM luck (the `rarer` perk: a share of each customer roll moved one
--     rarity up), and owning MILESTONES of them adds a little more, permanently;
--   * the total joins the Cat Index's permanent bonuses inside PerkRules' shared cap, so pets, the Index and the
--     collection together never pass it. Coins and tips stay out, so the economy's guard rails do not move.
-- What counts: cosmetics nobody can pay Robux for. The Winter Bells outfits and spa looks got from bells, a present
-- or shards (bells come only from play; one won on a Robux snow globe roll does not count, issue 2235) and the
-- CatPass FREE track's outfits and looks. The paid track's outfits, looks and gold frames are looks only: luck is
-- never sold (monetization-policy). Jingle is a pet, not a cosmetic, and keeps its pet's tips.
-- The count is read from the save (bellsItems, bellsSource and catPass.items) whatever christmasEvent, catPass or passWear say,
-- so the bonus stays after the event ends and an item bought before this switch counts at once. No save change:
-- milestones are worked out from the count, which never goes down, so nothing needs claiming.
-- The numbers are tuning section 22; change them there and here together. Pure, so
-- tests/specs/CollectionRules.spec.luau covers it.
local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))

local CollectionRules = {}

CollectionRules.FLAG = "collectionBonus"
CollectionRules.PERK = "rarer" -- the PerkRules key the bonus goes to
CollectionRules.PER_ITEM = 0.004 -- +0.4% luck for each cosmetic that counts
-- Permanent extra luck at a number of cosmetics owned, in order.
export type Milestone = { count: number, share: number }
CollectionRules.MILESTONES = table.freeze({
	table.freeze({ count = 3, share = 0.01 }),
	table.freeze({ count = 7, share = 0.01 }),
	table.freeze({ count = 12, share = 0.02 }),
}) :: { Milestone }
-- The most the collection gives by itself; PerkRules.cap still holds the total with pets and the Index.
CollectionRules.CAP = 0.1

-- Player attribute: how many cosmetics count (nil with the switch off). The server sets it; the client works out
-- the shares from it with these rules, for show only.
CollectionRules.COUNT_ATTRIBUTE = "CollectionCount"
CollectionRules.ICON = "Sparkle" -- the luck picture (BellViewRules.BUFF_ICON.rarer)

-- The CatPass items that count, by Pass.items key ("outfit:BowTie"): the outfits and looks on any season's free
-- track. Worked out from the tracks, so a retheme of the free track counts by itself.
-- (petAccessories, issue 2995) a Winter Bells face or back accessory counts too: earned with bells, like an outfit.
local KINDS: { [string]: boolean } = { outfit = true, theme = true, face = true, back = true }
local passFree: { [string]: boolean } = {}
for _, season in CatPassRules.SEASONS do
	for _, reward in CatPassRules.rewards(season, CatPassRules.FREE, false, false) do
		if KINDS[reward.kind] and reward.item then
			passFree[CatPassRules.itemKey(reward)] = true
		end
	end
end
CollectionRules.PASS_FREE = table.freeze(passFree) :: { [string]: boolean }

-- Whether Winter Bells item `id` is a cosmetic that counts: an outfit or spa look, not the pet.
function CollectionRules.bellCounts(id: string): boolean
	local entry = ChristmasRules.itemOf(id)
	return entry ~= nil and KINDS[entry.kind] == true
end

-- How many cosmetics that count the save holds: `bellsItems`, `catPass` and `bellsSource` as the save keeps them (any
-- shape). (issue 2235) A Winter Bells item whose source is "robux" (a Robux snow globe roll) does not count, so the
-- luck can never be bought; a missing source counts as bells.
function CollectionRules.count(bellsItems: unknown, catPass: unknown, bellsSource: unknown?): number
	local n = 0
	local owned = ChristmasRules.cleanOwned(bellsItems)
	for _, id in ChristmasRules.earnedOwned(owned, ChristmasRules.cleanSources(bellsSource)) do
		if CollectionRules.bellCounts(id) then
			n += 1
		end
	end
	-- (cosmeticCrates, issue 4743) the big star won from a Cosmetic Crate is in the same list, but no event item
	if type(bellsItems) == "table" and table.find(bellsItems :: { any }, AdventRules.STAR) then
		n += 1
	end
	if catPass ~= nil then
		for key in CatPassRules.clean(catPass).items do
			if CollectionRules.PASS_FREE[key] then
				n += 1
			end
		end
	end
	return n
end

local function whole(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 then
		return 0
	end
	return math.floor(math.min(raw, 1000))
end

-- The luck `count` cosmetics give: PER_ITEM each plus every milestone reached, at most CAP.
function CollectionRules.share(count: unknown): number
	local n = whole(count)
	local total = n * CollectionRules.PER_ITEM
	for _, step in CollectionRules.MILESTONES do
		if n >= step.count then
			total += step.share
		end
	end
	return math.min(total, CollectionRules.CAP)
end

-- The bonus as perks for PerkRules.total's `more`: only `rarer`.
function CollectionRules.perks(count: unknown): PerkRules.Perks
	local out = PerkRules.none()
	out.rarer = CollectionRules.share(count)
	return out
end

-- The next milestone not yet reached, or nil once every one is.
function CollectionRules.nextMilestone(count: unknown): Milestone?
	local n = whole(count)
	for _, step in CollectionRules.MILESTONES do
		if n < step.count then
			return step
		end
	end
	return nil
end

-- "+2.4%": a share as its line writes it, to one decimal place when not whole.
function CollectionRules.percent(share: number): string
	local tenths = math.floor(share * 1000 + 0.5)
	if tenths % 10 == 0 then
		return `+{tenths // 10}%`
	end
	return `+{tenths / 10}%`
end

-- What the top of a cosmetics screen shows: the luck now, the count, and the next milestone's count and share.
export type Header = {
	icon: string,
	now: string, -- "+2.4%"
	count: number,
	next: number?, -- the count of the next milestone, nil once all are reached
	nextText: string?, -- its extra luck, "+1%"
	each: string, -- what one more cosmetic adds, "+0.4%"
	say: string, -- for a screen reader
}

function CollectionRules.header(count: unknown): Header
	local n = whole(count)
	local now = CollectionRules.percent(CollectionRules.share(n))
	local step = CollectionRules.nextMilestone(n)
	local each = CollectionRules.percent(CollectionRules.PER_ITEM)
	local say = `{n} looks owned, {now} rare cats. Every look adds {each}`
	if step then
		say ..= `, and {step.count} looks add {CollectionRules.percent(step.share)} more`
	end
	return {
		icon = CollectionRules.ICON,
		now = now,
		count = n,
		next = if step then step.count else nil,
		nextText = if step then CollectionRules.percent(step.share) else nil,
		each = each,
		say = say,
	}
end

return table.freeze(CollectionRules)
