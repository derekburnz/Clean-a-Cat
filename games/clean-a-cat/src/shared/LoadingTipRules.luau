--!strict
-- LoadingTipRules (switch loadingTips, issue 3313): the line under Skip on the quick loading screen. Derek,
-- 2026-12-16: "can also have rotating tips / images of updates on the loading screen while players wait(make sure
-- they don't take time to load tho but are instantly there)".
--
-- An item is a picture's name (UI/HUD/Icons) and a short line. The list mixes the game's newest updates (the What's
-- new files, shared/BoardUpdates, each only while its own switch is on; "New: <name>") with a few standing tips, one
-- update then one tip. Which one shows turns with the save's join count, so each join starts on the next one, and
-- with the seconds on screen (SECONDS each), so a slow load reads more than one. Nothing here loads anything: the
-- words are there on the first frame and UI/LoadingScreen draws the picture over a stand-in when Roblox has it.
-- Pure, so the spec covers it.
local BoardRules = require(script.Parent:WaitForChild("BoardRules"))

local LoadingTipRules = {}

export type Item = { icon: string, say: string, new: boolean }

LoadingTipRules.FLAG = "loadingTips"
LoadingTipRules.SECONDS = 3 -- one item shows this long
LoadingTipRules.NEWS = 3 -- the newest updates in the list
LoadingTipRules.MAX_LETTERS = 30 -- a line's longest: it fits the column at the smallest scale
LoadingTipRules.NEW_PREFIX = "New: "

-- Each true of the game as designed (docs/design/clean-a-cat/gdd.md: pay, stars, the bench, the Index, quests,
-- workers); a tip that stops being true goes.
LoadingTipRules.TIPS = table.freeze({
	table.freeze({ icon = "Mud", say = "Dirtier cats pay more", new = false }),
	table.freeze({ icon = "Star", say = "Wash fast for more stars", new = false }),
	table.freeze({ icon = "Heart", say = "Pick a cat early for a bonus", new = false }),
	table.freeze({ icon = "Index", say = "New coats fill your Cat Index", new = false }),
	table.freeze({ icon = "Paw", say = "Rarer cats pay much more", new = false }),
	table.freeze({ icon = "Quests", say = "New quests every day", new = false }),
	table.freeze({ icon = "Helpers", say = "Helpers wash cats for you", new = false }),
}) :: { Item }

-- (saveSlow, issue 4461) Shown in place of the list while Roblox is slow to load the save.
LoadingTipRules.SLOW = table.freeze({
	icon = "Heart",
	say = "Roblox is slow. Cats are safe!",
	new = false,
}) :: Item

-- An update's line: "New: " and its name, cut to MAX_LETTERS on a whole word where it can.
function LoadingTipRules.newLine(name: string): string
	local line = LoadingTipRules.NEW_PREFIX .. name
	if #line <= LoadingTipRules.MAX_LETTERS then
		return line
	end
	local cut = string.sub(line, 1, LoadingTipRules.MAX_LETTERS)
	local space = string.find(cut, " [^ ]*$")
	if space ~= nil and space > #LoadingTipRules.NEW_PREFIX + 3 then
		cut = string.sub(cut, 1, space - 1)
	end
	return cut
end

-- The list to turn through. `updates` are the What's new tables ({ icon, name, date, flag }), in any order; the
-- newest NEWS whose `flag` is on by `isOn` (or that have none) and whose picture `known(icon)` accepts come in, newest
-- first, one before each tip. One with a start or an end (issue 4928) comes in only in its time at `now`, as on the
-- board (BoardRules.inTime). Anything malformed is left out. Never empty: the tips are always there.
function LoadingTipRules.items(
	updates: { unknown },
	isOn: (flag: string) -> boolean,
	known: (icon: string) -> boolean,
	now: number?
): { Item }
	type News = { icon: string, name: string, date: string }
	local news: { News } = {}
	local seen: { [string]: boolean } = {}
	for _, update in updates do
		if type(update) == "table" then
			local entry = update :: { [string]: unknown }
			local icon, name, date, flag = entry.icon, entry.name, entry.date, entry.flag
			local shows = flag == nil or (type(flag) == "string" and isOn(flag))
			local gone = entry.untilFlag -- (issue 4734) the switch that made this update untrue
			shows = shows and not (type(gone) == "string" and isOn(gone))
			shows = shows and BoardRules.inTime(entry :: { [string]: any }, now)
			if
				shows
				and type(icon) == "string"
				and type(name) == "string"
				and type(date) == "string"
				and name ~= ""
				and not seen[name]
				and known(icon)
			then
				seen[name] = true
				table.insert(news, { icon = icon, name = name, date = date })
			end
		end
	end
	table.sort(news, function(a: News, b: News): boolean
		if a.date ~= b.date then
			return a.date > b.date
		end
		return a.name < b.name
	end)
	local out: { Item } = {}
	for i, tip in LoadingTipRules.TIPS do
		local update = news[i]
		if i <= LoadingTipRules.NEWS and update ~= nil then
			table.insert(
				out,
				{ icon = update.icon, say = LoadingTipRules.newLine(update.name), new = true }
			)
		end
		if known(tip.icon) then
			table.insert(out, tip)
		end
	end
	if #out == 0 then
		table.insert(out, LoadingTipRules.TIPS[1])
	end
	return out
end

-- Which of `count` items shows (1 to count) for a save on its `visits`-th join after `elapsed` seconds on screen.
function LoadingTipRules.index(count: number, visits: unknown, elapsed: number): number
	if count < 1 then
		return 1
	end
	local joins = if type(visits) == "number" and visits == visits then math.floor(visits) else 0
	local turns = if elapsed == elapsed and elapsed > 0
		then math.floor(elapsed / LoadingTipRules.SECONDS)
		else 0
	return (joins + turns) % count + 1
end

return table.freeze(LoadingTipRules)
