--!strict
-- RecapRules: what the recap card shows after a customer's cat goes home (#224, switch recapCard). Pure, so
-- tests/specs/RecapRules.spec.luau covers it. The server builds a Recap from what it really paid and sends it
-- with PhotoPaid; the client only cleans and shows it, so it never works out a payment itself.
--
-- The card has two sizes: the full card, and a slim strip so a session of many cats is not many windows to close.
-- The two values that choose between them are FULL_BELOW_STARS and FULL_FROM_RARITY, here and nowhere else.
-- XP, a 3-star wash grade and a quick-job bonus are not in the game yet, so the card has no rows for them.
local BowRules = require(script.Parent:WaitForChild("BowRules"))
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local DayRules = require(script.Parent:WaitForChild("DayRules"))
local FiveStarRules = require(script.Parent:WaitForChild("FiveStarRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local PerfumeBeatRules = require(script.Parent:WaitForChild("PerfumeBeatRules"))
local PlusRules = require(script.Parent:WaitForChild("PlusRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local RecapRules = {}

-- The full card shows while the spa has fewer than this many stars: a player's first customers, since a Common or
-- Uncommon cat earns 1 star each (a Rare one earlier on makes it fewer, and gets the full card anyway).
RecapRules.FULL_BELOW_STARS = 3
-- The full card always shows for a cat of this rarity or rarer.
RecapRules.FULL_FROM_RARITY = "Rare"
-- With this switch on, every customer gets the full card (Derek's plan page answer of 2026-11-25: "a full recap card
-- after every cat"; issue 890). Off, the two values above choose.
RecapRules.EVERY_FLAG = "recapEvery"

-- Above any real payment; a bigger number from the network is refused rather than shown.
local MAX_AMOUNT = 1_000_000
local MAX_STARS = 99
local MAX_NAME = 24

export type Recap = {
	cat: string, -- the cat's name (a CatRules.ROSTER entry)
	rarity: string, -- one of CatRules.RARITIES
	coins: number, -- the customer's pay for the wash
	tip: number, -- the customer's tip
	bonus: number, -- extra pay from built stations, 0 when there is none
	stars: number, -- the spa stars this customer gave
	isNew: boolean, -- the cat's first Washed stamp in the Cat Index
	full: boolean, -- the full card, or the slim strip
	mascot: boolean, -- the opening's kitten (SudsRules, #285): his name and score only, no rarity and no coins
	-- The pay formula's extra coins, one line each (HeartRules.pay, switches heartBar and dirtLevels); 0 or nil when
	-- off (nil in a recap made before these lines existed).
	speed: number?, -- for a quick wash (the wash grade)
	early: number?, -- for picking the cat early in its heart bar
	dirt: number?, -- for a dirtier cat
	grade: number?, -- the wash's stars, 1 to 3; 0 when there is no grade
	-- (switch fiveStars, issue 1751) the wash's score out of 5 and which stars it earned (FiveStarRules.pack); 0 or
	-- nil when off
	score: number?,
	earned: number?,
	bow: number?, -- the bow tier's coins (switch bowTiers, BowRules); 0 or nil when off
	bowTier: string?, -- the tier that earned them, one of BowRules.TIERS, for the line's words
	pass: number?, -- what 2x Coins and the Golden Sponge added (switch passes, Passes.handExtra); 0 or nil without
	passLine: string?, -- the line's words, one of Passes.LINES
	friends: number?, -- what friends in the server added (switch friendBonus, VisitRules.friendExtra); 0 or nil without
	plus: number?, -- what Roblox Plus added (switch plusPerks, PlusRules.coinExtra); 0 or nil without
	opening: number?, -- the first customer's one-time gift up to Jo's price (switch openingBonus, issue 913)
	lucky: number?, -- what Lucky Hour doubled (switch checkinPlus, CheckinRules.LUCKY_TIMES); 0 or nil without
	event: number?, -- what a live event's coins added (switch liveEvents, EventRules.coinExtra); 0 or nil without
	day: number?, -- what a day event added (switch dayEvents: Big Tips Day's tip, Bow Day's bow coins); 0 or nil without
	dayLine: string?, -- the line's words: that event's name, one of DayRules.EVENTS
	supply: number?, -- what a spa supply added (switch spaSupplies: Bubble Shampoo's coins, Silk Ribbon's second bow)
	supplyItem: string?, -- that item's id, one of SupplyRules.ITEMS: the line's words are its name
	-- (switch perfumeBeat, issue 4730) what the perfume's circles added, and how many were hit; 0 or nil without
	beat: number?,
	beatHits: number?,
	-- (switch recapBeforeAfter, issue 3093) the dirt level the cat came in at, 1 to DirtRules.LEVELS, for the before
	-- picture. Set by the client (ScrubController) after clean; never read from the server's recap.
	arrived: number?,
	-- (switch recapDryWord, issue 3148) whether this wash ran the Blow Dryer's sit: false makes the first row say
	-- "Washed" alone. Set by the client (ScrubController) after clean; nil (switch off) keeps "Washed and dried".
	dried: boolean?,
	-- (switch bowInPictures, issue 4165) the bow tied on in this wash ("BowMintDouble": the colour picked and the
	-- tier's look), for the clean picture. Set by the client (ScrubController) after clean; never from the server.
	worn: string?,
}

-- The pay formula's lines for make; each 0 when not given.
export type Extra = {
	speed: number?,
	early: number?,
	dirt: number?,
	grade: number?,
	score: number?,
	earned: number?,
	bow: number?,
	bowTier: string?,
	pass: number?,
	passLine: string?,
	friends: number?,
	plus: number?,
	opening: number?,
	lucky: number?,
	event: number?,
	day: number?,
	dayLine: string?,
	supply: number?,
	supplyItem: string?,
	beat: number?,
	beatHits: number?,
}

export type Row = { key: string, say: string, value: number }

local function rank(rarity: string): number?
	return CatRules.rank(rarity) -- a special visitor's cat (SPECIAL) is rarest, so always the full card
end

-- Whether a customer gets the full card: the spa's stars before this customer paid, and the cat's rarity; `every`
-- (switch recapEvery) gives it to every customer.
function RecapRules.isFull(starsBefore: number, rarity: string, every: boolean?): boolean
	if every == true or starsBefore < RecapRules.FULL_BELOW_STARS then
		return true
	end
	local own, from = rank(rarity), rank(RecapRules.FULL_FROM_RARITY)
	return own ~= nil and from ~= nil and own >= from
end

-- The server's recap for one customer, from what it paid.
function RecapRules.make(
	cat: string,
	pay: CatRules.Pay,
	bonus: number,
	starsBefore: number,
	isNew: boolean,
	extra: Extra?,
	every: boolean?
): Recap
	local rarity = CatRules.rarityOf(cat) or "Common"
	local more: Extra = extra or {}
	return {
		cat = cat,
		rarity = rarity,
		coins = pay.coins,
		tip = pay.tip,
		bonus = bonus,
		stars = pay.stars,
		isNew = isNew,
		full = RecapRules.isFull(starsBefore, rarity, every),
		mascot = false,
		speed = more.speed or 0,
		early = more.early or 0,
		dirt = more.dirt or 0,
		grade = more.grade or 0,
		score = more.score or 0,
		earned = more.earned or 0,
		bow = more.bow or 0,
		bowTier = more.bowTier,
		pass = more.pass or 0,
		passLine = more.passLine,
		friends = more.friends or 0,
		plus = more.plus or 0,
		opening = more.opening or 0,
		lucky = more.lucky or 0,
		event = more.event or 0,
		day = more.day or 0,
		dayLine = more.dayLine,
		supply = more.supply or 0,
		supplyItem = more.supplyItem,
		beat = more.beat or 0,
		beatHits = more.beatHits or 0,
	}
end

-- The card for the opening's kitten at his naming: the full card with his name and his score (always the same
-- stars), nothing paid and no Cat Index stamp. (fiveStars) `earned`: his stars out of 5, which are then his score.
function RecapRules.mascot(name: string, stars: number, earned: { boolean }?): Recap
	local score = if earned then FiveStarRules.score(earned) else 0
	return {
		cat = name,
		rarity = "Common",
		coins = 0,
		tip = 0,
		bonus = 0,
		stars = if earned then score else stars,
		isNew = false,
		full = true,
		mascot = true,
		speed = 0,
		early = 0,
		dirt = 0,
		grade = 0,
		score = score,
		earned = if earned then FiveStarRules.pack(earned) else 0,
		bow = 0,
	}
end

-- Switch starSplit (issue 1750, Derek 2026-12-04: "it will show 5 stars but be like +7 stars this makes no sense"):
-- the card's stars are the wash's own rating, never more than 5, and a rarer cat's extra stars show beside them as
-- their own "+N" bonus in the cat's rarity colour. The total the spa earns does not change.
RecapRules.STAR_SPLIT_FLAG = "starSplit"

-- The stars the card shows as the wash's rating and the rarer cat's extra on top: (wash, extra), wash + extra being
-- recap.stars. The split holds only when the stars are exactly what CatRules.gradeStars gives for this rarity and
-- grade (switch gradeStars); otherwise every star is the wash's and the extra is 0.
function RecapRules.starSplit(recap: Recap): (number, number)
	local stars = recap.stars
	local grade = recap.grade
	local pay = CatRules.PAY[recap.rarity]
	-- (fiveStars) the score is the wash's own stars; whatever the customer gave on top is the rarer cat's extra
	local score = recap.score or 0
	if score >= 1 then
		return score, math.max(stars - score, 0)
	end
	if
		recap.mascot
		or pay == nil
		or type(grade) ~= "number"
		or grade < 1
		or grade > 3
		or grade % 1 ~= 0
	then
		return stars, 0
	end
	if CatRules.gradeStars(pay.stars, grade) ~= stars or stars <= grade then
		return stars, 0
	end
	return grade, stars - grade
end

-- Every coin the customer paid.
function RecapRules.total(recap: Recap): number
	return recap.coins
		+ (recap.speed or 0)
		+ (recap.early or 0)
		+ (recap.dirt or 0)
		+ (recap.bow or 0)
		+ (recap.pass or 0)
		+ (recap.friends or 0)
		+ (recap.plus or 0)
		+ (recap.opening or 0)
		+ (recap.lucky or 0)
		+ (recap.event or 0)
		+ (recap.day or 0)
		+ (recap.supply or 0)
		+ (recap.beat or 0)
		+ recap.tip
		+ recap.bonus
end

-- (switch recapDryWord, issue 3148: the dev state hides the Blow Dryer, yet every recap said "dried") the first row's
-- words, and the switch that makes the client note whether the dryer ran (Recap.dried). The same switch shows the
-- cat's name with its spaces (CatRules.displayName) on the card.
RecapRules.DRY_WORD_FLAG = "recapDryWord"
RecapRules.WASHED = "Washed"
RecapRules.WASHED_DRIED = "Washed and dried"

-- The cat's name as the card shows it: "Lilac Cloud" with recapDryWord on, the roster id ("LilacCloud") with it off.
function RecapRules.nameOf(recap: Recap, isOn: (flag: string) -> boolean): string
	return if isOn(RecapRules.DRY_WORD_FLAG) then CatRules.displayName(recap.cat) else recap.cat
end

-- The card's coin rows, in order; a row worth 0 is left out.
-- `luckyLine`: (groupAsk, issue 4507) what Lucky Hour's row says in place of its name.
function RecapRules.rows(recap: Recap, luckyLine: string?): { Row }
	local rows: { Row } = {}
	local function add(key: string, say: string, value: number)
		if value > 0 then
			table.insert(rows, { key = key, say = say, value = value })
		end
	end
	add(
		"wash",
		if recap.dried == false then RecapRules.WASHED else RecapRules.WASHED_DRIED,
		recap.coins
	)
	local grade = recap.grade or 0
	local score = recap.score or 0
	add(
		"speed",
		if score >= 1
			then `{FiveStarRules.outOf(score)} star wash`
			else `Quick wash, {grade} {if grade == 1 then "star" else "stars"}`,
		recap.speed or 0
	)
	add("early", "Picked early", recap.early or 0)
	add("dirt", "Extra dirty", recap.dirt or 0)
	add("bow", `{BowRules.TIER[recap.bowTier or BowRules.FIRST].name} bow`, recap.bow or 0)
	add("beat", PerfumeBeatRules.line(recap.beatHits or 0), recap.beat or 0)
	add(
		"tip",
		if score >= FiveStarRules.MAX and not recap.mascot
			then "Happy owner tip, doubled"
			else "Happy owner tip",
		recap.tip
	)
	add("bonus", "Spa stations bonus", recap.bonus)
	add("friends", "Friends here", recap.friends or 0)
	add("pass", recap.passLine or "Pass bonus", recap.pass or 0)
	add("plus", PlusRules.RECAP_LINE, recap.plus or 0)
	add("opening", "Grand opening gift", recap.opening or 0)
	add("lucky", luckyLine or "Lucky Hour", recap.lucky or 0)
	add("event", "Live event", recap.event or 0)
	add("day", recap.dayLine or "Day event", recap.day or 0)
	local supply = SupplyRules.INFO[recap.supplyItem or ""]
	add("supply", if supply then supply.name else "Spa supplies", recap.supply or 0) -- two at once: no one name
	return rows
end

local function amount(raw: unknown, max: number): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 0 or raw > max then
		return nil
	end
	return math.floor(raw)
end

-- The client's check of a recap from the network: a well-formed Recap, or nil to show nothing.
function RecapRules.clean(raw: unknown): Recap?
	if type(raw) ~= "table" then
		return nil
	end
	local t = raw :: { [any]: any }
	local cat: unknown = t.cat
	local rarity: unknown = t.rarity
	if type(cat) ~= "string" or #cat == 0 or #cat > MAX_NAME then
		return nil
	end
	if type(rarity) ~= "string" or rank(rarity) == nil then
		return nil
	end
	local coins, tip, bonus =
		amount(t.coins, MAX_AMOUNT), amount(t.tip, MAX_AMOUNT), amount(t.bonus, MAX_AMOUNT)
	local stars = amount(t.stars, MAX_STARS)
	if coins == nil or tip == nil or bonus == nil or stars == nil then
		return nil
	end
	-- the formula's lines are optional (an older server sends none); a bad one is refused like any amount
	local function optional(raw: unknown, max: number): number?
		if raw == nil then
			return 0
		end
		return amount(raw, max)
	end
	local speed, early, dirt =
		optional(t.speed, MAX_AMOUNT), optional(t.early, MAX_AMOUNT), optional(t.dirt, MAX_AMOUNT)
	local grade = optional(t.grade, 3)
	-- (fiveStars) the score and its stars come together and agree, or the recap is refused
	local score = optional(t.score, FiveStarRules.MAX)
	local earned = optional(t.earned, 31)
	if score ~= nil and earned ~= nil and (score > 0 or earned > 0) then
		local set = FiveStarRules.unpack(earned)
		if set == nil or FiveStarRules.score(set) ~= score then
			return nil
		end
	end
	local bow = optional(t.bow, MAX_AMOUNT)
	local pass = optional(t.pass, MAX_AMOUNT)
	local friends = optional(t.friends, MAX_AMOUNT)
	local plus = optional(t.plus, MAX_AMOUNT)
	local opening = optional(t.opening, MAX_AMOUNT)
	local lucky = optional(t.lucky, MAX_AMOUNT)
	local event = optional(t.event, MAX_AMOUNT)
	local day = optional(t.day, MAX_AMOUNT)
	local supply = optional(t.supply, MAX_AMOUNT)
	local beat = optional(t.beat, MAX_AMOUNT)
	local beatHits = optional(t.beatHits, PerfumeBeatRules.COUNT)
	if
		speed == nil
		or early == nil
		or dirt == nil
		or grade == nil
		or score == nil
		or earned == nil
		or bow == nil
		or pass == nil
		or friends == nil
		or plus == nil
		or opening == nil
		or lucky == nil
		or event == nil
		or day == nil
		or supply == nil
		or beat == nil
		or beatHits == nil
	then
		return nil
	end
	local supplyItem: unknown = t.supplyItem
	if supplyItem ~= nil and not SupplyRules.isItem(supplyItem) then
		return nil
	end
	local dayLine: unknown = t.dayLine
	if dayLine ~= nil and (type(dayLine) ~= "string" or not DayRules.isName(dayLine)) then
		return nil
	end
	local passLine: unknown = t.passLine
	if
		passLine ~= nil
		and (type(passLine) ~= "string" or table.find(Passes.LINES, passLine) == nil)
	then
		return nil
	end
	local bowTier: unknown = t.bowTier
	if bowTier ~= nil and BowRules.clean(bowTier) == nil then
		return nil
	end
	return {
		cat = cat,
		rarity = rarity,
		coins = coins,
		tip = tip,
		bonus = bonus,
		stars = stars,
		isNew = t.isNew == true,
		full = t.full == true,
		mascot = t.mascot == true,
		speed = speed,
		early = early,
		dirt = dirt,
		grade = grade,
		score = score,
		earned = earned,
		bow = bow,
		bowTier = BowRules.clean(bowTier),
		pass = pass,
		passLine = if type(passLine) == "string" then passLine else nil,
		friends = friends,
		plus = plus,
		opening = opening,
		lucky = lucky,
		event = event,
		day = day,
		dayLine = if type(dayLine) == "string" then dayLine else nil,
		supply = supply,
		supplyItem = if type(supplyItem) == "string" then supplyItem else nil,
		beat = beat,
		beatHits = beatHits,
	}
end

return RecapRules
