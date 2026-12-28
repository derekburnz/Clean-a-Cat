--!strict
-- TownGiftRules: the Christmas town gifts (issues 2560, 2562, 2563; claim 2559). Derek, 2026-12-09: "little gifts
-- that appear around the map ... they can see the red exclamation mark, and if they go and pick them up, it gives
-- them random rewards from crates to OP pets", "make sure there's a max of how much gifts can actually spawn around
-- the server ... or people AFK on private servers and get a lot of them", "make gifts disappear after a decent amount
-- of time, unless people are within a certain vicinity".
--
-- Behind the switch townGifts with christmasEvent, only inside the Winter Bells dates (ChristmasRules) and only while
-- the town ring is the placed layout. TownGiftService spawns gift boxes on the ring, at most `cap(active)` at once:
-- PER_ACTIVE for each active player (moved MOVED_STUDS in the last IDLE_SECONDS), never more than MAX_GIFTS, so a
-- server where every player is idle gets none. A gift goes after LIFETIME seconds unless a player is within
-- KEEP_NEAR studs, and after HARD_LIFETIME whatever, so one that fell out of reach always goes.
-- An active player who walks within REACH studs picks it up (the server checks; no client remote). Each player gets at
-- most DAILY_CAP a UTC day (saved, so rejoining does not reset it) and one each COOLDOWN seconds.
-- The reward is rolled on the server from REWARDS, whose chances add up to 100 and are shown in full on the
-- pop-up's info card (oddsRows). Free: nothing here costs Robux or bells. Pure, so tests/specs covers it.
-- (switch cosmeticCrates, issue 4743) A Cosmetic Crate comes from them too, for part of the small coins' chance, and
-- they run on townGifts and the town ring alone: a gift hunt, not part of the event. Each list below reads that switch
-- when its `cosmetic` is nil, so the server and the card always show the same chances.
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))

local TownGiftRules = {}

TownGiftRules.FLAG = "townGifts"
TownGiftRules.EVENT_FLAG = "christmasEvent"
TownGiftRules.REMOTE = "TownGiftOpened" -- server to client: (rewardId: string, at: Vector3, left: number, first: boolean)
TownGiftRules.FOLDER = "TownGifts" -- Workspace.TownGifts holds the gift models
TownGiftRules.ASSET = "CleanACat_Prop_TownGift" -- Model-Agent's model (issue 2561); a parts stand-in until it lands
TownGiftRules.GIFT_ATTRIBUTE = "TownGift" -- on each gift model: its id

TownGiftRules.MAX_GIFTS = 6 -- never more in one server at once
TownGiftRules.PER_ACTIVE = 2 -- gifts allowed for each active player, up to MAX_GIFTS
TownGiftRules.SPAWN_EVERY = 45 -- seconds between new gifts while under the cap
TownGiftRules.LIFETIME = 240 -- seconds a gift stays with nobody near
TownGiftRules.HARD_LIFETIME = 900 -- seconds a gift stays at most, even with a player near
TownGiftRules.KEEP_NEAR = 45 -- studs: a player this near keeps a gift past LIFETIME
TownGiftRules.REACH = 6 -- studs, flat: walking this near picks it up
TownGiftRules.COOLDOWN = 20 -- seconds between one player's pickups
TownGiftRules.QUICK_FLAG = "giftNoWait" -- (issue 3304) the short wait below in place of COOLDOWN
TownGiftRules.QUICK_COOLDOWN = 1 -- seconds: a gift reached soon after another opens at once
TownGiftRules.LEFT_ATTRIBUTE = "TownGiftsLeft" -- (giftNoWait) on the Player, set by the server: gifts left today
TownGiftRules.CAP_TEXT = "That's all your gifts for today! Come back tomorrow" -- (giftNoWait) at the day's limit
TownGiftRules.CAP_AGAIN = 60 -- (giftNoWait) seconds before the same gift says it again to a player still on it
TownGiftRules.QUEUED_LOOK = 1.5 -- (client, giftNoWait) seconds a shown reward stays once the next gift waits
TownGiftRules.DAILY_CAP = 12 -- pickups a player gets each UTC day
TownGiftRules.IDLE_SECONDS = 120 -- a player who has not moved for this long is idle
TownGiftRules.MOVED_STUDS = 4 -- moving this far counts as active
TownGiftRules.MIN_GAP = 30 -- studs between two gifts
TownGiftRules.INNER = 28 -- studs from the town's centre: the fountain stays clear
TownGiftRules.OUTER = 108 -- studs from the town's centre: the spas' fronts stay clear
TownGiftRules.SIGHT = 90 -- studs: inside their own spa a player sees the ! only this near (client)
TownGiftRules.SOFT_FLAG = "softMarks" -- issue 3301: the ! only outside the own spa, smaller and calmer
TownGiftRules.SPA_RADIUS = 48 -- studs from the own plot's pivot that count as inside the spa (client)
TownGiftRules.DOOR_FLAG = "doorMarks" -- issue 3518: with softMarks, inside the spa means under its own roof
-- (giftClear, issue 3628) no gift spawns where a player opening a town stand's window would also pick it up: the
-- gift stays STAND_CLEAR studs (flat) past each stand's body (its footprint's half width). A walk-up ring reaches at
-- most about 13 studs past a body's front (FRONT_GAP 1 plus a 6 stud ring), the Ideas Board's Look prompt 10 from
-- its screen, and a pickup REACH 6 more, so 20 keeps one stop to one window.
TownGiftRules.CLEAR_FLAG = "giftClear"
TownGiftRules.STAND_CLEAR = 20

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"
export type Reward = {
	id: string,
	chance: number, -- percent; all add up to 100
	rarity: Rarity,
	text: string, -- what the pop-up says
	icon: string, -- the HUD icon (Icons.IMAGES), or a pet's portrait when `pet`
	coins: number?,
	supply: string?, -- a SupplyRules item
	uses: number?,
	crate: string?, -- a CrateRules kind
	pet: string?, -- a CrateRules pet kind, given at star 1
	cosmetic: number?, -- (cosmeticCrates) this many Cosmetic Crates
	worth: number?, -- coins instead when the crate or pet cannot be given (switch pets off)
}

