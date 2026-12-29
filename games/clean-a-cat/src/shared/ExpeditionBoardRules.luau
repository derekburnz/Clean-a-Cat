--!strict
-- ExpeditionBoardRules: what the reworked Expedition Desk window shows (issue 3571, switch expeditionBoard, needs
-- hotelExpeditions; spec docs/design/clean-a-cat/features/pet-expeditions.md, "Board rework"). Derek 2026-12-19:
-- "expeditions menu system needs a rework ... how expedition systems work mobiles games do them ... some of the reward
-- details are not described well". Laid out like the mobile expedition boards (crews on top with a time bar and
-- Collect on the card, big expedition cards that show their rewards before a tap, a crew page with every reward in
-- full words, each pet's share of the chance, Send again after a result). Pure: worked out from the server's state and
-- the player's pets so the window only draws; tests/specs/ExpeditionBoardRules.spec.luau.
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(script.Parent:WaitForChild("ExpeditionViewRules"))
local HotelRules = require(script.Parent:WaitForChild("HotelRules"))

local ExpeditionBoardRules = {}

ExpeditionBoardRules.FLAG = "expeditionBoard"

-- Is the board on here: its switch and the expeditions' own.
function ExpeditionBoardRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionBoardRules.FLAG) and ExpeditionRules.on(isOn)
end

-- (switch crewBackWord, issue 4870) A win counts only at Collect, so a crew that is back and not collected leaves the
-- next expedition at "0/3 wins" on every join, which read as wins that were lost (issue 4721). With it on, the back
-- crew's card and the locked card after it both say to collect.
ExpeditionBoardRules.BACK_FLAG = "crewBackWord"
ExpeditionBoardRules.BACK_WORD = "Back! Tap Collect"
ExpeditionBoardRules.BACK_SURE_WORD = "Collect your win!" -- a crew that cannot miss (firstSure)

-- (switch tripFull, issue 5195) Every crew is out, back and uncollected ones too: an expedition card says so on a tap and
-- the pick pets page stays shut.
ExpeditionBoardRules.FULL_FLAG = "tripFull"
ExpeditionBoardRules.FULL_WORD = "Full"

function ExpeditionBoardRules.full(
	view: ExpeditionViewRules.View,
	isOn: (flag: string) -> boolean
): boolean
	return isOn(ExpeditionBoardRules.FULL_FLAG)
		and ExpeditionRules.freeSlot({ wins = view.wins, crews = view.crews }) == nil
end

-- Each expedition's look: the picture (an approved Icons name), the card's colour, how many paws of difficulty and
-- the difficulty word. `picture` is the theme's own art (issue 3622: a cat in the explorer hat in a garden, at a fish
-- stall, on a roof under the moon, on a cloud island); `icon` is the stand-in drawn until its group upload lands.
export type Theme = {
	icon: string,
	picture: string,
	colour: string,
	ink: string,
	paws: number,
	level: string,
}
ExpeditionBoardRules.THEMES = table.freeze({
	easy = table.freeze({
		icon = "ShopBuildGarden",
		picture = "ExpeditionGarden",
		colour = "DDF5D2",
		ink = "2E6B2A",
		paws = 1,
		level = "Easy",
	}),
	medium = table.freeze({
		icon = "ShopBuildFishTank",
		picture = "ExpeditionFish",
		colour = "D6EEFB",
		ink = "1F5E84",
		paws = 2,
		level = "Medium",
	}),
	hard = table.freeze({
		icon = "Home",
		picture = "ExpeditionRooftops",
		colour = "E3DDF7",
		ink = "3E3A7A",
		paws = 3,
		level = "Hard",
	}),
	extreme = table.freeze({
		icon = "Sparkle",
		picture = "ExpeditionCloud",
		colour = "FFF0C9",
		ink = "8F5A00",
		paws = 4,
		level = "Extreme",
	}),
}) :: { [string]: Theme }

function ExpeditionBoardRules.theme(key: string): Theme
	return ExpeditionBoardRules.THEMES[key] or ExpeditionBoardRules.THEMES.easy
end

-- The picture to draw for `name`: a theme's stand-in becomes its own art once `has` says that art has an id.
function ExpeditionBoardRules.picture(name: string, has: (name: string) -> boolean): string
	for _, theme in ExpeditionBoardRules.THEMES do
		if theme.icon == name and has(theme.picture) then
			return theme.picture
		end
	end
	return name
end

-- One bonus reward as the player reads it: a picture, a name with its amount, one line of what it is, its percent.
export type RewardRow = {
	reward: string,
	icon: string,
	title: string,
	detail: string,
	percent: number,
}

