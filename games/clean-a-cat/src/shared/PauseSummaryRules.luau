--!strict
-- PauseSummaryRules: what the full screen pause summary behind Roblox's Escape menu shows (issue 2539, switch
-- pauseSummary, off by default; replaces leaveScreen and the two leave lines while on). Derek, 2026-12-09: "make the
-- log out screen ... actually take up the full screen ... not just this visit. Have it like, earns this much money
-- offline, come back tomorrow for gift, etc." Each row is true for this player right now or left out: never a guess,
-- never guilt or a hurry (a young audience). Pure, so tests/specs/PauseSummaryRules.spec.luau covers it;
-- UI/PauseSummary draws it and LeaveLinesController feeds it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local HelperAwayRules = require(script.Parent:WaitForChild("HelperAwayRules"))
local PawLess = require(script.Parent:WaitForChild("PawLess"))
local QuestViewRules = require(script.Parent:WaitForChild("QuestViewRules"))
local Wallet = require(script.Parent:WaitForChild("Wallet"))
local WindowRules = require(script.Parent:WaitForChild("WindowRules"))

local PauseSummaryRules = {}

PauseSummaryRules.FLAG = "pauseSummary"

-- Roblox's Escape menu on a computer is a panel about 840 px wide in the middle of the screen (measured on Derek's
-- 1914 px capture, 2026-12-09). The two cards go in the strips it leaves clear, each GAP_PX from the edge and from
-- the menu. When a strip is narrower than MIN_SIDE_PX (phones, where the menu fills the screen) the cards make way
-- for the phone layout (issue 2721: Derek saw only the blank backdrop on his phone): a "This visit" pill along the
-- top and the Next time rows as picture chips along the bottom, the strips Roblox's centred leave prompt keeps clear.
PauseSummaryRules.MENU_PX = 860
PauseSummaryRules.GAP_PX = 16
PauseSummaryRules.MIN_SIDE_PX = 170
PauseSummaryRules.MAX_SIDE_PX = 440
PauseSummaryRules.MAX_ROWS = 4
-- After Escape (or a gamepad's B or Start) the screen hides at once and stays hidden this long, so Roblox's close
-- animation never shows it; if the menu is still open after that (Escape only stepped back inside it) it returns.
PauseSummaryRules.KEY_HIDE_SECONDS = 0.6

-- The width in px of each side card on a screen `width` px wide, or nil when there is no room beside the menu.
function PauseSummaryRules.sideWidth(width: number): number?
	if width ~= width then
		return nil
	end
	local free = (width - PauseSummaryRules.MENU_PX) / 2 - 2 * PauseSummaryRules.GAP_PX
	if free < PauseSummaryRules.MIN_SIDE_PX then
		return nil
	end
	return math.floor(math.min(free, PauseSummaryRules.MAX_SIDE_PX))
end

export type Quest = {
	id: string,
	text: string,
	goal: number,
	progress: number,
	done: boolean,
}

export type Input = {
	windowCats: number, -- cats in the display window (WindowController), 0 when none or unknown
	checkin: boolean, -- the check in card is on (switch checkinCard)
	ready: number?, -- the check in day waiting now (CheckinReady)
	days: number, -- check in days taken on this card (CheckinDays)
	plus: boolean?,
	best: boolean?,
	week: number?,
	quests: { Quest }?, -- the open quests in the book's order (QuestController), nil when the book is off
	helperLevels: { number }?, -- (helperAway, issue 2785) the hired helpers' levels (WorkerLevel_<id>), nil or empty for none
}

export type Row = {
	key: string, -- "away", "helpers", "gift", "days" or "quest"
	icon: string, -- an Icons name
	big: string, -- the big words or number
	small: string, -- one short line under it
	fill: number?, -- 0 to 1 for a progress bar, nil for none
	dots: number?, -- filled dots out of CheckinRules.DAYS, nil for none
}

local function whole(n: unknown): number
	return if type(n) == "number" and n == n and n > 0 and n ~= math.huge then math.floor(n) else 0
end

-- The most the window cats tip while the player is away: the jar holds one hour (WindowRules.JAR_SECONDS), and the
-- server pays exactly WindowRules.tips on the next join (WindowService, AwayRules).
function PauseSummaryRules.awayCoins(windowCats: number): number
	return WindowRules.tips(whole(windowCats), WindowRules.JAR_SECONDS, true)
end

-- (phones, issue 2721) The short words on a row's bottom chip: the big words, but a quest shows its count ("2 / 5")
-- next to its picture, as its own words are too long for a chip.
function PauseSummaryRules.chipText(r: Row): string
	return if r.key == "quest" then r.small else r.big
end

-- (phones) The width in px of each of `count` bottom chips across `width` px, keeping `margin` px clear at each side
-- (the notch) and GAP_PX between chips; never wider than MAX_CHIP_PX.
PauseSummaryRules.MAX_CHIP_PX = 220
function PauseSummaryRules.chipWidth(width: number, count: number, margin: number): number
	if count < 1 or width ~= width then
		return 0
	end
	local free = width - 2 * margin - (count - 1) * PauseSummaryRules.GAP_PX
	return math.max(0, math.floor(math.min(free / count, PauseSummaryRules.MAX_CHIP_PX)))
end

-- (phones) The rows that get a bottom chip on a screen `width` px wide: all of them while each chip is at least
-- MIN_CHIP_PX wide; on a narrower phone the gift days row goes first (the gift chip already says what comes next),
-- then rows from the end.
PauseSummaryRules.MIN_CHIP_PX = 150
function PauseSummaryRules.phoneRows(all: { Row }, width: number, margin: number): { Row }
	local out = table.clone(all)
	while
		#out > 1
		and PauseSummaryRules.chipWidth(width, #out, margin) < PauseSummaryRules.MIN_CHIP_PX
	do
		local drop = #out
		for i, r in out do
			if r.key == "days" then
				drop = i
				break
			end
		end
		table.remove(out, drop)
	end
	return out
end

-- The rows of the right hand card, top to bottom, at most MAX_ROWS.
function PauseSummaryRules.rows(input: Input, isOn: ((flag: string) -> boolean)?): { Row }
	local out: { Row } = {}
	local away = PauseSummaryRules.awayCoins(input.windowCats)
	if away > 0 then
		table.insert(out, {
			key = "away",
			icon = PawLess.icon("away"),
			big = `+{Wallet.format(away)}`,
			small = "window cats, while you're away",
		})
	end
	-- (helperAway, issue 2785) the most the hired helpers earn while away: a full day at their levels, as the server pays
	local helpers = if isOn ~= nil
			and isOn(HelperAwayRules.FLAG)
			and isOn("workers")
		then HelperAwayRules.most(input.helperLevels or {})
		else 0
	if helpers > 0 then
		table.insert(out, {
			key = "helpers",
			icon = "Helpers",
			big = `+{Wallet.format(helpers)}`,
			small = "helpers keep washing, up to a day",
		})
	end
	if input.checkin then
		local days = whole(input.days)
		if input.ready ~= nil then
			table.insert(
				out,
				{ key = "gift", icon = "Gift", big = "Gift ready!", small = "open Gifts" }
			)
		elseif days >= 1 then
			local nextDay = CheckinRules.nextDay({ days = days, lastDay = 0 })
			local reward = CheckinRules.rewards(input.plus == true, input.best)[nextDay]
			if reward ~= nil then
				local what = if input.plus
					then CheckinRules.textFor(reward, input.week or 1, isOn)
					else CheckinRules.nameOf(reward, isOn)
				table.insert(out, {
					key = "gift",
					icon = "Gift",
					big = "Tomorrow",
					small = `day {nextDay}: {what}`,
				})
			end
		end
		if days >= 1 then
			local shown = math.min(days, CheckinRules.DAYS)
			table.insert(out, {
				key = "days",
				icon = "Calendar",
				big = `{shown} of {CheckinRules.DAYS}`,
				small = "gift days",
				dots = shown,
			})
		end
	end
	local quests: { Quest } = input.quests or {}
	for _, quest in quests do
		if not quest.done and quest.goal > 0 then
			table.insert(out, {
				key = "quest",
				icon = QuestViewRules.icon(quest.id),
				big = quest.text,
				small = `{math.floor(quest.progress)} / {math.floor(quest.goal)}`,
				fill = math.clamp(quest.progress / quest.goal, 0, 1),
			})
			break
		end
	end
	while #out > PauseSummaryRules.MAX_ROWS do
		table.remove(out)
	end
	return out
end

return table.freeze(PauseSummaryRules)
