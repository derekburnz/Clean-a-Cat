--!strict
-- CatPassViewRules: what the CatPass window (UI/CatPassWindow, issue 1883) shows, from CatPassRules and the State the
-- server sends. One column per level: the free reward on top and the paid one under it, each a big picture with a
-- few words. A reward that waits has a green Claim, a claimed one a tick, and a paid one not bought a small lock.
-- For young players: the days left are a plain number beside a calendar picture (no clock, no "hurry" words), and
-- the paid track is shown once, quietly, under the free one. Pure, so tests/specs/CatPassViewRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))

local CatPassViewRules = {}

CatPassViewRules.WINDOW = "CatPass"
CatPassViewRules.TITLE = "CatPass"
CatPassViewRules.FREE_LABEL = "Free"
CatPassViewRules.PAID_LABEL = "Plus"
CatPassViewRules.CLAIM = "Claim"
CatPassViewRules.CLAIM_ALL = "Claim all"

-- A cell's state.
CatPassViewRules.WAITS = "waits" -- reached and not claimed: the green Claim
CatPassViewRules.GOT = "got" -- claimed: a tick
CatPassViewRules.AHEAD = "ahead" -- not reached yet: drawn quietly
CatPassViewRules.SHUT = "shut" -- the paid track is not bought: a small lock

export type Cell = {
	icon: string, -- a UI Icons key
	words: string, -- a few words under the picture
	state: string,
	crate: string?, -- the crate kind when the reward is a crate, for its chance list
	says: string, -- the whole reward in words, for the tile's hint
}

export type Column = {
	level: number,
	reached: boolean,
	free: Cell,
	paid: Cell,
}

type IsOn = (flag: string) -> boolean

local SUPPLY_WORDS = table.freeze({
	BubbleShampoo = "Shampoo",
	SpeedySoap = "Soap",
	SilkRibbon = "Ribbon",
	CatnipBomb = "Bombs",
}) :: { [string]: string }

local CREDIT_WORDS = table.freeze({ "2 min", "1 h", "4 h", "12 h", "any" }) :: { string }

-- The crate's name as the game says it now (the "good" crate's name follows oddsLook).
local function crateName(kind: string, isOn: IsOn?): string
	if kind == "good" then
		return CrateRules.goodName(isOn)
	end
	return "Crate"
end

-- A few words for a tile: "200", "5 Shampoo", "Crate", "Finish 1 h", "Bow tie".
function CatPassViewRules.words(reward: CatPassRules.Reward, isOn: IsOn?): string
	local kind = reward.kind
	local count = reward.count or 1
	if kind == "coins" then
		return tostring(reward.coins or 0)
	elseif kind == "supply" then
		return `{count} {SUPPLY_WORDS[reward.item or ""] or "supplies"}`
	elseif kind == "crate" then
		return crateName(reward.crate or "", isOn)
	elseif kind == "credit" then
		local time = CREDIT_WORDS[reward.tier or 0] or ""
		return if count > 1 then `{count}x Finish {time}` else `Finish {time}`
	elseif kind == "pet" then
		return if (reward.star or 1) > 1
			then `{reward.item} {reward.star} stars`
			else reward.item or ""
	end
	return reward.text
end

-- The whole reward in words, for the hint a tile says: "200 coins", "Crate", "Pompom, 2 stars and Gold frame".
function CatPassViewRules.says(reward: CatPassRules.Reward, isOn: IsOn?): string
	local text = if reward.kind == "crate" then crateName(reward.crate or "", isOn) else reward.text
	if reward.also then
		text ..= ` and {CatPassViewRules.says(reward.also, isOn)}`
	end
	return text
end

local function cell(reward: CatPassRules.Reward, state: string, isOn: IsOn?): Cell
	return {
		icon = reward.icon,
		words = CatPassViewRules.words(reward, isOn),
		state = state,
		crate = if reward.kind == "crate" then reward.crate else nil,
		says = CatPassViewRules.says(reward, isOn),
	}
end

-- The 30 columns of `state`'s season; an empty list for a season this client does not know.
function CatPassViewRules.columns(state: CatPassRules.State, isOn: IsOn?): { Column }
	local season = CatPassRules.season(state.season)
	local out: { Column } = {}
	if season == nil then
		return out
	end
	local free = CatPassRules.rewards(season, CatPassRules.FREE)
	local paid = CatPassRules.rewards(season, CatPassRules.PAID)
	for level = 1, CatPassRules.LEVELS do
		local key = tostring(level)
		local reached = level <= state.level
		local freeState = if state.free[key]
			then CatPassViewRules.GOT
			elseif reached then CatPassViewRules.WAITS
			else CatPassViewRules.AHEAD
		local paidState = if state.paid[key]
			then CatPassViewRules.GOT
			elseif not state.owned then CatPassViewRules.SHUT
			elseif reached then CatPassViewRules.WAITS
			else CatPassViewRules.AHEAD
		table.insert(out, {
			level = level,
			reached = reached,
			free = cell(free[level], freeState, isOn),
			paid = cell(paid[level], paidState, isOn),
		})
	end
	return out
end

-- How many rewards wait for a Claim.
function CatPassViewRules.waiting(columns: { Column }): number
	local count = 0
	for _, column in columns do
		if column.free.state == CatPassViewRules.WAITS then
			count += 1
		end
		if column.paid.state == CatPassViewRules.WAITS then
			count += 1
		end
	end
	return count
end

-- Every claim "Claim all" sends, lowest level first, free before paid.
function CatPassViewRules.claims(columns: { Column }): { { track: string, level: number } }
	local out = {}
	for _, column in columns do
		if column.free.state == CatPassViewRules.WAITS then
			table.insert(out, { track = CatPassRules.FREE, level = column.level })
		end
		if column.paid.state == CatPassViewRules.WAITS then
			table.insert(out, { track = CatPassRules.PAID, level = column.level })
		end
	end
	return out
end

-- "Claim all" shows when more than one reward waits.
function CatPassViewRules.claimAll(columns: { Column }): boolean
	return CatPassViewRules.waiting(columns) > 1
end

-- The bar's words: "Level 7", and the digits beside the paw, "40 / 100".
function CatPassViewRules.levelText(state: CatPassRules.State): string
	return `Level {state.level}`
end

function CatPassViewRules.pointsText(state: CatPassRules.State): string
	return `{state.inLevel} / {CatPassRules.LEVEL_POINTS}`
end

-- The bar's fill, 0 to 1.
function CatPassViewRules.fill(state: CatPassRules.State): number
	return math.clamp(state.inLevel / CatPassRules.LEVEL_POINTS, 0, 1)
end

-- The days left as a plain number beside the calendar: "23 days", "1 day". Never a clock.
function CatPassViewRules.daysText(state: CatPassRules.State): string
	local days = math.max(0, math.floor(state.daysLeft))
	return if days == 1 then "1 day" else `{days} days`
end

-- Whether the buy button shows: the paid track sells and is not bought.
function CatPassViewRules.canBuy(state: CatPassRules.State): boolean
	return state.paidOn and not state.owned
end

-- The level the track scrolls to when the window opens: the first one with a reward waiting, else the one being
-- filled.
function CatPassViewRules.focus(state: CatPassRules.State, columns: { Column }): number
	for _, column in columns do
		if
			column.free.state == CatPassViewRules.WAITS
			or column.paid.state == CatPassViewRules.WAITS
		then
			return column.level
		end
	end
	return math.clamp(state.level + 1, 1, CatPassRules.LEVELS)
end

return CatPassViewRules