-- The words and picture of bonus `reward`. `nextBow` is the bow a bow roll gives now (nil: the server gives a Bubble
-- Crate instead, ExpeditionRules.bowOrCrate), so the row names what really comes.
function ExpeditionBoardRules.rewardWords(
	reward: string,
	nextBow: string?
): (string, string, string)
	if reward == "supply" then
		return "SupplyShampoo", `Spa supply x{HotelRules.SUPPLY_USES}`, "A random supply, 3 uses"
	elseif reward == "crate" then
		return "CrateBubble", "Bubble Crate", "Opens into 1 pet"
	elseif reward == "bow" then
		if nextBow then
			return BuildViewRules.bowIcon(nextBow), `{nextBow} bow`, "Your next bow, to keep"
		end
		return "CrateBubble", "Bubble Crate", "You have every bow"
	elseif reward == "goodCrate" then
		return "CrateRoyal", "Royal Crate", "Rarer pets inside"
	end
	return "Coins", "Nothing extra", "Just the coins"
end

-- The bonus rows of `expedition` in roll order (the same walk as the server's roll), zero rows left out.
function ExpeditionBoardRules.rewardRows(
	expedition: ExpeditionRules.Expedition,
	nextBow: string?
): { RewardRow }
	local out: { RewardRow } = {}
	for _, row in ExpeditionRules.oddsRows(expedition) do
		local icon, title, detail = ExpeditionBoardRules.rewardWords(row.reward, nextBow)
		table.insert(out, {
			reward = row.reward,
			icon = icon,
			title = title,
			detail = detail,
			percent = row.percent,
		})
	end
	return out
end

-- The pictures a board card shows under its coins: each bonus that is a real item, in roll order.
function ExpeditionBoardRules.bonusIcons(
	expedition: ExpeditionRules.Expedition,
	nextBow: string?
): { string }
	local out: { string } = {}
	for _, row in ExpeditionBoardRules.rewardRows(expedition, nextBow) do
		if row.reward ~= "none" and not table.find(out, row.icon) then
			table.insert(out, row.icon)
		end
	end
	return out
end

-- What a miss pays, in one line: the coins, and that no pet is lost.
function ExpeditionBoardRules.missLine(
	expedition: ExpeditionRules.Expedition,
	short: boolean?
): string
	local coins = ExpeditionRules.pay(expedition, false)
	-- (menuTidy, issue 4372) short enough for the smallest phone's card, where "safe" was cut
	return if short
		then `Miss: {coins} coins, pets stay safe`
		else `Miss: {coins} coins, pets come home safe`
end

-- A coin amount with a thousands comma: 5,000.
function ExpeditionBoardRules.coinText(coins: number): string
	local whole = tostring(math.floor(coins))
	local out = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

export type Card = {
	key: string,
	name: string,
	level: string,
	paws: number,
	time: string,
	coins: string,
	icon: string,
	colour: string,
	ink: string,
	bonus: { string },
	locked: boolean,
	lockText: string?, -- "Win Easy" or "Collect Easy" (the card before's word), above a bar "1/3 wins"
	have: number, -- wins toward the unlock
	needWins: number,
	away: boolean, -- a crew is on this one now
}

-- The four board cards, in order. `backNow`: (crewBackWord) the server's time, to name a crew that is back on the locked
-- card its win counts for; nil while the switch is off.
function ExpeditionBoardRules.cards(view: ExpeditionViewRules.View, backNow: number?): { Card }
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	local out: { Card } = {}
	for i, entry in ExpeditionRules.LIST do
		local theme = ExpeditionBoardRules.theme(entry.key)
		local locked = not ExpeditionRules.unlocked(state, entry.key)
		local before = ExpeditionRules.LIST[i - 1]
		local have = if before
			then math.min(view.wins[before.key] or 0, ExpeditionRules.WINS_TO_UNLOCK)
			else 0
		local away, waiting = false, false
		for _, crew in view.crews do
			if crew.key == entry.key then
				away = true
			end
			if before and crew.key == before.key and backNow and crew.endsAt <= backNow then
				waiting = true
			end
		end
		table.insert(out, {
			key = entry.key,
			name = entry.name,
			level = theme.level,
			paws = theme.paws,
			time = ExpeditionViewRules.timeText(entry.minutes * 60),
			coins = ExpeditionBoardRules.coinText(entry.coins),
			icon = theme.icon,
			colour = theme.colour,
			ink = theme.ink,
			bonus = ExpeditionBoardRules.bonusIcons(entry, view.nextBow),
			locked = locked,
			lockText = if locked and before
				then `{if waiting then "Collect" else "Win"} {ExpeditionBoardRules.theme(before.key).level}`
				else nil,
			have = have,
			needWins = ExpeditionRules.WINS_TO_UNLOCK,
			away = away,
		})
	end
	return out
end

export type CrewCard = {
	slot: string,
	free: boolean,
	key: string?,
	name: string,
	icon: string,
	colour: string,
	pets: { number },
	progress: number, -- 0 to 1 of the time gone
	line: string,
	ready: boolean,
}

-- The two crew cards: a crew away with its time bar, a crew back (Collect on its card), or a free crew. `sayCollect`:
-- the switch crewBackWord.
function ExpeditionBoardRules.crewCards(
	view: ExpeditionViewRules.View,
	now: number,
	sayCollect: boolean?
): { CrewCard }
	local out: { CrewCard } = {}
	for slot = 1, ExpeditionRules.SLOTS do
		local crew = view.crews[tostring(slot)]
		local expedition = if crew then ExpeditionRules.get(crew.key) else nil
		if crew and expedition then
			local theme = ExpeditionBoardRules.theme(expedition.key)
			local total = math.max(crew.endsAt - crew.startAt, 1)
			local left = crew.endsAt - now
			local back = "Back!"
			if sayCollect then
				back = if crew.sure
					then ExpeditionBoardRules.BACK_SURE_WORD
					else ExpeditionBoardRules.BACK_WORD
			end
			table.insert(out, {
				slot = tostring(slot),
				free = false,
				key = expedition.key,
				name = expedition.name,
				icon = theme.icon,
				colour = theme.colour,
				pets = table.clone(crew.pets),
				progress = math.clamp(1 - left / total, 0, 1),
				line = if left <= 0 then back else `{ExpeditionViewRules.timeText(left)} left`,
				ready = left <= 0,
			})
		else
			table.insert(out, {
				slot = tostring(slot),
				free = true,
				key = nil,
				name = `Crew {slot}`,
				icon = "OutfitExplorerPack", -- the paws mean difficulty on the trip cards (issue 3719)
				colour = "FFF6F0",
				pets = {},
				progress = 0,
				line = "Free: pick a trip",
				ready = false,
			})
		end
	end
	return out
end

-- How many crews are back and waiting to be collected.
function ExpeditionBoardRules.readyCount(view: ExpeditionViewRules.View, now: number): number
	local count = 0
	for _, card in ExpeditionBoardRules.crewCards(view, now) do
		if card.ready then
			count += 1
		end
	end
	return count
end

-- What one pet adds to `expedition`'s chance, in whole percent, at most 100: the picker's "+25%".
function ExpeditionBoardRules.share(
	pet: CrateRules.Pet,
	expedition: ExpeditionRules.Expedition,
	sure: boolean? -- (firstSure, issue 4234) a crew that cannot miss: any one pet brings it to 100
): number
	if sure then
		return 100
	end
	local points = ExpeditionRules.POINTS[CrateRules.rarityOf(pet.kind) or ""] or 0
	return math.clamp(math.floor(100 * points / expedition.need), 0, 100)
end

export type Need = { text: string, met: boolean }

-- The rarity the crew must hold, as a chip that ticks once a pet of it is in: nil for an expedition with none.
function ExpeditionBoardRules.need(
	expedition: ExpeditionRules.Expedition,
	crew: { CrateRules.Pet }
): Need?
	if expedition.requires == nil then
		return nil
	end
	return {
		text = `Needs {expedition.requires} or better`,
		met = ExpeditionRules.meetsRequirement(expedition, crew),
	}
end

-- The chance bar's colour step: "full" at 100, "good" from 60, "low" under it (green, butter, pink).
function ExpeditionBoardRules.chanceLook(chance: number): string
	if chance >= 100 then
		return "full"
	elseif chance >= 60 then
		return "good"
	end
	return "low"
end

-- Send again: the last crew sent to `key`, if every pet of it may go there now (spare, a crew slot free, unlocked,
-- the rarity held). The ids to send, or nil.
function ExpeditionBoardRules.sendAgain(
	view: ExpeditionViewRules.View,
	key: string?,
	ids: { number }?,
	pets: { CrateRules.Pet }
): { number }?
	local expedition = if key then ExpeditionRules.get(key) else nil
	if expedition == nil or ids == nil or #ids == 0 then
		return nil
	end
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	local ok = ExpeditionRules.canStart(state, expedition, ids, pets, nil)
	return if ok then table.clone(ids) else nil
end

export type Result = {
	key: string,
	name: string,
	success: boolean,
	coins: string,
	reward: string,
	icon: string?,
	title: string, -- "Success!" or "Not this time"
	line: string, -- what came home
	pets: { number },
}

-- The result card of a crew that checked in: `reward` and `words` as the server sent them.
function ExpeditionBoardRules.result(
	key: string,
	success: boolean,
	coins: number,
	reward: string,
	words: string,
	pets: { number }
): Result?
	local expedition = ExpeditionRules.get(key)
	if expedition == nil then
		return nil
	end
	local icon: string? = nil
	if success and reward ~= "none" then
		icon = ExpeditionBoardRules.rewardWords(reward, nil)
		if reward == "bow" then
			icon = "Bow"
		end
	end
	return {
		key = key,
		name = expedition.name,
		success = success,
		coins = ExpeditionBoardRules.coinText(coins),
		reward = reward,
		icon = icon,
		title = if success then "Success!" else "Not this time",
		line = if success
			then (if reward == "none"
				then "Just the coins this time"
				else words:sub(1, 1):upper() .. words:sub(2))
			else "The pets are home safe",
		pets = table.clone(pets),
	}
end

return ExpeditionBoardRules
