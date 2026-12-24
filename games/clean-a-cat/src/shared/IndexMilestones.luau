--!strict
-- IndexMilestones: rewards along the Cat Index, with permanent bonuses (switch indexMilestones, issues 1505 and 1506).
-- Derek, 2026-12-02: "for cat index give permanent bonuses to things on top of rewards for hitting milestones not
-- just some low amoutn of money when completing all also make it and overall index and per section ... obviously
-- change reward milestones when adding more cats".
--
-- A milestone is a share of the cats in its group, rounded up, worked out from the roster in play (`Roster`, from
-- CatRules.roster()), never a fixed number, so adding cats moves it:
--   each rarity tab   half way (coins or a Cute crate) and all washed (a permanent bonus)
--   the whole Index   a third, two thirds, five sixths and all
--   the Special page  half and all of the special visitors' cats, with the switch indexSpecial on (issue 1743)
-- The player claims a reached milestone with a tap; nothing pays by itself. A claim is a key in save.indexClaims
-- ("Common.half", "Index.all") and is kept for good: a milestone pays once per save, and a bonus already claimed
-- stays even when new cats push the count back under it. The permanent bonuses are the pets' perk kinds
-- (PerkRules) and share their caps. Special visitors' cats have their own page and never count.
-- With the switch on, the old 100 coins for a full Index (IndexRules.BONUS_COINS) is no longer paid: the "all"
-- milestone replaces it. A save that already had the 100 keeps it and still gets every new reward.
-- The numbers are Design-Agent's (issue 1505; tuning section 16, rows index.tab.half, index.tab.all, index.total);
-- change them there and here together. Pure, so tests/specs/IndexMilestones.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))

local IndexMilestones = {}

IndexMilestones.FLAG = "indexMilestones"
IndexMilestones.REMOTE = "RequestClaimIndex"
IndexMilestones.CRATE_KIND = "good" -- the earned Cute crate, its chances shown as every crate's are
IndexMilestones.WHOLE = "Index" -- the group name of the whole Index's milestones

