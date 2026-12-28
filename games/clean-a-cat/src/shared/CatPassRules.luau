--!strict
-- CatPassRules: the CatPass (switch catPass, issue 1883; Design-Agent's spec docs/design/clean-a-cat/features/
-- catpass.md; Derek, 2026-12-06: "make a CatPass (kinda like a battlepass from other games) and have it give good
-- rewards ... have a paid track and a free track"). Quests, Next goals and hand washes give paw points, 100 points
-- fill a level, and each of the 30 levels gives a reward the player can see:
--   * points have a limit for each day and week (POINTS), so nobody has to grind, and a missed day locks nothing;
--   * the free track is everyone's; the paid track (switch catPassPaid, one developer product a season) adds one
--     more fixed reward on every level. Nothing on the paid track is random;
--   * buying the paid track late gives every paid reward already reached, at once (buy);
--   * when a season ends, every reward earned and not claimed is given by itself (roll);
--   * no level is ever sold.
-- The save keeps it all in save.catPass (Pass). Pure, so tests/specs/CatPassRules.spec.luau covers it;
-- CatPassService counts, pays and takes the claims.
local Workspace = game:GetService("Workspace")

local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local FinishRules = require(script.Parent:WaitForChild("FinishRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local CatPassRules = {}

CatPassRules.FLAG = "catPass"
CatPassRules.PAID_FLAG = "catPassPaid"
CatPassRules.CLAIM_REMOTE = "RequestCatPassClaim" -- client to server: track ("free" or "paid"), level
CatPassRules.BUY_REMOTE = "RequestCatPassBuy" -- client to server: no arguments; the server prompts the product
CatPassRules.STATE_REMOTE = "CatPass" -- server to client: the State below, or nil while there is no season
CatPassRules.WAITING_ATTRIBUTE = "CatPassWaiting" -- Player attribute: how many rewards wait for a Claim (nil for 0)

CatPassRules.LEVELS = 30
CatPassRules.LEVEL_POINTS = 100
CatPassRules.MAX_POINTS = CatPassRules.LEVELS * CatPassRules.LEVEL_POINTS

CatPassRules.FREE = "free"
CatPassRules.PAID = "paid"

export type Source = {
	points: number,
	limit: number, -- how many count in one day (or one week when `weekly`)
	weekly: boolean,
}

-- What gives points (the spec's table). A full day is 160 points, a week of weekly quests up to 300.
CatPassRules.POINTS = table.freeze({
	daily = table.freeze({ points = 30, limit = 3, weekly = false }), -- a daily quest done
	goal = table.freeze({ points = 10, limit = 3, weekly = false }), -- a Next goal paid
	wash = table.freeze({ points = 2, limit = 20, weekly = false }), -- a cat washed by hand
	weekly = table.freeze({ points = 60, limit = 5, weekly = true }), -- a weekly quest done
	-- (switch achievements, issue 2184) an achievement tier claimed: one a day counts, so the pass's pace barely moves
	achieve = table.freeze({ points = 20, limit = 1, weekly = false }),
}) :: { [string]: Source }

-- (switch catPassFast, issue 3421; Derek, 2026-12-16: an hour of play barely missed level 2, he wants 3 to 5 levels
-- an hour) a cat washed by hand gives 6 paws (was 2) and 60 a day count (was 20): about 60 washes an hour fill 3 to
-- 4 levels, and quests and goals add one more. A full day is 480 paws, so the 30 levels take about 7 days of play of
-- the season's 31. Quests, goals and achievements keep their numbers.
CatPassRules.FAST_FLAG = "catPassFast"
-- (switch passQuiet, issue 3906; Derek, 2026-12-22: "catpass new level pop up not needed just adds bloat") a filled
-- level shows no card; the red "!" on the CatPass button says a reward waits.
CatPassRules.QUIET_FLAG = "passQuiet"
CatPassRules.FAST_WASH = table.freeze({ points = 6, limit = 60, weekly = false }) :: Source

function CatPassRules.source(key: string, fast: boolean?): Source?
	if fast and key == "wash" then
		return CatPassRules.FAST_WASH
	end
	return CatPassRules.POINTS[key]
end

-- An outfit, an accessory or a spa look a season gives: its PassWearRules kind, its id and its words.
export type Look = { kind: string, item: string, text: string }

export type Season = {
	number: number,
	startsAt: number, -- os.time(), UTC
	endsAt: number,
	pet: string, -- the season's pet (CrateRules.GIFT_PETS), level 30
	product: string, -- the paid track's key in shared/Products
	-- the season's own looks, lowest level first (FREE_LOOKS, PAID_LOOKS and PAID_EARLY_LOOKS say which levels). No look
	-- is ever in two seasons: an owner who got one again would get nothing for that level.
	free: { Look },
	paid: { Look },
	event: boolean, -- the Winter Bells tracks (christmas) may stand over this season's
}

local DAY = 86400

-- Every season, oldest first. One table for the server and the client, so both agree on the dates.
-- Season 1 starts at 2026-12-07 00:00 UTC so it runs on dev before launch, and ends at 2027-01-07 00:00 UTC: four
-- weeks from the planned launch day (2026-12-10). A season with none after it ends the pass until one is added.
-- Season 2, Starry Nights (issues 4769 and 4803), starts that same second, Jan 6 at 7 PM Eastern, for four weeks.
-- A season stays in this list for good: a save that comes back late is paid from it (roll). A server on a build that
-- does not know the season running wipes a save's points and paid track in it, so a new one is on live days before it
-- starts, and the build is never taken back to one without it.
local SEASON_TWO = 1796601600 + 31 * DAY
CatPassRules.SEASONS = table.freeze({
	table.freeze({
		number = 1,
		startsAt = 1796601600,
		endsAt = SEASON_TWO,
		pet = "Pompom",
		product = "CatPass1",
		free = table.freeze({
			{ kind = "outfit", item = "BowTie", text = "Bow tie" },
			{ kind = "theme", item = "Mint", text = "Mint walls" },
			{ kind = "outfit", item = "SailorHat", text = "Sailor hat" },
			{ kind = "outfit", item = "Crown", text = "Crown" },
		}) :: { Look },
		paid = table.freeze({
			{ kind = "outfit", item = "FlowerCrown", text = "Flower crown" },
			{ kind = "theme", item = "Peach", text = "Peach walls" },
			{ kind = "outfit", item = "Scarf", text = "Scarf" },
			{ kind = "theme", item = "Lilac", text = "Lilac walls" },
			{ kind = "outfit", item = "TopHat", text = "Top hat" },
		}) :: { Look },
		event = true,
	}),
	table.freeze({
		number = 2,
		startsAt = SEASON_TWO,
		endsAt = SEASON_TWO + 28 * DAY,
		pet = "Snooze",
		product = "CatPass2",
		free = table.freeze({
			{ kind = "outfit", item = "MoonCollar", text = "Moon collar" },
			{ kind = "theme", item = "Moonbeam", text = "Moonbeam walls" },
			{ kind = "outfit", item = "NightCap", text = "Night cap" },
			{ kind = "outfit", item = "ShootingStar", text = "Shooting star" },
		}) :: { Look },
		paid = table.freeze({
			{ kind = "back", item = "RainbowCloud", text = "Rainbow cloud" },
			{ kind = "theme", item = "Rainbow", text = "Rainbow walls" },
			{ kind = "face", item = "StarShades", text = "Star shades" },
			{ kind = "theme", item = "StarryNight", text = "Starry night walls" },
			{ kind = "outfit", item = "StargazerHat", text = "Stargazer hat" },
		}) :: { Look },
		event = false,
	}),
}) :: { Season }

-- The clock the seasons run on: the server's time on both sides (a player's own device can be hours out), moved by the
-- dev and Studio test shift (ChristmasRules.SHIFT_ATTRIBUTE, never on live), so the change of season can be tried.
function CatPassRules.now(): number
	local ok, at = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return ChristmasRules.clock(if ok and type(at) == "number" then math.floor(at) else os.time())
end

-- The season running at `now`, or nil between seasons.
function CatPassRules.seasonAt(now: number): Season?
	for _, season in CatPassRules.SEASONS do
		if now >= season.startsAt and now < season.endsAt then
			return season
		end
	end
	return nil
end

-- Seconds from `now` to the next moment a season starts or ends, or nil with none left: a screen drawn before it asks
-- for one more look then, so an open game follows the season too (issue 4804).
function CatPassRules.untilChange(now: number): number?
	local soonest: number? = nil
	for _, season in CatPassRules.SEASONS do
		for _, at in { season.startsAt, season.endsAt } do
			if at > now and (soonest == nil or at < soonest) then
				soonest = at
			end
		end
	end
	return if soonest then soonest - now else nil
end

function CatPassRules.season(number: number): Season?
	for _, season in CatPassRules.SEASONS do
		if season.number == number then
			return season
		end
	end
	return nil
end

-- The season that gives look or pet `item`, or nil for one no season gives.
local fromSeason: { [string]: Season } = {}
for _, season in CatPassRules.SEASONS do
	fromSeason[season.pet] = season
	for _, list in { season.free, season.paid } do
		for _, look in list do
			assert(
				fromSeason[look.item] == nil,
				`CatPassRules: {look.item} is in two places of the seasons`
			)
			fromSeason[look.item] = season
		end
	end
end
function CatPassRules.seasonOf(item: string): Season?
	return fromSeason[item]
end

-- Whether a list of things to get (the Index, the Looks window, the pass's outfits page) names `item` for a player who
-- does not own it: anything no season gives, and a season's look or pet only while that season runs. Before it, the
-- next season stays a surprise; after it, nobody can get it any more. The first season had nothing to keep quiet
-- before it, so its looks have no early edge (the screen gate's fixed date is a month before it).
function CatPassRules.listed(item: string, now: number?): boolean
	local season = fromSeason[item]
	if season == nil then
		return true
	end
	local at = now or CatPassRules.now()
	return (season.number == 1 or at >= season.startsAt) and at < season.endsAt
end

-- Whole days left of `season` at `now`, the last day counting as 1; 0 when it is over. A plain number for the
-- window's calendar picture: no clock.
function CatPassRules.daysLeft(season: Season, now: number): number
	return math.max(0, math.ceil((season.endsAt - now) / DAY))
end

-- What one level gives on one track.
export type Reward = {
	-- "coins", "supply", "crate", "credit", "boost", "outfit", "face", "back", "theme", "pet", "frame", "bells", "roll" or "cosmetic"
	kind: string,
	coins: number?,
	item: string?, -- a SupplyRules item, an outfit, accessory or theme key, the pet's kind
	count: number?, -- uses of a supply, crates, credits; 1 when nil
	crate: string?, -- a CrateRules kind
	tier: number?, -- a Finish now tier (FinishRules.TIERS)
	star: number?, -- the pet's star, 1 when nil
	seconds: number?, -- (noSkipRewards) a "boost": seconds of play of 2x coins from washes
	worth: number?, -- coins paid instead when the reward's feature is switched off
	text: string, -- the reward's words
	icon: string, -- a UI Icons key
	also: Reward?, -- a second reward on the same level (the paid track's level 30)
	-- (switch passChristmas, issue 2207) the Christmas Pass's own rewards:
	event: boolean?, -- an outfit or theme that is a Winter Bells item (ChristmasRules.ITEMS), kept in save.bellsItems
	paid: boolean?, -- set by roll on a paid-track reward owed at season end, so its coins are logged as Robux (issue 2257)
	source: string?, -- for an event item, its ChristmasRules source: "pass" on the free track, "robux" on the paid one
	kept: boolean?, -- (bellsGone, issue 4744) an event item the level gives with no last day, the event being gone
	instead: Reward?, -- given in its place when it cannot be given: the event item is owned already, or the event ended
}

local function made(reward: Reward): Reward
	return table.freeze(reward) :: any
end

local function coins(amount: number): Reward
	return made({ kind = "coins", coins = amount, text = `{amount} coins`, icon = "Coins" })
end

local function supply(item: string, name: string, worth: number, icon: string): Reward
	return made({
		kind = "supply",
		item = item,
		count = 5,
		worth = worth * 5,
		text = `5 {name}`,
		icon = icon,
	})
end

local function crate(kind: string, name: string): Reward
	return made({ kind = "crate", crate = kind, count = 1, text = name, icon = "Crate" })
end

local CREDIT_WORDS = table.freeze({ "2 min", "1 h", "4 h", "12 h", "any" }) :: { string }

local function credit(tier: number, count: number): Reward
	return made({
		kind = "credit",
		tier = tier,
		count = count,
		worth = (FinishRules.CREDIT_WORTH[tier] or 0) * count,
		text = if count > 1
			then `{count} Finish now ({CREDIT_WORDS[tier]})`
			else `Finish now ({CREDIT_WORDS[tier]})`,
		icon = "Finish", -- (issue 2464) its own picture: a build site with a gold fast-forward badge
	})
end

-- (switch noSkipRewards, issue 4736) `minutes` of play of 2x coins from washes, the check in card's Lucky Hour
-- (CheckinService.boost): added to any still running, and the HUD's 2x clock shows it. It takes the place of the saved
-- Finish nows. `worth`, the coins paid while that boost is switched off, is more than those skips were worth. The words
-- start with the minutes, so Claim all adds them up (ClaimAllRules.merged).
CatPassRules.BOOST_WORTH = 40 -- coins a minute
local function boost(minutes: number): Reward
	return made({
		kind = "boost",
		seconds = minutes * 60,
		worth = minutes * CatPassRules.BOOST_WORTH,
		text = `{minutes} min of 2x coins`,
		icon = "ShopCoins2x",
	})
end

local function own(kind: string, item: string, text: string, icon: string): Reward
	return made({ kind = kind, item = item, text = text, icon = icon })
end

-- The levels a season's own looks stand on, in the order of its `free` and `paid` lists.
CatPassRules.FREE_LOOKS = table.freeze({ 6, 10, 18, 29 }) :: { number }
CatPassRules.PAID_LOOKS = table.freeze({ 5, 10, 15, 20, 25 }) :: { number }
CatPassRules.PAID_EARLY_LOOKS = table.freeze({ 1, 4, 8, 15, 20 }) :: { number } -- (passPaidEarly)

local function putLooks(track: { [number]: Reward }, levels: { number }, looks: { Look })
	assert(#looks == #levels, "CatPassRules: a season has a look for each of its levels")
	for index, level in levels do
		local look = looks[index]
		-- the picture is named as every list of looks names it (CosmeticsViewRules.icon)
		local icon = if look.kind == "theme" then `Theme{look.item}` else `Outfit{look.item}`
		track[level] = own(look.kind, look.item, look.text, icon)
	end
end

-- The free track's coins by level (the spec: "200 at level 1, rising to 5,000 at level 28").
local FREE_COINS: { [number]: number } = table.freeze({
	[1] = 200,
	[4] = 300,
	[7] = 500,
	[11] = 750,
	[13] = 1000,
	[16] = 1500,
	[19] = 2000,
	[22] = 3000,
	[25] = 4000,
	[28] = 5000,
})

-- The coin amount a level stands for: its own on a free coin level, else the nearest free coin level below it. The
-- paid track's coin levels pay twice this.
function CatPassRules.coinsAt(level: number): number
	for at = math.clamp(math.floor(level), 1, CatPassRules.LEVELS), 1, -1 do
		local amount = FREE_COINS[at]
		if amount then
			return amount
		end
	end
	return 0
end

local function freeTrack(season: Season): { Reward }
	local track: { Reward } = {}
	for level, amount in FREE_COINS do
		track[level] = coins(amount)
	end
	track[2] = supply("BubbleShampoo", "Bubble Shampoo", 12, "SupplyShampoo")
	track[8] = supply("SpeedySoap", "Speedy Soap", 10, "SupplySoap")
	track[14] = supply("SilkRibbon", "Silk Ribbon", 15, "SupplyRibbon")
	track[20] = supply("CatnipBomb", "Bubble Bomb", 200, "SupplyBomb")
	track[26] = supply("CatnipBomb", "Bubble Bomb", 200, "SupplyBomb")
	for _, level in { 3, 9, 15, 21, 27 } do
		track[level] = crate("normal", "Bubble Crate")
	end
	track[5] = credit(2, 1)
	track[17] = credit(3, 1)
	track[23] = credit(3, 1)
	putLooks(track, CatPassRules.FREE_LOOKS, season.free)
	track[12] = crate("good", "Royal Crate")
	track[24] = crate("good", "Royal Crate")
	track[30] = made({
		kind = "pet",
		item = season.pet,
		star = 1,
		text = season.pet,
		icon = "Pets",
	})
	return track
end

-- (switch noSkipRewards, issue 4736) What stands where each saved Finish now stood, by level: the free track, the paid
-- track, and the paid track in its passPaidEarly order. The paid ones are all fixed (nothing random is sold) and worth
-- more than the skips were even at a new player's pay; the table with the worths is in docs/design/clean-a-cat/features/catpass.md.
CatPassRules.NO_SKIP_FLAG = FinishRules.NO_REWARD_FLAG
local INSTEAD_FREE: { [number]: Reward } =
	table.freeze({ [5] = boost(15), [17] = crate("good", "Royal Crate"), [23] = boost(30) })
local INSTEAD_PAID: { [number]: Reward } =
	table.freeze({ [7] = boost(30), [17] = boost(60), [27] = boost(60) })
local INSTEAD_EARLY: { [number]: Reward } = table.freeze({
	[2] = boost(30),
	[6] = boost(30),
	[12] = boost(60),
	[22] = boost(60),
	[27] = boost(60),
})

local function withoutSkips(track: { Reward }, instead: { [number]: Reward }): { Reward }
	for level, reward in instead do
		assert(track[level].kind == "credit", `CatPassRules: level {level} is no saved Finish now`)
		track[level] = reward
	end
	return track
end

local function paidTrack(season: Season): { Reward }
	local track: { Reward } = {}
	for level = 1, CatPassRules.LEVELS do
		track[level] = coins(CatPassRules.coinsAt(level) * 2)
	end
	putLooks(track, CatPassRules.PAID_LOOKS, season.paid)
	track[7] = credit(2, 2)
	track[17] = credit(3, 2)
	track[27] = credit(3, 2)
	track[30] = made({
		kind = "pet",
		item = season.pet,
		star = 2,
		text = `{season.pet}, 2 stars`,
		icon = "Pets",
		also = own("frame", `Gold{season.pet}`, "Gold frame", "Pets"),
	})
	return track
end

-- (switch passPaidEarly, issue 1983; Derek on dev, 2026-12-07: a Paid row "with good rewards early"; Design-Agent's
-- numbers on the issue, 2026-12-07) The paid track with its best things near the start: an outfit at levels 1, 8
-- and 20 (the Flower crown first), two Finish now at 2, 6, 12, 22 and 27, a spa theme at 4 and 15, the season pet at
-- 2 stars with its gold frame at 30, and coins on every other level, PAID_COINS_FIRST at level 3 rising evenly to
-- PAID_COINS_LAST at level 29. The same three outfits, two themes and pet as before, Finish now on five levels
-- where there were three, and nothing random. (Assumption: the Finish now sizes rise as before, 1 h at 2 and 6,
-- then 4 h.)
CatPassRules.PAID_EARLY_FLAG = "passPaidEarly"
CatPassRules.PAID_COINS_FIRST = 1000
CatPassRules.PAID_COINS_LAST = 10000

local function paidEarlyTrack(season: Season): { Reward }
	local set: { [number]: Reward } = {
		[2] = credit(2, 2),
		[6] = credit(2, 2),
		[12] = credit(3, 2),
		[22] = credit(3, 2),
		[27] = credit(3, 2),
		[30] = made({
			kind = "pet",
			item = season.pet,
			star = 2,
			text = `{season.pet}, 2 stars`,
			icon = "Pets",
			also = own("frame", `Gold{season.pet}`, "Gold frame", "Pets"),
		}),
	}
	putLooks(set, CatPassRules.PAID_EARLY_LOOKS, season.paid)
	local coinLevels = 0
	for level = 1, CatPassRules.LEVELS do
		if set[level] == nil then
			coinLevels += 1
		end
	end
	local step = (CatPassRules.PAID_COINS_LAST - CatPassRules.PAID_COINS_FIRST)
		/ math.max(coinLevels - 1, 1)
	local track: { Reward } = {}
	local nth = 0
	for level = 1, CatPassRules.LEVELS do
		local reward = set[level]
		if reward == nil then
			-- whole hundreds, so a tile never says "1473"
			local amount = CatPassRules.PAID_COINS_FIRST + step * nth
			reward = coins(math.floor(amount / 100 + 0.5) * 100)
			nth += 1
		end
		track[level] = reward
	end
	return track
end

-- (switch passChristmas, issue 2207; Derek's Christmas Pass, look from PR 2204) While the Winter Bells event runs
-- (christmasEvent and its dates, ChristmasRules.running) and this switch is on, the season's tracks give Christmas
-- items on some levels. The level count, the points and the paid track's price do not change, and neither do the
-- coins, supplies, Finish now, Royal Crates and the season pet. Table: docs/design/clean-a-cat/features/catpass.md.
--   * Free track: Winter Bells outfits and a spa look (source "pass": they count for the collection luck), bells,
--     and snow globe rolls (free tokens, issue 2243). Each keeps the season's own reward as `instead`, given when the
--     item is owned already or the event has ended by the claim. Bells on the track: 450 in all, under a tenth of the
--     shop (ChristmasRules.ITEMS adds to 9,100), and outside the daily cap.
--   * Paid track: its five outfits and walls become Winter Bells items (source "robux": looks only, no luck is sold)
--     and the season's own item comes `also`, so an owner gets more, never less. No bells and no rolls on it: nothing
--     random and no event currency is bought with Robux through the pass.
--   * Claimed levels keep what they gave; only unclaimed levels change. When the event ends (Jan 4, before the
--     season's end on Jan 7) the season's own rewards come back for what is left, and a season that rolls over pays
--     its own rewards as before.
CatPassRules.XMAS_FLAG = "passChristmas"

-- (issue 2243) Snow globe rolls: a "roll" reward gives `count` free roll tokens (EventGachaRules.State.free), spent one
-- at a time by the booth's x1 roll, where the odds show first, with the same odds as a bells roll. Free track only:
-- nothing random comes with Robux through the pass. With eventGacha off the level gives ROLL_BELLS bells a roll, the
-- price of one roll (EventGachaRules.BELLS[1]), and with the event over the season's own reward (`instead`).
CatPassRules.ROLL_BELLS = 100
CatPassRules.XMAS_ROLLS = table.freeze({ [9] = 1, [21] = 2 }) :: { [number]: number }

-- The Winter Bells items' names as a tile says them (PassWearRules.NAMES, which needs these rules, has the same).
local EVENT_NAMES = table.freeze({
	SantaHat = "Santa hat",
	KnitScarf = "Knit scarf",
	ReindeerAntlers = "Reindeer antlers",
	ElfHat = "Elf hat",
	SnowflakeCollar = "Snowflake collar",
	Wreath = "Wreath",
	StringLights = "String lights",
	SnowyRoof = "Snowy roof",
	LitTree = "Lit tree",
	GingerbreadCounter = "Gingerbread counter",
}) :: { [string]: string }

local function bells(amount: number, text: string?): Reward
	return made({
		kind = "bells",
		count = amount,
		text = text or `{amount} bells`,
		icon = "WinterBell",
	})
end

-- `rolls` free snow globe rolls (issue 2243).
local function roll(rolls: number): Reward
	return made({
		kind = "roll",
		count = rolls,
		text = if rolls == 1 then "1 snow globe roll" else `{rolls} snow globe rolls`,
		icon = "GachaGlobe", -- GachaViewRules.GLOBE_ICON, the booth's picture
	})
end

-- What a "roll" level gives while the snow globe is switched off (eventGacha): a roll's price in bells for each, the
-- season's own reward still `instead`.
function CatPassRules.rollBells(reward: Reward): Reward
	local copy: Reward =
		table.clone(bells(math.max(1, reward.count or 1) * CatPassRules.ROLL_BELLS) :: any) :: any
	copy.instead = reward.instead
	return made(copy)
end

local function eventItem(id: string, source: string, instead: Reward?, also: Reward?): Reward
	local entry = ChristmasRules.itemOf(id)
	assert(entry and entry.kind ~= "pet", `CatPassRules: {id} is not a Winter Bells outfit or look`)
	return made({
		kind = entry.kind,
		item = id,
		event = true,
		source = source,
		text = EVENT_NAMES[id] or id,
		icon = `Bells{id}`, -- BellViewRules.icon: the Christmas Shop's picture
		instead = instead,
		also = also,
	})
end

-- The free track's Christmas levels: what each level gives while the event runs.
local function christmasFree(base: { Reward }): { Reward }
	local track = table.clone(base)
	local function swap(level: number, reward: Reward)
		local copy: Reward = table.clone(reward :: any) :: any
		copy.instead = base[level]
		track[level] = made(copy)
	end
	swap(4, bells(100))
	swap(6, eventItem("SantaHat", "pass"))
	swap(10, eventItem("Wreath", "pass"))
	swap(13, bells(150))
	swap(18, eventItem("KnitScarf", "pass"))
	swap(27, bells(200))
	swap(29, eventItem("ElfHat", "pass"))
	for level, rolls in CatPassRules.XMAS_ROLLS do
		swap(level, roll(rolls))
	end
	return track
end

-- The paid track's outfits and walls, by item, and the Winter Bells item that leads each while the event runs.
CatPassRules.XMAS_PAID = table.freeze({
	FlowerCrown = "ReindeerAntlers",
	Scarf = "SnowflakeCollar",
	TopHat = "LitTree",
	Peach = "StringLights",
	Lilac = "SnowyRoof",
}) :: { [string]: string }

local function christmasPaid(base: { Reward }): { Reward }
	local track = table.clone(base)
	for level, reward in base do
		local id = if reward.item then CatPassRules.XMAS_PAID[reward.item] else nil
		if id and (reward.kind == "outfit" or reward.kind == "theme") then
			track[level] = eventItem(id, ChristmasRules.PAID, nil, reward)
		end
	end
	return track
end

-- (switch bellsGone, issue 4744; design features/cosmetic-crate.md, "Cat Pass, this season") Winter Bells is taken out
-- while season 1 still runs. Its tracks then hold no bell, no globe roll and no date, up to the season's own end (roll
-- pays what is left from these same lists):
--   * Free track: GONE_CRATES at the levels that gave bells and rolls; the levels that gave a winter look give the
--     season's own again.
--   * Paid track: the five winter looks stay, each with the season's own look beside it, for good (`kept`). One already
--     owned pays coins instead (CatPassService). No crate stands here: nothing random comes with Robux.
CatPassRules.GONE_CRATES =
	table.freeze({ [4] = 1, [9] = 1, [13] = 2, [21] = 2, [27] = 2 }) :: { [number]: number }

local function goneFree(base: { Reward }): { Reward }
	local track = table.clone(base)
	for level, count in CatPassRules.GONE_CRATES do
		track[level] = made({
			kind = "cosmetic",
			count = count,
			text = if count == 1 then "1 Cosmetic Crate" else `{count} Cosmetic Crates`,
			icon = "CrateCosmetic", -- CosmeticCrateRules.ICON (which needs these rules)
			instead = base[level],
		})
	end
	return track
end

local function gonePaid(base: { Reward }): { Reward }
	local track = christmasPaid(base)
	for level, reward in track do
		if reward.event then
			local copy: Reward = table.clone(reward :: any) :: any
			copy.kept = true
			track[level] = made(copy)
		end
	end
	return track
end

-- (bellsGone) What a level gives when its `kept` winter look is owned already: `amount` coins, and what comes also.
function CatPassRules.ownedCoins(reward: Reward, amount: number): Reward
	return made({
		kind = "coins",
		coins = amount,
		text = `{amount} coins`,
		icon = "Coins",
		also = reward.also,
	})
end

-- Whether the Christmas tracks are in use at the event clock's now: both switches and the event's dates.
function CatPassRules.christmas(): boolean
	return LiveFlags.isOn(CatPassRules.XMAS_FLAG)
		and ChristmasRules.running(ChristmasRules.on(), ChristmasRules.now())
end

local tracks: { [string]: { Reward } } = {}

-- The 30 rewards of `track` ("free" or "paid") in `season`, by level. `early` is the passPaidEarly switch (read
-- from LiveFlags when nil): the paid track in its new order. `xmas` is the Christmas Pass (CatPassRules.christmas()
-- when nil). `noSkip` is the noSkipRewards switch (read when nil): no saved Finish now on either track.
-- `gone` is the tracks once Winter Bells is taken out (ChristmasRules.gone() when both it and `xmas` are nil).
function CatPassRules.rewards(
	season: Season,
	track: string,
	early: boolean?,
	xmas: boolean?,
	noSkip: boolean?,
	gone: boolean?
): { Reward }
	local paid = track == CatPassRules.PAID
	local new = paid
		and (if early == nil then LiveFlags.isOn(CatPassRules.PAID_EARLY_FLAG) else early)
	-- the event ends before season 2 starts, and its items belong to season 1's levels alone
	local festive = season.event and (if xmas == nil then CatPassRules.christmas() else xmas)
	local after = season.event
		and not festive
		and (if gone ~= nil then gone elseif xmas == nil then ChristmasRules.gone() else false)
	local bare = if noSkip == nil then LiveFlags.isOn(CatPassRules.NO_SKIP_FLAG) else noSkip
	local key = `{season.number}.{track}{if new then ".early" else ""}{if festive
		then ".xmas"
		elseif after then ".gone"
		else ""}{if bare then ".noskip" else ""}`
	local found = tracks[key]
	if found == nil then
		local base = if festive or after
			then CatPassRules.rewards(season, track, new, false, bare, false)
			elseif new then paidEarlyTrack(season)
			elseif paid then paidTrack(season)
			else freeTrack(season)
		if festive then
			base = if paid then christmasPaid(base) else christmasFree(base)
		elseif after then
			base = if paid then gonePaid(base) else goneFree(base)
		elseif bare then
			base = withoutSkips(
				base,
				if new then INSTEAD_EARLY elseif paid then INSTEAD_PAID else INSTEAD_FREE
			)
		end
		found = table.freeze(base)
		tracks[key] = found
	end
	return found
end

-- The save's part.
export type Pass = {
	season: number, -- the season the fields below are for, 0 before the first
	points: number, -- 0 to MAX_POINTS
	free: { [string]: boolean }, -- free track levels claimed, by level as a string ("1" to "30")
	paid: { [string]: boolean }, -- paid track levels claimed
	owned: boolean, -- the paid track is bought for this season
	day: number, -- the day `today` counts for (SaveSchema.day)
	today: { [string]: number }, -- how many of each daily source counted today, by POINTS key
	week: number, -- the week `weekly` counts for (QuestRules.week)
	weekly: number, -- weekly quests counted this week
	items: { [string]: boolean }, -- outfits, themes and frames owned for good, by "<kind>:<item>"
	-- (issue 1968) a paid track that was paid for and could not be given to its own season: the next season this
	-- save enters has its paid track owned from the start. Old saves lack the field and read as false.
	credit: boolean,
	-- (switch passWear, PassWearRules) the looks that are on, by kind ("outfit", "theme"); a kind
	-- with nothing on has no key. Kept between seasons, as `items` is. Old saves lack the field and read as none.
	wear: { [string]: string },
}

local function whole(raw: unknown, low: number, high: number): number
	if type(raw) ~= "number" or raw ~= raw then
		return low
	end
	return math.clamp(math.floor(raw), low, high)
end

local function flags(raw: unknown): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) == "table" then
		for key, value in raw :: { [any]: any } do
			if type(key) == "string" and value == true then
				out[key] = true
			end
		end
	end
	return out
end

-- Short text by short text key: what Pass.wear holds. PassWearRules decides what a pick means.
local function picks(raw: unknown): { [string]: string }
	local out: { [string]: string } = {}
	if type(raw) == "table" then
		for key, value in raw :: { [any]: any } do
			if
				type(key) == "string"
				and type(value) == "string"
				and #key <= 16
				and #value <= 32
			then
				out[key] = value
			end
		end
	end
	return out
end

-- A Pass from whatever the save holds (nil before the switch was first on, or a damaged record).
function CatPassRules.clean(raw: unknown): Pass
	local data: { [string]: any } = if type(raw) == "table" then raw :: any else {}
	local today: { [string]: number } = {}
	if type(data.today) == "table" then
		for key, source in CatPassRules.POINTS do
			if not source.weekly then
				-- (catPassFast) the load clamp allows the raised limit, or a fresh server cuts a player back
				local count = whole(
					data.today[key],
					0,
					math.max(
						source.limit,
						if key == "wash" then CatPassRules.FAST_WASH.limit else 0
					)
				)
				if count > 0 then
					today[key] = count
				end
			end
		end
	end
	return {
		season = whole(data.season, 0, 100000),
		points = whole(data.points, 0, CatPassRules.MAX_POINTS),
		free = flags(data.free),
		paid = flags(data.paid),
		owned = data.owned == true,
		day = whole(data.day, 0, math.huge),
		today = today,
		week = whole(data.week, 0, math.huge),
		weekly = whole(data.weekly, 0, CatPassRules.POINTS.weekly.limit),
		items = flags(data.items),
		credit = data.credit == true,
		wear = picks(data.wear),
	}
end

-- The level `points` have reached, 0 to LEVELS.
function CatPassRules.level(points: number): number
	return math.clamp(points // CatPassRules.LEVEL_POINTS, 0, CatPassRules.LEVELS)
end

-- Whether going from level `before` to `level` shows the notice card (`quiet`: switch passQuiet is on).
function CatPassRules.announces(before: number, level: number, quiet: boolean): boolean
	return level > before and not quiet
end

-- The points inside the level being filled, 0 to LEVEL_POINTS (full at the last level).
function CatPassRules.inLevel(points: number): number
	if points >= CatPassRules.MAX_POINTS then
		return CatPassRules.LEVEL_POINTS
	end
	return math.max(0, points) % CatPassRules.LEVEL_POINTS
end

-- Counts `count` of `source` (a POINTS key) on `day` in `week`, inside the day's or week's limit. Returns the
-- points added (0 at the limit, at the last level, or for a source it does not know).
function CatPassRules.add(
	pass: Pass,
	source: string,
	count: number,
	day: number,
	week: number,
	fast: boolean?
): number
	local info = CatPassRules.source(source, fast)
	if info == nil or count <= 0 or count ~= count then
		return 0
	end
	if pass.day ~= day then
		pass.day = day
		pass.today = {}
	end
	if pass.week ~= week then
		pass.week = week
		pass.weekly = 0
	end
	local had = if info.weekly then pass.weekly else (pass.today[source] or 0)
	local counted = math.clamp(math.floor(count), 0, info.limit - had)
	if counted <= 0 then
		return 0
	end
	if info.weekly then
		pass.weekly = had + counted
	else
		pass.today[source] = had + counted
	end
	local before = pass.points
	pass.points = math.min(CatPassRules.MAX_POINTS, before + counted * info.points)
	return pass.points - before
end

local function claimedOn(pass: Pass, track: string): { [string]: boolean }
	return if track == CatPassRules.PAID then pass.paid else pass.free
end

-- Whether `level` of `track` can be claimed now: reached, not claimed, and for the paid track bought. The paid
-- switch is not asked: with it off nothing sells, but what a player bought stays theirs to claim.
function CatPassRules.canClaim(pass: Pass, track: string, level: number): boolean
	if track ~= CatPassRules.FREE and track ~= CatPassRules.PAID then
		return false
	end
	if level ~= math.floor(level) or level < 1 or level > CatPassRules.level(pass.points) then
		return false
	end
	if track == CatPassRules.PAID and not pass.owned then
		return false
	end
	return claimedOn(pass, track)[tostring(level)] ~= true
end

export type Waiting = { track: string, level: number }

-- Every reward that waits for a Claim, lowest level first, free before paid on a level.
function CatPassRules.waiting(pass: Pass): { Waiting }
	local out: { Waiting } = {}
	for level = 1, CatPassRules.level(pass.points) do
		for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
			if CatPassRules.canClaim(pass, track, level) then
				table.insert(out, { track = track, level = level })
			end
		end
	end
	return out
end

-- Claims `level` of `track`: marks it and returns its reward, or nil when it cannot be claimed.
function CatPassRules.claim(pass: Pass, season: Season, track: string, level: number): Reward?
	if pass.season ~= season.number or not CatPassRules.canClaim(pass, track, level) then
		return nil
	end
	claimedOn(pass, track)[tostring(level)] = true
	return CatPassRules.rewards(season, track)[level]
end

-- The paid track bought: owned from now, and every paid reward already reached is marked and returned, so the
-- server gives them with the receipt and not on a later tap. Nil when it was owned already (nothing to give twice).
function CatPassRules.buy(pass: Pass, season: Season): { Reward }?
	if pass.season ~= season.number or pass.owned then
		return nil
	end
	pass.owned = true
	local out: { Reward } = {}
	local rewards = CatPassRules.rewards(season, CatPassRules.PAID)
	for level = 1, CatPassRules.level(pass.points) do
		local key = tostring(level)
		if not pass.paid[key] then
			pass.paid[key] = true
			table.insert(out, rewards[level])
		end
	end
	return out
end

-- (issue 1968) A receipt for `season`'s paid track is always honoured, because Roblox has taken the Robux by the
-- time it arrives. Call it before roll, so a save still in the receipt's season keeps the points it earned there.
--   "season": the save is in that season and did not own the track: bought as usual (the season may have ended a
--             moment ago; roll then gives what is left and moves on).
--   "now":    the save has moved on (a purchase in the last minute, or a receipt sent again later) and the season
--             running now is not owned: the paid track is given for the season running now.
--   "credit": neither fits (that season's track is owned already, or no season runs): kept as a credit, which roll
--             turns into the paid track of the next season the save enters.
-- Returns the rewards to give now and which of the three it was.
function CatPassRules.honour(pass: Pass, season: Season, now: number): ({ Reward }, string)
	if pass.season == season.number and not pass.owned then
		return CatPassRules.buy(pass, season) or {}, "season"
	end
	local current = CatPassRules.seasonAt(now)
	if current and pass.season == current.number and not pass.owned then
		return CatPassRules.buy(pass, current) or {}, "now"
	end
	pass.credit = true
	return {}, "credit"
end

-- (issue 1968) The paid track stops selling this long before its season ends: a purchase takes a moment to come
-- back as a receipt, and one made in the last seconds would land in the next season.
CatPassRules.SELL_STOP_SECONDS = 10 * 60

function CatPassRules.sells(season: Season, now: number): boolean
	return now >= season.startsAt and now < season.endsAt - CatPassRules.SELL_STOP_SECONDS
end

-- Brings `pass` to the season running at `now`. When the save's season is over (or it has none yet), every reward
-- it earned and did not claim is marked and returned to be given, and the points, claims and paid track start again
-- for the season running now (or wait at season 0 between seasons). The things owned for good (`items`) and what is on (`wear`) stay.
-- Returns the rewards to give; an empty list when nothing changed hands.
function CatPassRules.roll(pass: Pass, now: number): { Reward }
	local current = CatPassRules.seasonAt(now)
	local number = if current then current.number else 0
	if pass.season == number then
		return {}
	end
	local out: { Reward } = {}
	local old = CatPassRules.season(pass.season)
	if old then
		for level = 1, CatPassRules.level(pass.points) do
			local key = tostring(level)
			if not pass.free[key] then
				table.insert(out, CatPassRules.rewards(old, CatPassRules.FREE)[level])
			end
			if pass.owned and not pass.paid[key] then
				local owed = table.clone(CatPassRules.rewards(old, CatPassRules.PAID)[level])
				owed.paid = true
				table.insert(out, owed)
			end
		end
	end
	pass.season = number
	pass.points = 0
	pass.free = {}
	pass.paid = {}
	-- (issue 1968) a paid track owed from a late receipt is this season's; between seasons it waits for the next
	pass.owned = number > 0 and pass.credit
	if pass.owned then
		pass.credit = false
	end
	pass.day = 0
	pass.today = {}
	pass.week = 0
	pass.weekly = 0
	return out
end

-- The rewards owned for good, by kind: a flag in Pass.items.
CatPassRules.KEPT = table.freeze({
	outfit = true,
	face = true,
	back = true,
	theme = true,
	frame = true,
}) :: { [string]: boolean }

-- The key a kept reward has in Pass.items.
function CatPassRules.itemKey(reward: Reward): string
	return `{reward.kind}:{reward.item or ""}`
end

-- (issue 4976) Puts back the season's own looks a CatPass buyer claimed and lost, and returns their item keys (empty
-- when nothing is missing, so a second call adds nothing). A paid level gives its season's look beside the winter one,
-- and until issue 4744 the look could be written to a record that was not kept any more. Only the paid track: a winter
-- look on the free track came in place of the season's own. Call it before roll, which clears the claimed levels.
function CatPassRules.giveBack(pass: Pass): { string }
	local out: { string } = {}
	local season = CatPassRules.season(pass.season)
	if season == nil or not pass.owned then
		return out
	end
	-- the season's own track: no winter look on it, so none is ever given here
	for level, reward in CatPassRules.rewards(season, CatPassRules.PAID, nil, false, nil, false) do
		if pass.paid[tostring(level)] then
			local part: Reward? = reward
			while part do
				local key = CatPassRules.itemKey(part)
				if CatPassRules.KEPT[part.kind] and not pass.items[key] then
					pass.items[key] = true
					table.insert(out, key)
				end
				part = part.also
			end
		end
	end
	return out
end

-- What the client is sent (STATE_REMOTE): everything the window draws.
export type State = {
	season: number,
	daysLeft: number,
	points: number,
	level: number,
	inLevel: number,
	free: { [string]: boolean },
	paid: { [string]: boolean },
	owned: boolean,
	paidOn: boolean, -- the paid track is switched on and its product can be bought
}

function CatPassRules.state(pass: Pass, season: Season, now: number, paidOn: boolean): State
	return {
		season = season.number,
		daysLeft = CatPassRules.daysLeft(season, now),
		points = pass.points,
		level = CatPassRules.level(pass.points),
		inLevel = CatPassRules.inLevel(pass.points),
		free = table.clone(pass.free),
		paid = table.clone(pass.paid),
		owned = pass.owned,
		paidOn = paidOn,
	}
end

return CatPassRules
