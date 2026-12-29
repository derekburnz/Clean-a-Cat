--!strict
-- HotelViewRules: what the Cat Hotel's stay card and room bubbles show (issue 1051, the UI half of issue 1049; Design-
-- Agent's spec, Design-Agent/cat-hotel/cat-hotel-spec.md). Behind catHotel, like HotelRules. The server sends the
-- hotel's state on the Hotel event (HotelRules.STATE_EVENT); this turns it into words and numbers:
--   * the guest at the desk, and the three stays it can book (1, 4 or 8 hours), each with its true pay for that guest
--     (HotelRules.pay) and its gift chances, always shown (rule 9's spirit: anything random shows its odds);
--   * each room: free, asleep with the time left, ready with its coins, or not built yet;
--   * "Collect all" with the coins every ready room pays (the bonus gift is extra, so it is not counted here).
-- Calm words only: no "hurry", nothing that counts down in red. No Robux anywhere in the hotel.
-- Pure, so tests/specs/HotelViewRules.spec.luau covers it; UI/HotelWindow and HotelController use it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local ClaimAllRules = require(script.Parent:WaitForChild("ClaimAllRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local HotelRules = require(script.Parent:WaitForChild("HotelRules"))

local HotelViewRules = {}

HotelViewRules.WINDOW = "Hotel"
HotelViewRules.TITLE = "Cat Hotel"
HotelViewRules.PROMPT = "Front desk"
HotelViewRules.FINE = "Stays count while you're away. Every guest leaves a thank-you gift."
-- (hotelBig) a short stay rolls nothing extra most of the time, so the small print stops promising a gift (Sync-Agent
-- in Studio, 2026-12-07)
HotelViewRules.FINE_BIG = "Stays count while you're away."
-- Suds, the first time the hotel opens (the spec's line)
HotelViewRules.SUDS_TITLE = "The Cat Hotel is open!"
HotelViewRules.SUDS_LINE = "Book a stay before you go. Guests pay you while you're away."

HotelViewRules.GIFT_WORDS = table.freeze({
	coins = "Bonus coins",
	bow = "Bow",
	crate = "Crate",
}) :: { [string]: string }

-- (hotelBig, issue 1860) What each rolled reward is called on the stay's card. Said as the thing the player gets,
-- not as a rule, because the words are read by children: "Coins twice", not "a 2x coin multiplier".
HotelViewRules.REWARD_WORDS = table.freeze({
	payFive = "Coins five times",
	crateRoyal = "Royal Crate",
	crateGarden = "Garden Crate",
	crateBubble = "Bubble Crate",
	supply3 = "3 spa supplies",
	payTwice = "Coins twice",
	none = "Just the coins",
}) :: { [string]: string }

export type State = {
	open: boolean,
	rooms: number,
	stays: { [string]: HotelRules.Stay },
	guest: HotelRules.Guest?,
	now: number, -- server os.time() when it was sent
	petMode: boolean?, -- (hotelPets) the player has a spare pet to send: `guest` is the one picked (withPets)
	spare: number?, -- (hotelPets) how many pets could go to a room now; with 2 or more the desk shows its arrows
}

export type Option = {
	hours: number,
	label: string, -- "4 hours"
	pay: number, -- coins for this guest
	chances: string, -- "Bonus coins 75% · Bow 18% · Crate 7%"
	-- (hotelBig, issue 1860) the four lengths in minutes. `minutes` is what the booking asks the server for, `best`
	-- the best reward the length can roll ("Royal Crate") for the card's one line, and `rolls` every reward it can
	-- roll with its percent, for the card's list. All nil with the switch off.
	minutes: number?,
	best: string?,
	rolls: { Chance }?,
}

-- (hotelBig) One reward a stay can roll, with its percent and the words the card shows.
export type Chance = { reward: string, percent: number, words: string }

export type Room = {
	room: number,
	status: string, -- "free" | "asleep" | "ready" | "locked"
	line: string, -- the room's words on the card
	bubble: string?, -- the words over its bed: the time left, or "+300"
	kind: string?, -- the cat in it
	rarity: string?,
	coins: number?, -- while ready
}

HotelViewRules.EMPTY = table.freeze({
	open = false,
	rooms = 0,
	stays = {},
	guest = nil,
	now = 0,
}) :: State

local function whole(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw == math.huge or raw == -math.huge then
		return nil
	end
	return math.floor(raw)
end

-- A state from the Hotel event's table, safe whatever arrives.
function HotelViewRules.clean(raw: unknown): State
	if type(raw) ~= "table" then
		return HotelViewRules.EMPTY
	end
	local t = raw :: any
	local guest: HotelRules.Guest? = nil
	if type(t.guest) == "table" and type(t.guest.kind) == "string" then
		local rarity = if type(t.guest.rarity) == "string" then t.guest.rarity else "Common"
		local found: HotelRules.Guest = {
			kind = t.guest.kind,
			rarity = rarity,
			lean = if t.lean == true then true else nil, -- (hotelPets) the server pays this guest as a Common pet
		}
		guest = found
	end
	local rooms = whole(t.rooms) or 0
	return {
		open = t.open == true,
		rooms = math.clamp(rooms, 0, HotelRules.MAX_ROOMS),
		stays = HotelRules.cleanStays(t.stays),
		guest = guest,
		now = whole(t.now) or 0,
	}
end

-- "1 hour", "4 hours".
function HotelViewRules.hoursText(hours: number): string
	return if hours == 1 then "1 hour" else `{hours} hours`
end

-- (hotelBig) "10 minutes", "1 hour", "8 hours": whole hours as hours, the rest as minutes, so the shortest stays
-- read as the short stays they are.
function HotelViewRules.minutesText(minutes: number): string
	if minutes >= 60 and minutes % 60 == 0 then
		return HotelViewRules.hoursText(minutes // 60)
	end
	return if minutes == 1 then "1 minute" else `{minutes} minutes`
end

-- (hotelBig) Every reward a stay of `minutes` can roll, rarest first, each with its percent and its words. `types`
-- is the crateTypes switch: without it the Garden and Royal crates fold into the Bubble Crate (HotelRules.rollList),
-- so the list stays true to what this server can actually give.
function HotelViewRules.rolls(minutes: number, types: boolean?): { Chance }
	local out: { Chance } = {}
	for _, chance in HotelRules.rollList(minutes, types) do
		table.insert(out, {
			reward = chance.reward,
			percent = chance.percent,
			words = HotelViewRules.REWARD_WORDS[chance.reward] or chance.reward,
		})
	end
	return out
end

-- (hotelBig) The card's chance list, one reward a line, in the order rolls gives them: "Coins twice 15%". One a
-- line, because four cards across leave no room to read two chances side by side on a phone.
function HotelViewRules.rollLines(rolls: { Chance }): string
	local parts: { string } = {}
	for _, chance in rolls do
		table.insert(parts, `{chance.words} {chance.percent}%`)
	end
	return table.concat(parts, "\n")
end

-- (hotelBig) The best reward a stay of `minutes` can roll, for the card's single line: the rarest one that is an
-- extra, so "Just the coins" is never called the best thing a stay can bring. Nil when it can bring nothing extra.
function HotelViewRules.bestRoll(minutes: number, types: boolean?): string?
	for _, chance in HotelViewRules.rolls(minutes, types) do
		if chance.reward ~= "none" then
			return chance.words
		end
	end
	return nil
end

-- Time left, calm: "3h 12m", "12m", "under 1m". Never seconds.
function HotelViewRules.leftText(seconds: number): string
	if seconds < 60 then
		return "under 1m"
	end
	local minutes = math.floor(seconds / 60)
	local hours = math.floor(minutes / 60)
	minutes -= hours * 60
	if hours > 0 then
		return if minutes > 0 then `{hours}h {minutes}m` else `{hours}h`
	end
	return `{minutes}m`
end

-- The gift chances of a stay of `hours`, in HotelRules.GIFTS order: the first on its own line, the rest on the next
-- ("Bonus coins 75%\nBow 18% · Crate 7%"), so no chance is split across two lines on a phone.
function HotelViewRules.chancesText(hours: number): string
	local chances = HotelRules.GIFT_CHANCES[hours] or HotelRules.GIFT_CHANCES[1]
	local parts: { string } = {}
	for _, gift in HotelRules.GIFTS do
		table.insert(parts, `{HotelViewRules.GIFT_WORDS[gift] or gift} {chances[gift]}%`)
	end
	local first = table.remove(parts, 1) or ""
	return if #parts > 0 then `{first}\n{table.concat(parts, " · ")}` else first
end

-- (switch hotelPets, issue 2001) The state with one of the player's own spare pets as the desk's guest. `pets` is the
-- player's pets and `pick` the id of the pet chosen with the desk's arrows; a pick that cannot go to a room now (it
-- is asleep, in a slot, or gone) falls back to the first spare pet, which is the one that pays best. With no spare
-- pet the state keeps the server's own guest (a cat, paid lean). Gives a new state; `state` is left as it is.
function HotelViewRules.withPets(state: State, pets: { CrateRules.Pet }, pick: number?): State
	local spare = HotelRules.spare(pets, state.stays)
	local chosen: CrateRules.Pet? = spare[1]
	for _, pet in spare do
		if pet.id == pick then
			chosen = pet
			break
		end
	end
	local out = table.clone(state)
	out.spare = #spare
	if chosen == nil then
		-- no spare pet: the server's guest cat waits as before (its stay is lean), so the desk is never a dead end
		out.petMode = nil
		return out
	end
	out.petMode = true
	out.guest = {
		kind = chosen.kind,
		rarity = CrateRules.rarityOf(chosen.kind) or "Common",
		pet = chosen.id,
		star = chosen.star,
	}
	return out
end

-- (hotelPets) The id of the spare pet `by` places after the one picked (1: the next, -1: the one before), going
-- round at the ends. nil with no spare pet.
function HotelViewRules.stepPet(
	state: State,
	pets: { CrateRules.Pet },
	pick: number?,
	by: number
): number?
	local spare = HotelRules.spare(pets, state.stays)
	if #spare == 0 then
		return nil
	end
	local at = 1
	for index, pet in spare do
		if pet.id == pick then
			at = index
			break
		end
	end
	return spare[(at - 1 + by) % #spare + 1].id
end

-- (hotelPets) Whether the desk's face is a "next pet" button: only while a pet can be booked and there is another
-- pet to show.
function HotelViewRules.canStepPet(state: State): boolean
	return state.petMode == true
		and (state.spare or 0) > 1
		and HotelViewRules.bookRoom(state) ~= nil
end

-- (hotelPets) How many of the pets `ids` are asleep in the hotel (`away` is HotelRules.away), for the Pets window's
-- mark on their tile.
function HotelViewRules.asleep(ids: { number }, away: { [number]: boolean }): number
	local count = 0
	for _, id in ids do
		if away[id] then
			count += 1
		end
	end
	return count
end

-- (hotelPets) The coins a stay of `minutes` pays `guest` before any reward: a pet by its rarity and stars, a cat (or
-- nobody: a Common cat, so the card still shows a pay) by its rarity.
function HotelViewRules.payFor(guest: HotelRules.Guest?, minutes: number, big: boolean?): number
	if guest and guest.pet ~= nil then
		return HotelRules.petPay(minutes, guest.rarity, guest.star or 1)
	end
	if guest and guest.lean then
		return HotelRules.leanPay(minutes)
	end
	return HotelRules.payMinutes(minutes, if guest then guest.rarity else "Common", big)
end

-- The three stays for `guest` (or for a Common guest when none waits, so the card still shows the pay). With
-- `big` (switch hotelBig) the four lengths in minutes instead, each with its own reward list; `types` is crateTypes.
function HotelViewRules.options(
	guest: HotelRules.Guest?,
	big: boolean?,
	types: boolean?
): { Option }
	local rarity = if guest then guest.rarity else "Common"
	local out: { Option } = {}
	if big then
		for _, minutes in HotelRules.MINUTES do
			table.insert(out, {
				hours = minutes / 60,
				minutes = minutes,
				label = HotelViewRules.minutesText(minutes),
				pay = HotelViewRules.payFor(guest, minutes, true),
				chances = "",
				best = HotelViewRules.bestRoll(minutes, types),
				rolls = HotelViewRules.rolls(minutes, types),
			})
		end
		return out
	end
	for _, hours in HotelRules.HOURS do
		table.insert(out, {
			hours = hours,
			label = HotelViewRules.hoursText(hours),
			pay = HotelRules.pay(hours, rarity),
			chances = HotelViewRules.chancesText(hours),
		})
	end
	return out
end

-- The room a booking goes to now, or nil (no guest, or every open room has one).
function HotelViewRules.bookRoom(state: State): number?
	if not state.open or state.guest == nil then
		return nil
	end
	return HotelRules.freeRoom(state.stays, state.rooms)
end

-- (hotelPets) What the desk says while the rooms take the player's own pets.
HotelViewRules.PET_LINE = "%s can stay here"

-- The words over the desk on the card: who waits, or why nobody does.
function HotelViewRules.guestLine(state: State): string
	local guest = state.guest
	if guest and guest.pet ~= nil and HotelViewRules.bookRoom(state) then
		return string.format(HotelViewRules.PET_LINE, CatRules.displayName(guest.kind))
	end
	if guest and HotelViewRules.bookRoom(state) then
		return `{CatRules.displayName(guest.kind)} would like a room`
	end
	if HotelRules.freeRoom(state.stays, state.rooms) == nil then
		return "Every room has a guest"
	end
	return "A guest will be here soon"
end

-- Each of the four rooms at server time `now`. `big` is HotelRules.bigHere: a ready room shows the coins the server
-- will really pay (HotelRules.payStay), which for the new lengths are not the old hour pay.
function HotelViewRules.rooms(state: State, now: number, big: boolean?): { Room }
	local out: { Room } = {}
	for room = 1, HotelRules.MAX_ROOMS do
		local stay = state.stays[tostring(room)]
		if stay then
			if now >= stay.endsAt then
				local coins = HotelRules.payStay(stay, big)
				table.insert(out, {
					room = room,
					status = "ready",
					line = `Ready · +{coins}`,
					bubble = `+{coins}`,
					kind = stay.kind,
					rarity = stay.rarity,
					coins = coins,
				})
			else
				local left = HotelViewRules.leftText(stay.endsAt - now)
				table.insert(out, {
					room = room,
					status = "asleep",
					line = `Asleep · {left}`,
					bubble = left,
					kind = stay.kind,
					rarity = stay.rarity,
				})
			end
		elseif room > state.rooms then
			table.insert(out, {
				room = room,
				status = "locked",
				line = "Build it on the Build board",
			})
		else
			table.insert(out, { room = room, status = "free", line = "Free" })
		end
	end
	return out
end

-- (switch hotelRooms, issue 1860; Derek 2026-12-06: "the rooms in the cat menu are shown pretty poorly make it way
-- more obvious"; Design-Agent's window in cat-hotel-2.md.) The window as pictures: one big card a room with the cat's
-- face, the time left and a bar that fills, or its coins and a green Claim; an empty room is a "+", a locked one a
-- lock with its price. A waiting guest's four stays are four buttons, each a clock with the length, a coin with the
-- pay and the best reward's picture with its percent; the round odds button opens every stay's full list. Needs
-- hotelBig where the bigger hotel is (HotelRules.bigHere). Client only.
HotelViewRules.ROOMS_FLAG = "hotelRooms"

function HotelViewRules.roomsOn(isOn: (flag: string) -> boolean): boolean
	return isOn(HotelViewRules.ROOMS_FLAG) and HotelRules.bigHere(isOn)
end

-- (hotelRooms) A reward's words short enough for a narrow list column at the smallest text.
HotelViewRules.REWARD_SHORT = table.freeze({
	payFive = "Coins x5",
	crateRoyal = "Royal Crate",
	crateGarden = "Garden Crate",
	crateBubble = "Bubble Crate",
	supply3 = "3 supplies",
	payTwice = "Coins x2",
	none = "Just coins",
}) :: { [string]: string }

-- (hotelRooms) The Icons name of a reward's picture. "none" has no picture.
HotelViewRules.REWARD_ICONS = table.freeze({
	payFive = "Coins",
	crateRoyal = "Crate",
	crateGarden = "Crate",
	crateBubble = "Crate",
	supply3 = "SupplyShampoo",
	payTwice = "Coins",
}) :: { [string]: string }

-- (cratePics) The crate kind behind each crate reward, for its picture (CrateRules.icon).
HotelViewRules.REWARD_CRATES = table.freeze({
	crateRoyal = "good",
	crateGarden = "garden",
	crateBubble = "normal",
}) :: { [string]: string }

-- (hotelRooms) A stay's length on its clock: "10m", "30m", "1h", "8h", "1h 30m".
function HotelViewRules.clockText(minutes: number): string
	local hours = minutes // 60
	local rest = minutes % 60
	if hours > 0 then
		return if rest > 0 then `{hours}h {rest}m` else `{hours}h`
	end
	return `{rest}m`
end

-- (hotelRooms) Coins short enough for a small button: 950, 1.2K, 12K, 1.5M. Never rounds up, so it never promises
-- more than the stay pays.
function HotelViewRules.coinsShort(coins: number): string
	local function cut(value: number, unit: string): string
		local tenths = math.floor(value * 10) / 10
		if tenths >= 10 or tenths % 1 == 0 then
			return `{math.floor(tenths)}{unit}`
		end
		return string.format("%.1f%s", tenths, unit)
	end
	if coins >= 1000000 then
		return cut(coins / 1000000, "M")
	elseif coins >= 10000 then
		return cut(coins / 1000, "K")
	end
	return tostring(math.floor(coins))
end

export type StayCard = {
	minutes: number,
	clock: string, -- "10m"
	pay: number, -- coins for this guest
	payText: string, -- "150", "12K"
	bestIcon: string?, -- the Icons name of the best reward's picture, nil when the stay can bring nothing extra
	bestPercent: number?,
	lines: { string }, -- every reward with its percent, rarest first: "Royal Crate 6%"
}

-- (hotelRooms) The four stay buttons for `guest` (a Common guest when none waits). `types` is crateTypes.
function HotelViewRules.stayCards(guest: HotelRules.Guest?, types: boolean?): { StayCard }
	local out: { StayCard } = {}
	for _, minutes in HotelRules.MINUTES do
		local pay = HotelViewRules.payFor(guest, minutes, true)
		local card: StayCard = {
			minutes = minutes,
			clock = HotelViewRules.clockText(minutes),
			pay = pay,
			payText = HotelViewRules.coinsShort(pay),
			lines = {},
		}
		for _, chance in HotelRules.rollList(minutes, types) do
			local words = HotelViewRules.REWARD_SHORT[chance.reward] or chance.reward
			table.insert(card.lines, `{words} {chance.percent}%`)
			if card.bestIcon == nil and chance.reward ~= "none" then
				-- (cratePics, issue 1937) a crate reward shows its crate type's own picture
				local crate: string? = HotelViewRules.REWARD_CRATES[chance.reward]
				card.bestIcon = if crate
					then CrateRules.icon(crate)
					else HotelViewRules.REWARD_ICONS[chance.reward]
				card.bestPercent = chance.percent
			end
		end
		table.insert(out, card)
	end
	return out
end

export type RoomCard = {
	room: number,
	status: string, -- "free" | "asleep" | "ready" | "locked"
	next: boolean, -- the free room the waiting guest's booking goes to
	kind: string?,
	rarity: string?,
	left: string?, -- asleep: "19m", "6h 59m"
	done: number?, -- asleep: how much of the stay is over, 0 to 1, for the bar
	coins: number?, -- ready
	coinsText: string?, -- ready: "+1125", "+12K"
}

-- (hotelRooms) Each room as its card at server time `now`. `big` as HotelViewRules.rooms.
function HotelViewRules.roomCards(state: State, now: number, big: boolean?): { RoomCard }
	local nextRoom = HotelViewRules.bookRoom(state)
	local out: { RoomCard } = {}
	for _, room in HotelViewRules.rooms(state, now, big) do
		local card: RoomCard = {
			room = room.room,
			status = room.status,
			next = room.status == "free" and room.room == nextRoom,
			kind = room.kind,
			rarity = room.rarity,
		}
		local stay = state.stays[tostring(room.room)]
		if room.status == "asleep" and stay then
			local length = HotelRules.minutesOf(stay) * 60
			card.left = HotelViewRules.leftText(stay.endsAt - now)
			card.done = if length > 0 then math.clamp(1 - (stay.endsAt - now) / length, 0, 1) else 0
		elseif room.status == "ready" then
			card.coins = room.coins or 0
			card.coinsText = `+{HotelViewRules.coinsShort(room.coins or 0)}`
		end
		table.insert(out, card)
	end
	return out
end

-- (hotelRooms) Claim all shows with enough rooms ready (ClaimAllRules.least: two, or one with claimAllOne on).
function HotelViewRules.claimAllText(
	state: State,
	now: number,
	big: boolean?,
	isOn: (flag: string) -> boolean
): string?
	local count, coins = HotelViewRules.ready(state, now, big)
	if count < ClaimAllRules.least(isOn) then
		return nil
	end
	return `Claim all · {coins} coins`
end

-- How many rooms are ready and the coins they pay together (without the gifts).
function HotelViewRules.ready(state: State, now: number, big: boolean?): (number, number)
	local count, coins = 0, 0
	for _, room in HotelViewRules.rooms(state, now, big) do
		if room.status == "ready" then
			count += 1
			coins += room.coins or 0
		end
	end
	return count, coins
end

-- The Collect all button's words, or nil to hide it.
function HotelViewRules.collectText(state: State, now: number, big: boolean?): string?
	local count, coins = HotelViewRules.ready(state, now, big)
	if count == 0 then
		return nil
	end
	return `Collect all · {coins} coins`
end

return HotelViewRules