local function reward(entry: Reward): Reward
	return table.freeze(entry) :: Reward
end

-- In the order the info card lists them: most common first.
TownGiftRules.REWARDS = table.freeze({
	reward({
		id = "coinsSmall",
		chance = 32,
		rarity = "Common",
		text = "150 coins",
		icon = "Coins",
		coins = 150,
	}),
	reward({
		id = "shampoo",
		chance = 14,
		rarity = "Uncommon",
		text = "3 Bubble Shampoo",
		icon = "SupplyShampoo",
		supply = "BubbleShampoo",
		uses = 3,
	}),
	reward({
		id = "coinsBig",
		chance = 18,
		rarity = "Rare",
		text = "400 coins",
		icon = "Coins",
		coins = 400,
	}),
	reward({
		id = "crate",
		chance = 18,
		rarity = "Rare",
		text = "Bubble Crate",
		icon = "CrateBubble",
		crate = "normal",
		worth = 300,
	}),
	reward({
		id = "royalCrate",
		chance = 10,
		rarity = "Epic",
		text = "Royal Crate",
		icon = "CrateRoyal",
		crate = "good",
		worth = 600,
	}),
	reward({
		id = "dragon",
		chance = 6,
		rarity = "Epic",
		text = "Dragon pet",
		icon = "Dragon",
		pet = "Dragon",
		worth = 1500,
	}),
	reward({
		id = "blaze",
		chance = 2,
		rarity = "Legendary",
		text = "Blaze pet",
		icon = "Blaze",
		pet = "Blaze",
		worth = 4000,
	}),
}) :: { Reward }

-- (cosmeticCrates) The same table with the Cosmetic Crate's row, its chance taken from the small coins.
TownGiftRules.COSMETIC_REWARDS = (function(): { Reward }
	local list: { Reward } = {}
	for _, entry in TownGiftRules.REWARDS do
		if entry.id == "coinsSmall" then
			local less = table.clone(entry)
			less.chance -= CosmeticCrateRules.TOWN_CHANCE
			table.insert(list, table.freeze(less) :: Reward)
		else
			table.insert(list, entry)
		end
		if entry.id == "crate" then
			table.insert(
				list,
				reward({
					id = "cosmeticCrate",
					chance = CosmeticCrateRules.TOWN_CHANCE,
					rarity = "Rare",
					text = CosmeticCrateRules.NAME,
					icon = CosmeticCrateRules.ICON,
					cosmetic = 1,
					worth = CosmeticCrateRules.OVER,
				})
			)
		end
	end
	return table.freeze(list)
end)()

