--!strict
-- GamepadNavViewRules: which button a window selects first when it opens on a gamepad (switch gamepadNav, issue
-- 2380). UI/GamepadNav measures the window's buttons and asks this which one; pure, so
-- tests/specs/GamepadNavViewRules.spec.luau covers it.
--
--   GamepadNavViewRules.pick(candidates, window) -> number?
--       candidates: the window's showing, selectable buttons, each { x, y, w, h } in screen pixels, with
--       marked = true for a button the window names as its first (the GamepadFirst attribute) and close = true for
--       its X, and paid = true for a button that buys with Robux (switch gamepadSafeBuy, issue 3006). window: the
--       window's own box. Returns the index of the button to select first, nil for none:
--         1. a marked button, the first one in reading order if several (never a paid one);
--         2. else the first in reading order (top row first, then left to right; a row is every button whose top is
--            within ROW px of the highest one), leaving out the X, any tap catcher as big as most of the window and
--            any paid button;
--            and (switch padStart, issue 5127) any `aside` button (a tab, rename, the chances, an "i"); with nothing
--            else such a button, still before the X. Nor any `far` button, one a list has to scroll to: the Shop
--            opened scrolled down to its passes, past its first page of Robux buys. In view comes first, even an
--            `aside` one or the X;
--         3. else the X, so B or A can still close it;
--         4. else a paid button, only when the window has nothing else (Roblox still asks before any purchase).
--   GamepadNavViewRules.paid(says, text) -> boolean   (gamepadSafeBuy) a button's spoken words (its Says attribute) or
--       its own text name a Robux price to pay: "Buy ... Robux", "99 Robux, Get pack". A "See ..." button only shows.
--   GamepadNavViewRules.aside(name, inTabs) -> boolean   (padStart) a button called `name` is no way to start a menu:
--       it renames, tells about something or is a tab (`inTabs`: it stands in a row of tabs)
--   GamepadNavViewRules.far(button, list) -> boolean   (padStart) the scroll list has to move to show the button
--   GamepadNavViewRules.before(a, b) -> boolean   reading order: a comes before b

local GamepadNavViewRules = {}

GamepadNavViewRules.ROW = 12 -- px: tops this close count as one row
GamepadNavViewRules.CATCHER = 0.8 -- share of the window's width and height a tap catcher covers

export type Box = { x: number, y: number, w: number, h: number }
export type Candidate = {
	x: number,
	y: number,
	w: number,
	h: number,
	marked: boolean?,
	close: boolean?,
	paid: boolean?,
	aside: boolean?,
	far: boolean?,
}

GamepadNavViewRules.START_FLAG = "padStart"
-- PageLeft, PageRight: the crate shelf's side arrows (UI/SidePager), higher than the cards' own Open
local ASIDE = table.freeze({
	Rename = true,
	Chances = true,
	Odds = true,
	Info = true,
	PageLeft = true,
	PageRight = true,
}) :: { [string]: boolean }

function GamepadNavViewRules.aside(name: string, inTabs: boolean): boolean
	return inTabs or ASIDE[name] == true
end

-- (padStart) Whether the middle of `button` is outside `list`, the box of the scroll list it is in.
function GamepadNavViewRules.far(button: Box, list: Box): boolean
	local x, y = button.x + button.w / 2, button.y + button.h / 2
	return x < list.x or x > list.x + list.w or y < list.y or y > list.y + list.h
end

function GamepadNavViewRules.before(a: Box, b: Box): boolean
	if math.abs(a.y - b.y) > GamepadNavViewRules.ROW then
		return a.y < b.y
	end
	if a.x ~= b.x then
		return a.x < b.x
	end
	return a.y < b.y
end

local function catcher(c: Candidate, window: Box): boolean
	return c.w >= window.w * GamepadNavViewRules.CATCHER
		and c.h >= window.h * GamepadNavViewRules.CATCHER
end

local function first(candidates: { Candidate }, keep: (Candidate) -> boolean): number?
	local best: number? = nil
	for index, c in candidates do
		if c.w > 0 and c.h > 0 and keep(c) then
			local current = best
			if current == nil or GamepadNavViewRules.before(c, candidates[current]) then
				best = index
			end
		end
	end
	return best
end

function GamepadNavViewRules.pick(candidates: { Candidate }, window: Box): number?
	local marked = first(candidates, function(c)
		return c.marked == true and c.paid ~= true
	end)
	if marked then
		return marked
	end
	local function plain(aside: boolean, far: boolean): number?
		return first(candidates, function(c)
			return c.close ~= true
				and c.paid ~= true
				and (aside or c.aside ~= true)
				and (far or c.far ~= true)
				and not catcher(c, window)
		end)
	end
	local start = plain(false, false)
		or plain(true, false)
		or first(candidates, function(c)
			return c.close == true
		end)
		or plain(true, true)
	if start then
		return start
	end
	return first(candidates, function(c)
		return c.paid == true and not catcher(c, window)
	end)
end

-- (gamepadSafeBuy, issue 3006) Whether a button with spoken words `says` and text `text` buys with Robux.
function GamepadNavViewRules.paid(says: string?, text: string?): boolean
	for _, words in { says or "", text or "" } do
		local plain = string.lower(words)
		if string.find(plain, "robux", 1, true) and string.sub(plain, 1, 4) ~= "see " then
			return true
		end
	end
	return false
end

return GamepadNavViewRules