-- Switch indexSpecial (issue 1743, Derek 2026-12-04: "special has no milestone for index fix that and make the rewards
-- good"; Design-Agent's spec on the issue). With it on (and special visitors on):
--   * the Special page has two steps of its own, half and all of the special visitors' cats, paying coins and Cute
--     crates. No permanent bonus: special visitors come by luck;
--   * the coin steps elsewhere pay more (`moreCoins`); the permanent bonuses do not change.
-- Steps are worked out from the cats already washed and claims are kept by key, so a step a player already passed
-- shows as ready to claim, and a step claimed before the switch keeps what it paid. No save shape change.
IndexMilestones.SPECIAL_FLAG = "indexSpecial"
IndexMilestones.VISITORS_FLAG = "specialVisitors" -- SpecialRules.FLAG: no special cats come without it
IndexMilestones.SPECIAL = CatRules.SPECIAL -- the group name of the Special page's milestones

-- Whether indexSpecial is in play: `special` when given (a test, or a caller that read it), the switches otherwise.
function IndexMilestones.specialOn(special: boolean?): boolean
	if special ~= nil then
		return special
	end
	return LiveFlags.isOn(IndexMilestones.SPECIAL_FLAG)
		and LiveFlags.isOn(IndexMilestones.VISITORS_FLAG)
end

export type Reward = {
	coins: number?,
	crates: number?, -- Cute crates
	perk: string?, -- a permanent bonus: one of "tips" or PerkRules.EXTRA
	share: number?, -- how much of it (0.05 is +5%)
	-- (switch bigSteps, issue 1594; tuning section 17, rows index.tab.all and index.total) how much with the switch
	-- on: every permanent bonus is a ten. Read through shareOf, never by itself.
	bigShare: number?,
	-- (switch indexSpecial, issue 1743) the coins with the switch on. list() hands out a reward whose `coins` is
	-- already this, so every reader of `coins` pays and shows the right amount.
	moreCoins: number?,
}

export type Step = {
	step: string, -- the second half of the key
	share: number, -- of the group's cats, rounded up
	count: number?, -- (indexEarly) a fixed number of cats in place of the share
	reward: Reward,
}

local function reward(value: Reward): Reward
	return table.freeze(value) :: Reward
end

local function step(name: string, share: number, value: Reward): Step
	return table.freeze({ step = name, share = share, reward = reward(value) }) :: Step
end

-- Each rarity tab: half way, then all washed.
IndexMilestones.TABS = table.freeze({
	Common = table.freeze({
		step("half", 1 / 2, { coins = 300, moreCoins = 500 }),
		step("all", 1, { perk = "patience", share = 0.05, bigShare = 0.1 }),
	}),
	Uncommon = table.freeze({
		step("half", 1 / 2, { coins = 600, moreCoins = 1000 }),
		step("all", 1, { perk = "speed", share = 0.05, bigShare = 0.1 }),
	}),
	Rare = table.freeze({
		step("half", 1 / 2, { crates = 1 }),
		step("all", 1, { perk = "rarer", share = 0.03, bigShare = 0.1 }),
	}),
	Epic = table.freeze({
		step("half", 1 / 2, { coins = 1500, moreCoins = 3000 }),
		step("all", 1, { perk = "helperSpeed", share = 0.05, bigShare = 0.1 }),
	}),
	Legendary = table.freeze({
		step("half", 1 / 2, { crates = 1 }),
		step("all", 1, { perk = "tips", share = 0.05, bigShare = 0.1 }),
	}),
}) :: { [string]: { Step } }

-- Switch indexEarly (issue 4182; Derek 2026-12-23: "put index rewards to claim much earlier along track so people do
-- them", and "their might not be any index reward to claim so make index rewards earlier easier"). The first reward
-- was half of the Common cats or a third of the whole Index, so nothing could be claimed in a player's first minutes.
-- With the switch on two small steps come first, each a fixed number of cats, not a share:
--   the whole Index   EARLY_TOTAL.count cat washed: every player has it after their first customer
--   the Common tab    EARLY_TAB.count different Common cats washed
-- GuideRules brings the goal "Claim a Cat Index reward" forward behind the same switch. The keys are known whatever
-- the switch says, so a claim made with it on is kept when it goes off (and never paid twice).
IndexMilestones.EARLY_FLAG = "indexEarly"
IndexMilestones.EARLY_GROUP = "Common"
IndexMilestones.EARLY_TOTAL = table.freeze({
	step = "start",
	share = 0,
	count = 1,
	reward = reward({ coins = 50 }),
}) :: Step
IndexMilestones.EARLY_TAB = table.freeze({
	step = "start",
	share = 0,
	count = 3,
	reward = reward({ coins = 100 }),
}) :: Step

-- The whole Index.
IndexMilestones.TOTAL = table.freeze({
	step("third", 1 / 3, { coins = 1000, moreCoins = 2000 }),
	step("twoThirds", 2 / 3, { coins = 2000, moreCoins = 4000, crates = 1 }),
	step("most", 5 / 6, { perk = "tips", share = 0.05, bigShare = 0.1 }),
	step(
		"all",
		1,
		{ coins = 5000, moreCoins = 10000, perk = "rarer", share = 0.05, bigShare = 0.1 }
	),
}) :: { Step }

-- (indexSpecial) The Special page: half and all of the special visitors' cats.
IndexMilestones.SPECIAL_STEPS = table.freeze({
	step("half", 1 / 2, { coins = 2000, crates = 1 }),
	step("all", 1, { coins = 10000, crates = 2 }),
}) :: { Step }

-- A step's reward as indexSpecial makes it: the same reward with `moreCoins` for its coins when `special`.
local MORE: { [Reward]: Reward } = {}
local function rewardOf(value: Reward, special: boolean): Reward
	if not special or value.moreCoins == nil then
		return value
	end
	local more = MORE[value]
	if more == nil then
		local copy = table.clone(value)
		copy.coins = value.moreCoins
		more = table.freeze(copy) :: Reward
		MORE[value] = more
	end
	return more
end

-- How much of its perk `value` gives, as the switch bigSteps makes it (`big` is for tests); nil with no perk.
function IndexMilestones.shareOf(value: Reward, big: boolean?): number?
	if value.perk == nil or value.share == nil then
		return nil
	end
	if CrateRules.bigOn(big) and value.bigShare ~= nil then
		return value.bigShare
	end
	return value.share
end

export type Roster = { [string]: { string } } -- CatRules.roster(): the cats by rarity

export type Milestone = {
	key: string, -- "<group>.<step>", the save's claim key
	group: string, -- a rarity, or WHOLE
	need: number, -- cats of the group to wash
	of: number, -- cats in the group
	reward: Reward,
}

-- Cats to wash for `share` of a group of `count`: rounded up, at least 1, never more than the group.
function IndexMilestones.need(share: number, count: number): number
	return math.clamp(math.ceil(share * count - 1e-9), 1, math.max(count, 1))
end

local function all(roster: Roster): { string }
	local cats: { string } = {}
	for _, rarity in CatRules.RARITIES do
		local names: { string } = roster[rarity] or {}
		for _, name in names do
			table.insert(cats, name)
		end
	end
	return cats
end

-- Every milestone of `roster`, the tabs in rarity order and then the whole Index. A rarity with no cat has none.
-- With indexSpecial (`special`, else the switches) the coin steps pay more and the Special page's steps come after
-- the tabs. With indexEarly (`early`, else the switch) the Common tab opens with EARLY_STEP.
function IndexMilestones.list(roster: Roster, special: boolean?, early: boolean?): { Milestone }
	local more = IndexMilestones.specialOn(special)
	local isEarly = if early == nil then LiveFlags.isOn(IndexMilestones.EARLY_FLAG) else early
	local out: { Milestone } = {}
	for _, rarity in CatRules.RARITIES do
		local names: { string } = roster[rarity] or {}
		local steps: { Step } = IndexMilestones.TABS[rarity] or {}
		if #names > 0 then
			if isEarly and rarity == IndexMilestones.EARLY_GROUP then
				local first = IndexMilestones.EARLY_TAB
				table.insert(out, {
					key = `{rarity}.{first.step}`,
					group = rarity,
					need = math.min(first.count or 1, #names),
					of = #names,
					reward = first.reward,
				})
			end
			for _, one in steps do
				table.insert(out, {
					key = `{rarity}.{one.step}`,
					group = rarity,
					need = IndexMilestones.need(one.share, #names),
					of = #names,
					reward = rewardOf(one.reward, more),
				})
			end
		end
	end
	local visitors = CatRules.specialCats()
	if more and #visitors > 0 then
		for _, one in IndexMilestones.SPECIAL_STEPS do
			table.insert(out, {
				key = `{IndexMilestones.SPECIAL}.{one.step}`,
				group = IndexMilestones.SPECIAL,
				need = IndexMilestones.need(one.share, #visitors),
				of = #visitors,
				reward = one.reward,
			})
		end
	end
	local total = #all(roster)
	if total > 0 then
		if isEarly then
			local first = IndexMilestones.EARLY_TOTAL
			table.insert(out, {
				key = `{IndexMilestones.WHOLE}.{first.step}`,
				group = IndexMilestones.WHOLE,
				need = math.min(first.count or 1, total),
				of = total,
				reward = first.reward,
			})
		end
		for _, one in IndexMilestones.TOTAL do
			table.insert(out, {
				key = `{IndexMilestones.WHOLE}.{one.step}`,
				group = IndexMilestones.WHOLE,
				need = IndexMilestones.need(one.share, total),
				of = total,
				reward = rewardOf(one.reward, more),
			})
		end
	end
	return out
end

-- Every key a claim can have, whatever the roster: the save's claims are checked against these.
local KEYS: { [string]: Reward } = {}
for rarity, steps in IndexMilestones.TABS do
	for _, one in steps do
		KEYS[`{rarity}.{one.step}`] = one.reward
	end
end
for _, one in IndexMilestones.TOTAL do
	KEYS[`{IndexMilestones.WHOLE}.{one.step}`] = one.reward
end
KEYS[`{IndexMilestones.EARLY_GROUP}.{IndexMilestones.EARLY_TAB.step}`] =
	IndexMilestones.EARLY_TAB.reward
KEYS[`{IndexMilestones.WHOLE}.{IndexMilestones.EARLY_TOTAL.step}`] =
	IndexMilestones.EARLY_TOTAL.reward
-- the Special page's keys are known whatever the switch says, so a claim made with it on is kept when it goes off
for _, one in IndexMilestones.SPECIAL_STEPS do
	KEYS[`{IndexMilestones.SPECIAL}.{one.step}`] = one.reward
end

function IndexMilestones.isKey(key: unknown): boolean
	return type(key) == "string" and KEYS[key] ~= nil
end

-- The save's claims that are real: a known key set to true. A damaged save can hold anything.
function IndexMilestones.clean(raw: unknown): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, value in raw :: { [unknown]: unknown } do
		if value == true and IndexMilestones.isKey(key) then
			out[key :: string] = true
		end
	end
	return out
end

-- (switch saveKeep) Is `value`, found in the save's claims under `key`, a claim of a milestone this server does not
-- have (a newer server's)? clean leaves it out; IndexService keeps it in the save.
function IndexMilestones.isStranger(key: string, value: unknown): boolean
	return value == true and KEYS[key] == nil
end

-- How many cats of `group` (a rarity, SPECIAL or WHOLE) carry the Washed stamp, and how many the group has.
function IndexMilestones.have(
	index: { [string]: IndexRules.Entry },
	roster: Roster,
	group: string
): (number, number)
	local cats: { string } = if group == IndexMilestones.WHOLE
		then all(roster)
		elseif group == IndexMilestones.SPECIAL then CatRules.specialCats()
		else roster[group] or {}
	return IndexRules.washedCount(index, cats), #cats
end

-- Milestone `key` of `roster`, or nil for a key that is none (or a rarity with no cat).
function IndexMilestones.find(
	roster: Roster,
	key: unknown,
	special: boolean?,
	early: boolean?
): Milestone?
	if not IndexMilestones.isKey(key) then
		return nil
	end
	for _, milestone in IndexMilestones.list(roster, special, early) do
		if milestone.key == key then
			return milestone
		end
	end
	return nil
end

-- Can `key` be claimed now? Reached on the stamps and not claimed before. Returns the milestone when it can.
function IndexMilestones.claimable(
	index: { [string]: IndexRules.Entry },
	claims: { [string]: boolean },
	roster: Roster,
	key: unknown,
	special: boolean?,
	early: boolean?
): Milestone?
	local milestone = IndexMilestones.find(roster, key, special, early)
	if milestone == nil or claims[milestone.key] then
		return nil
	end
	local have = IndexMilestones.have(index, roster, milestone.group)
	return if have >= milestone.need then milestone else nil
end

-- Claims `key`: marks it in `claims` and returns its reward, or nil (and nothing changes) when it cannot be claimed.
-- The caller pays the coins and crates; a perk needs nothing more, the claim is its record.
function IndexMilestones.claim(
	index: { [string]: IndexRules.Entry },
	claims: { [string]: boolean },
	roster: Roster,
	key: unknown,
	special: boolean?,
	early: boolean?
): Reward?
	local milestone = IndexMilestones.claimable(index, claims, roster, key, special, early)
	if milestone == nil then
		return nil
	end
	claims[milestone.key] = true
	return milestone.reward
end

-- The permanent bonuses of the claimed milestones, added up (uncapped: PerkRules.total caps them with the pets').
-- Read from the claims alone, so a bonus stays when new cats arrive.
function IndexMilestones.bonuses(claims: { [string]: boolean }, big: boolean?): PerkRules.Perks
	local out = PerkRules.none()
	local into = out :: any
	for key, got in claims do
		local value = KEYS[key]
		local share = if got == true and value then IndexMilestones.shareOf(value, big) else nil
		if value and value.perk and share then
			into[value.perk] += share
		end
	end
	return out
end

local function grouped(amount: number): string
	local text = tostring(math.floor(amount))
	local out = text
	while true do
		local swapped, count = string.gsub(out, "^(%d+)(%d%d%d)", "%1,%2")
		out = swapped
		if count == 0 then
			break
		end
	end
	return out
end

-- A reward in words: "300 coins", "a Cute crate", "+5% patience", "a Cute crate and 2,000 coins",
-- "+5% rare cats and 5,000 coins". `crateName` is the crate's name as the game says it (CrateRules.goodName()).
function IndexMilestones.rewardText(value: Reward, crateName: string, big: boolean?): string
	local parts: { string } = {}
	local share = IndexMilestones.shareOf(value, big)
	if value.perk and share then
		local percent = math.floor(share * 1000 + 0.5) / 10
		table.insert(parts, `+{percent}% {PerkRules.SAY[value.perk] or value.perk}`)
	end
	if value.crates and value.crates > 0 then
		table.insert(
			parts,
			if value.crates == 1 then `a {crateName}` else `{value.crates} {crateName}s`
		)
	end
	if value.coins and value.coins > 0 then
		table.insert(parts, `{grouped(value.coins)} coins`)
	end
	return table.concat(parts, " and ")
end

export type Row = {
	key: string,
	group: string,
	need: number,
	of: number,
	have: number,
	reached: boolean,
	claimed: boolean,
	permanent: boolean, -- the reward is a bonus for good
	text: string, -- the reward in words
	coins: number?, -- the reward's coins, for its picture
	crates: number?, -- and its crates
}

-- Every milestone as the window draws it: where the player stands, whether it can be claimed, the reward in words.
function IndexMilestones.rows(
	index: { [string]: IndexRules.Entry },
	claims: { [string]: boolean },
	roster: Roster,
	crateName: string,
	special: boolean?
): { Row }
	local out: { Row } = {}
	for _, milestone in IndexMilestones.list(roster, special) do
		local have = IndexMilestones.have(index, roster, milestone.group)
		table.insert(out, {
			key = milestone.key,
			group = milestone.group,
			need = milestone.need,
			of = milestone.of,
			have = math.min(have, milestone.of),
			reached = have >= milestone.need,
			claimed = claims[milestone.key] == true,
			permanent = milestone.reward.perk ~= nil,
			text = IndexMilestones.rewardText(milestone.reward, crateName),
			coins = milestone.reward.coins,
			crates = milestone.reward.crates,
		})
	end
	return out
end

-- Switch indexNext (issue 1742, Derek 2026-12-04: "it should still show progress numbers and claim beside it ... if an
-- entire index section is finished show like 10/10 don't just make the banner dissapear", and "no need to have all
-- rewards listed just show the next milestone"): the strip is one banner for the page's group, with the next step.
IndexMilestones.NEXT_FLAG = "indexNext"

export type Banner = {
	row: Row?, -- the next step not yet claimed, or nil when the group is complete
	have: number,
	need: number, -- the next step's count, or the group's size when complete
	ready: boolean, -- the next step is reached: Claim shows beside the numbers
	complete: boolean, -- every step of the group is claimed
}

-- The one banner for `group`, or nil when the group has no steps. Rows come in the order rows() gives them.
function IndexMilestones.banner(rows: { Row }, group: string): Banner?
	local last: Row? = nil
	for _, row in rows do
		if row.group == group then
			if not row.claimed then
				return {
					row = row,
					have = math.min(row.have, row.need),
					need = row.need,
					ready = row.reached,
					complete = false,
				}
			end
			last = row
		end
	end
	if last == nil then
		return nil
	end
	return { row = nil, have = last.of, need = last.of, ready = false, complete = true }
end

-- The next whole Index milestone not yet claimed (for the header bar), or nil when all are.
function IndexMilestones.nextTotal(rows: { Row }): Row?
	for _, row in rows do
		if row.group == IndexMilestones.WHOLE and not row.claimed then
			return row
		end
	end
	return nil
end

-- The claimed permanent bonuses, one a line, for the "Index bonuses" line: { "+10% tips", "+8% rare cats" }.
function IndexMilestones.bonusLines(claims: { [string]: boolean }, big: boolean?): { string }
	local bonuses = IndexMilestones.bonuses(claims, big) :: any
	local out: { string } = {}
	local kinds: { string } = { "tips" }
	for _, perk in PerkRules.EXTRA do
		table.insert(kinds, perk)
	end
	for _, perk in kinds do
		if bonuses[perk] > 0 then
			local percent = math.floor(bonuses[perk] * 1000 + 0.5) / 10
			table.insert(out, `+{percent}% {PerkRules.SAY[perk]}`)
		end
	end
	return out
end

return table.freeze(IndexMilestones)