-- The table in play.
function TownGiftRules.rewards(cosmetic: boolean?): { Reward }
	local on = if cosmetic == nil then CosmeticCrateRules.on() else cosmetic
	return if on then TownGiftRules.COSMETIC_REWARDS else TownGiftRules.REWARDS
end

local RANK: { [string]: number } = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 }

function TownGiftRules.rank(rarity: string): number
	return RANK[rarity] or 1
end

-- Whether gifts may spawn: both switches on, inside the event's dates (`inDates`) and the ring placed. With `cosmetic`
-- (cosmeticCrates) the event and its dates do not matter.
function TownGiftRules.running(
	on: boolean,
	eventOn: boolean,
	inDates: boolean,
	ring: boolean,
	cosmetic: boolean?
): boolean
	return on and ring and (cosmetic == true or (eventOn and inDates))
end

-- How many gifts may stand at once with `active` active players.
function TownGiftRules.cap(active: number): number
	return math.clamp(math.floor(active) * TownGiftRules.PER_ACTIVE, 0, TownGiftRules.MAX_GIFTS)
end

-- Whether a player last moved at `movedAt` is active at `now`.
function TownGiftRules.active(movedAt: number?, now: number): boolean
	return movedAt ~= nil and now - movedAt < TownGiftRules.IDLE_SECONDS
end

-- Whether a gift `age` seconds old goes now, with a player within KEEP_NEAR (`near`) or not.
function TownGiftRules.expired(age: number, near: boolean): boolean
	if age >= TownGiftRules.HARD_LIFETIME then
		return true
	end
	return age >= TownGiftRules.LIFETIME and not near
end

export type Day = { day: number, count: number }

-- A save's townGifts, cleaned and moved to the UTC day of `now`: a new day starts the count again.
function TownGiftRules.today(raw: unknown, now: number): Day
	local day = now // 86400
	if type(raw) == "table" then
		local old = raw :: { [string]: unknown }
		local count = old.count
		if old.day == day and type(count) == "number" and count == count then
			return { day = day, count = math.clamp(math.floor(count), 0, TownGiftRules.DAILY_CAP) }
		end
	end
	return { day = day, count = 0 }
end

-- Why a player may not pick up a gift now, or nil when they may: "cap" (today's are all taken), "wait" (cooldown).
-- `quick` (switch giftNoWait, issue 3304): the wait is QUICK_COOLDOWN, so the next gift along opens at once.
function TownGiftRules.blocked(
	day: Day,
	lastClaim: number?,
	now: number,
	quick: boolean?
): ("cap" | "wait")?
	if day.count >= TownGiftRules.DAILY_CAP then
		return "cap"
	end
	local wait = if quick then TownGiftRules.QUICK_COOLDOWN else TownGiftRules.COOLDOWN
	if lastClaim ~= nil and now - lastClaim < wait then
		return "wait"
	end
	return nil
end

-- The reward a roll `r` in [0, 1) lands on, by the shown chances.
function TownGiftRules.pick(r: number, cosmetic: boolean?): Reward
	local list = TownGiftRules.rewards(cosmetic)
	local at = math.clamp(r, 0, 0.999999) * 100
	local sum = 0
	for _, entry in list do
		sum += entry.chance
		if at < sum then
			return entry
		end
	end
	return list[#list]
end

-- First gift (switch giftFirst, issue 3312). Derek, 2026-12-16: "script a good reward in their first crate to be at
-- least a crate or better". A player's first ever town gift rolls only from the table's crates and pets, by their
-- shown chances scaled to 100. The saved mark is the save's townGifts itself: nil until the first pickup, written
-- by the server on every pickup, so a save that already found a gift keeps the normal table and no new save field
-- is needed. Only while the pets switch is on (`petsOn`), so the crate can really be given. The server tells the
-- client that this gift was the first (the remote's fourth value), and that one pop-up's odds card shows the rule in
-- words (FIRST_NOTE) over the first gift's own chances (firstRows), the ones it was rolled with. Every later pop-up
-- shows the normal table. Free: it changes no paid crate.
TownGiftRules.FIRST_FLAG = "giftFirst"
TownGiftRules.FIRST_NOTE = "First gift: a crate or better"
TownGiftRules.FIRST_ICON = "CrateBubble"

-- Whether the first gift rule runs.
function TownGiftRules.firstOn(on: boolean, petsOn: boolean): boolean
	return on and petsOn
end

-- Whether a save's townGifts (`raw`) says this player never picked up a town gift.
function TownGiftRules.isFirst(raw: unknown): boolean
	return type(raw) ~= "table"
end

-- The rewards a first gift may be: every pet crate and pet of the table, in its order.
function TownGiftRules.firstRewards(): { Reward }
	local list = {}
	for _, entry in TownGiftRules.REWARDS do
		if entry.crate ~= nil or entry.pet ~= nil then
			table.insert(list, entry)
		end
	end
	return list
end

-- The first gift's reward for a roll `r` in [0, 1): the same chances as the table, among firstRewards only.
function TownGiftRules.pickFirst(r: number): Reward
	local list = TownGiftRules.firstRewards()
	local total = 0
	for _, entry in list do
		total += entry.chance
	end
	local at = math.clamp(r, 0, 0.999999) * total
	local sum = 0
	for _, entry in list do
		sum += entry.chance
		if at < sum then
			return entry
		end
	end
	return list[#list]
end

-- The first gift's chances in tenths of a percent, by reward id: each reward's share of firstRewards, rounded so
-- they add up to exactly 1000 (the largest leftovers get the spare tenths).
function TownGiftRules.firstTenths(): { [string]: number }
	local list = TownGiftRules.firstRewards()
	local total = 0
	for _, entry in list do
		total += entry.chance
	end
	local tenths: { [string]: number } = {}
	local order: { { id: string, rest: number } } = {}
	local used = 0
	for _, entry in list do
		local exact = entry.chance * 1000 / total
		local whole = math.floor(exact)
		tenths[entry.id] = whole
		used += whole
		table.insert(order, { id = entry.id, rest = exact - whole })
	end
	table.sort(
		order,
		function(a: { id: string, rest: number }, b: { id: string, rest: number }): boolean
			return a.rest > b.rest
		end
	)
	for index = 1, math.min(1000 - used, #order) do
		tenths[order[index].id] += 1
	end
	return tenths
end

-- (client) The height of one odds card row so `rows` rows with `gap` between fit in `room` px, at most `full`.
function TownGiftRules.rowHeight(rows: number, room: number, gap: number, full: number): number
	if rows < 1 then
		return full
	end
	return math.min(full, math.floor((room - gap * (rows - 1)) / rows))
end

-- The reward with `id`, or nil (the client checks what the server sent).
function TownGiftRules.byId(id: unknown): Reward?
	if type(id) ~= "string" then
		return nil
	end
	for _, entry in TownGiftRules.COSMETIC_REWARDS do -- every id there is, whatever the switch says
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- The info card's rows: picture, words and the chance as the card prints it.
export type OddsRow = { icon: string, text: string, rarity: Rarity, chance: string, pet: string? }
function TownGiftRules.oddsRows(cosmetic: boolean?): { OddsRow }
	local rows = {}
	for _, entry in TownGiftRules.rewards(cosmetic) do
		table.insert(rows, {
			icon = entry.icon,
			text = entry.text,
			rarity = entry.rarity,
			chance = `{entry.chance}%`,
			pet = entry.pet,
		})
	end
	return rows
end

-- (giftFirst) The info card's rows on a first gift's pop-up: the crates and pets with the chances that gift was
-- rolled with ("50%", "27.8%").
function TownGiftRules.firstRows(): { OddsRow }
	local tenths = TownGiftRules.firstTenths()
	local rows = {}
	for _, entry in TownGiftRules.firstRewards() do
		local t = tenths[entry.id]
		table.insert(rows, {
			icon = entry.icon,
			text = entry.text,
			rarity = entry.rarity,
			chance = if t % 10 == 0 then `{t // 10}%` else `{t // 10}.{t % 10}%`,
			pet = entry.pet,
		})
	end
	return rows
end

-- A point on the town's ground ring for the spawner to try: `a` and `b` in [0, 1) pick the angle and the distance
-- (spread evenly over the ring's area), around `centre`.
function TownGiftRules.ringPoint(centre: Vector3, a: number, b: number): Vector3
	local angle = a * math.pi * 2
	local inner2, outer2 = TownGiftRules.INNER ^ 2, TownGiftRules.OUTER ^ 2
	local radius = math.sqrt(inner2 + b * (outer2 - inner2))
	return centre + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

-- Whether `point` is at least MIN_GAP studs (flat) from every one of `others`.
function TownGiftRules.farEnough(point: Vector3, others: { Vector3 }): boolean
	for _, other in others do
		if
			Vector3.new(point.X - other.X, 0, point.Z - other.Z).Magnitude < TownGiftRules.MIN_GAP
		then
			return false
		end
	end
	return true
end

export type Stand = { at: Vector3, radius: number }

-- (giftClear) Whether `point` is at least STAND_CLEAR studs (flat) past every stand's body: `at` is the body's
-- middle and `radius` half its widest side.
function TownGiftRules.clearOfStands(point: Vector3, stands: { Stand }): boolean
	for _, stand in stands do
		local flat = Vector3.new(point.X - stand.at.X, 0, point.Z - stand.at.Z).Magnitude
		if flat < stand.radius + TownGiftRules.STAND_CLEAR then
			return false
		end
	end
	return true
end

-- Whether `feet` is within `studs` (flat) of `at`.
function TownGiftRules.within(feet: Vector3, at: Vector3, studs: number): boolean
	return Vector3.new(feet.X - at.X, 0, feet.Z - at.Z).Magnitude <= studs
end

-- (client) Whether a player whose feet are at `feet` sees the ! over a gift at `at`: always while outside their own
-- spa (`spa` is their plot's pivot, nil when they have none), else only within SIGHT. With `soft` (switch softMarks,
-- issue 3301; Derek 2026-12-16: "only ... if player is outside spa") never from inside the own spa. `roofed`
-- (doorMarks, issue 3518) is whether the own spa's roof is over the player; given, it decides inside in place of
-- SPA_RADIUS, so the ! shows right outside the doors.
function TownGiftRules.markerShown(
	feet: Vector3?,
	at: Vector3,
	spa: Vector3?,
	soft: boolean?,
	roofed: boolean?
): boolean
	if feet == nil then
		return false
	end
	local inside = if roofed ~= nil
		then roofed
		else spa ~= nil and TownGiftRules.within(feet, spa, TownGiftRules.SPA_RADIUS)
	if soft then
		return not inside
	end
	return not inside or TownGiftRules.within(feet, at, TownGiftRules.SIGHT)
end

-- (client, giftNoWait, issue 3304) Whether the ! may show at all for a player with `left` gifts left today (the
-- Player's LEFT_ATTRIBUTE; nil until the server has set it): never once today's are all found, until the next UTC
-- day gives them back. Derek, 2026-12-16: "when all gifts of the day are done have it no longer show exclamation
-- mark for that player until the next day refreshes them". With the switch off it always may.
function TownGiftRules.markerLeft(left: unknown, on: boolean): boolean
	if not on or type(left) ~= "number" then
		return true
	end
	return (left :: number) > 0
end

-- (server, giftNoWait) Whether a player at the day's limit who stands on gift `giftId` is told to come back
-- tomorrow now: on reaching a gift (`lastGift` is the one they were last told at, nil once they stepped away), and
-- again after CAP_AGAIN seconds if they stay on it. `since` is seconds since they were last told, nil for never.
function TownGiftRules.capSays(giftId: string, lastGift: string?, since: number?): boolean
	return lastGift ~= giftId or since == nil or since >= TownGiftRules.CAP_AGAIN
end

-- (client) The roll strip: `count` reward ids ending a few cards past `stop`, with the reward `won` at `stop`.
-- `r()` gives numbers in [0, 1). The cards beside the stop are never rarer than the reward won, so there is no near
-- miss (the same rule as the crate roll, RollRules).
function TownGiftRules.strip(
	won: Reward,
	count: number,
	stop: number,
	r: () -> number,
	cosmetic: boolean?
): { string }
	local ids = {}
	local plain = {}
	for _, entry in TownGiftRules.rewards(cosmetic) do
		if TownGiftRules.rank(entry.rarity) <= TownGiftRules.rank(won.rarity) then
			table.insert(plain, entry.id)
		end
	end
	for index = 1, count do
		if index == stop then
			table.insert(ids, won.id)
		elseif math.abs(index - stop) <= 1 then
			table.insert(ids, plain[math.clamp(math.floor(r() * #plain) + 1, 1, #plain)])
		else
			table.insert(ids, TownGiftRules.pick(r(), cosmetic).id)
		end
	end
	return ids
end

return TownGiftRules
