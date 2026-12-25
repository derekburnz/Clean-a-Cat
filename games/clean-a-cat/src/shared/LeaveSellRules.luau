--!strict
-- LeaveSellRules: what the big leave screen shows and where (issue 3299, switch leaveSell, off by default; needs
-- pauseSummary and takes the place of its two cards, pill and chips while on). Derek, 2026-12-16: "the leaving menu
-- that pops up doesn't really sell the coming back or what your missing out on make it much bigger most of the
-- screen work across devices and have most important things like OP reward day 2 in big flashy text showing next
-- reward and on other side EARNS OFFLINE ####$ an hour".
--
-- Two hooks, each true for this player right now or left out: never a guess, a timer, guilt or a hurry (a young
-- audience). The reward hook reads the day and the gift from CheckinRules.rewards, the list the Daily card draws and
-- the server pays. The earn hook is the rate the server pays for time away: the hired helpers'
-- HelperAwayRules.perHour summed (paid for up to HelperAwayRules.CAP_SECONDS), or with no helper the window cats' tips
-- for the one hour their jar holds (WindowRules).
--
-- Where: Roblox draws its own menu over everything of ours. On a phone that menu fills the screen under the top bar
-- (Derek's phone picture, 2026-12-16: it starts about 61 px down and stops 18 px short of each safe edge, and the
-- screen behind it is dimmed by about half), so the only clear place is the top bar strip right of Roblox's own
-- buttons: the hooks go there as a banner. On a computer the menu is about MENU_PX wide in the middle, so the hooks
-- are big cards in the strips beside it. Pure, so tests/specs/LeaveSellRules.spec.luau covers it; UI/LeaveSell draws
-- it and LeaveLinesController feeds it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local HelperAwayRules = require(script.Parent:WaitForChild("HelperAwayRules"))
local Wallet = require(script.Parent:WaitForChild("Wallet"))
local WindowRules = require(script.Parent:WaitForChild("WindowRules"))

local LeaveSellRules = {}

LeaveSellRules.FLAG = "leaveSell"
-- (switch leaveOnce, issue 3706; live bug hunt 2026-12-20: the big "Day 1 reward" card and the top banner said the same
-- thing, and the banner read "Ready now!: Royal Crate") one message: big cards beside the menu where they fit, else the
-- banner alone, never both; and the banner's line names the gift first ("Royal Crate, ready now!").
LeaveSellRules.ONCE_FLAG = "leaveOnce"
-- (issue 4445) every word inside its card or pill on the smallest phone and at Roblox's largest text
LeaveSellRules.FIT_FLAG = "leaveFit"
-- (issue 4580; Derek, 2026-12-25: "make it very bright and obvious ... take up 2 halves of your screen, left half and
-- right half, and put it behind the slightly transparent black screen of the leaving menu") the cards and the banner
-- give way to two bright halves that fill the screen
LeaveSellRules.HALVES_FLAG = "leaveHalves"

LeaveSellRules.MENU_PX = 860 -- Roblox's menu on a computer (PauseSummaryRules.MENU_PX)
LeaveSellRules.GAP_PX = 16 -- between a card and the screen's edge, and between a card and the menu
LeaveSellRules.MIN_SIDE_PX = 110 -- a strip narrower than this holds no card
LeaveSellRules.BIG_SIDE_PX = 170 -- cards this wide say it all: no banner over them
LeaveSellRules.MAX_SIDE_PX = 480
LeaveSellRules.CARD_TOP = 0.1 -- of the screen's height
LeaveSellRules.CARD_BOTTOM = 0.96
LeaveSellRules.POSTER_SHARE = 0.3 -- a phone's cards behind the menu: this share of the screen's width each
-- The banner in the top bar strip
LeaveSellRules.EDGE_PX = 48 -- kept clear at each side: a notch phone held sideways keeps 47 px out of the safe area
LeaveSellRules.BUTTONS_PX = 184 -- Roblox's own menu and chat buttons, from the safe left edge
LeaveSellRules.BANNER_MAX_PX = 760
LeaveSellRules.BANNER_PAD_PX = 4 -- above and below the banner inside the top bar
LeaveSellRules.BANNER_MIN_H_PX = 40
LeaveSellRules.BANNER_GAP_PX = 8 -- between its two halves

-- The two halves (leaveHalves). Roblox's menu bar holds four buttons on a phone now: they end about 252 px from the
-- safe left edge (Derek's phone picture, 2026-12-25), and its menu keeps 18 px clear inside each safe edge.
LeaveSellRules.BAR_PX = 256
LeaveSellRules.BAR_MOST_PX = 340 -- a wider reading of Roblox's buttons is not believed: the words keep some room
LeaveSellRules.BAR_GAP_PX = 8
LeaveSellRules.MENU_TOP_PX = 60 -- Roblox's menu starts this far down on a phone
LeaveSellRules.MENU_EDGE_PX = 18
LeaveSellRules.SPLIT_GAP_PX = 12 -- between the line and the words at each side of it, in the top strip
LeaveSellRules.EDGE_PIC_PX = 52 -- the extra pictures down a notch phone's sides
LeaveSellRules.EDGE_PIC_ROOM_PX = 60 -- a side strip narrower than this gets none

export type Input = {
	checkin: boolean, -- the check in card is on (switch checkinCard)
	ready: number?, -- the check in day waiting now (CheckinReady)
	days: number, -- check in days taken on this card (CheckinDays)
	plus: boolean?,
	best: boolean?,
	week: number?,
	windowCats: number, -- cats in the display window, 0 when none or unknown
	helperLevels: { number }?, -- the hired helpers' levels, nil or empty for none
}

export type Hook = {
	key: string, -- "reward" or "earn"
	icon: string, -- an Icons name
	heading: string, -- the flashy words: "DAY 2 REWARD", "EARNS OFFLINE"
	big: string, -- the gift's name or the coins: "2 crates", "+61"
	small: string, -- "Tomorrow", "Ready now!", "an hour"
	note: string?, -- one more true line for a big card: "up to 1,472 a day"
	line: string, -- the banner's second line: `big` and `small` in a few words
}

local function whole(n: unknown): number
	return if type(n) == "number" and n == n and n > 0 and n ~= math.huge then math.floor(n) else 0
end

-- The gift's words, short enough for a card: a coin day says "150 coins", any other its own short words.
local function giftWords(reward: CheckinRules.Reward, plus: boolean, week: number): string
	local what = CheckinViewRules.what(reward, if plus then week else 1)
	return if string.match(what, "^%d+$") then `{Wallet.format(tonumber(what))} coins` else what
end

-- The next daily reward: the one waiting now, or tomorrow's once a day has been taken. Nil with the card off, and
-- for a save that has taken none yet (its first gift comes after a few minutes of play, not tomorrow).
function LeaveSellRules.reward(input: Input, isOn: ((flag: string) -> boolean)?): Hook?
	if not input.checkin then
		return nil
	end
	local ready = whole(input.ready)
	local days = whole(input.days)
	local day: number
	if ready >= 1 and ready <= CheckinRules.DAYS then
		day = ready
	elseif days >= 1 then
		day = CheckinRules.nextDay({ days = days, lastDay = 0 })
	else
		return nil
	end
	local plus = input.plus == true or input.best == true
	local reward = CheckinRules.rewards(input.plus == true, input.best)[day]
	if reward == nil then
		return nil
	end
	local week = if type(input.week) == "number"
			and input.week == input.week
			and input.week >= 1
		then input.week
		else 1
	local what = giftWords(reward, plus, week)
	local now = ready >= 1 and ready <= CheckinRules.DAYS
	local small = if now then "Ready now!" else "Tomorrow"
	return {
		key = "reward",
		icon = CheckinViewRules.icon(reward),
		heading = `DAY {day} REWARD`,
		big = what,
		small = small,
		note = nil,
		line = if isOn ~= nil and isOn(LeaveSellRules.ONCE_FLAG)
			then (if now then `{what}, ready now!` else `{what} tomorrow`)
			else `{small}: {what}`,
	}
end

-- Coins an hour the hired helpers earn while away, as the server pays them (HelperAwayService), or 0.
function LeaveSellRules.helperRate(input: Input, isOn: ((flag: string) -> boolean)?): number
	if isOn == nil or not isOn(HelperAwayRules.FLAG) or not isOn("workers") then
		return 0
	end
	local rate = 0
	local levels: { number } = input.helperLevels or {}
	for _, level in levels do
		rate += HelperAwayRules.perHour(level)
	end
	return whole(rate)
end

-- What this player earns while away. With a helper hired: the helpers' coins an hour and the most a full day pays.
-- With none: the window cats' tips for the one hour their jar holds. Nil when nothing earns.
function LeaveSellRules.earn(input: Input, isOn: ((flag: string) -> boolean)?): Hook?
	local rate = LeaveSellRules.helperRate(input, isOn)
	if rate > 0 then
		local most = HelperAwayRules.most(input.helperLevels or {})
		local hours = math.floor(HelperAwayRules.CAP_SECONDS / 3600)
		return {
			key = "earn",
			icon = "Coins",
			heading = "EARNS OFFLINE",
			big = `+{Wallet.format(rate)}`,
			small = "an hour",
			note = if most > rate
				then `up to {Wallet.format(most)} a day`
				else `for up to {hours} hours`,
			line = `+{Wallet.format(rate)} an hour`,
		}
	end
	local jar = WindowRules.tips(whole(input.windowCats), WindowRules.JAR_SECONDS, true)
	if jar > 0 then
		local hours = math.floor(WindowRules.JAR_SECONDS / 3600)
		return {
			key = "earn",
			icon = "Coins",
			heading = "EARNS OFFLINE",
			big = `+{Wallet.format(jar)}`,
			small = "an hour",
			note = if hours == 1 then "for 1 hour away" else `for up to {hours} hours`,
			line = `+{Wallet.format(jar)} an hour`,
		}
	end
	return nil
end

-- The hooks to draw, the reward first (the left side), then what is earned away (the right side).
function LeaveSellRules.hooks(input: Input, isOn: ((flag: string) -> boolean)?): { Hook }
	local out: { Hook } = {}
	local reward = LeaveSellRules.reward(input, isOn)
	if reward then
		table.insert(out, reward)
	end
	local earn = LeaveSellRules.earn(input, isOn)
	if earn then
		table.insert(out, earn)
	end
	return out
end

export type Rect = { x: number, y: number, w: number, h: number }
export type Layout = {
	cards: { left: Rect, right: Rect }?, -- the two big cards, nil when there is no good place for them
	banner: Rect?, -- the strip in the top bar, nil when the cards say it all
}

-- Where things go on a screen `width` by `height` px whose top bar is `top` px tall. `once` (switch leaveOnce): the
-- cards or the banner, never both: the cards where they fit beside the menu, else the banner alone.
function LeaveSellRules.layout(width: number, height: number, top: number, once: boolean?): Layout
	if width ~= width or height ~= height or width <= 0 or height <= 0 then
		return { cards = nil, banner = nil }
	end
	local gap = LeaveSellRules.GAP_PX
	local free = math.floor((width - LeaveSellRules.MENU_PX) / 2 - 2 * gap)
	local y = math.floor(math.max(height * LeaveSellRules.CARD_TOP, top + gap))
	local h = math.floor(height * LeaveSellRules.CARD_BOTTOM) - y
	local cards: { left: Rect, right: Rect }? = nil
	if free >= LeaveSellRules.MIN_SIDE_PX then
		local side = math.min(free, LeaveSellRules.MAX_SIDE_PX)
		cards = {
			left = { x = gap, y = y, w = side, h = h },
			right = { x = width - gap - side, y = y, w = side, h = h },
		}
	elseif width < LeaveSellRules.MENU_PX then
		-- a phone: the menu fills the screen, so the cards wait behind it for when it is not full size
		local edge = LeaveSellRules.EDGE_PX
		local side = math.floor(width * LeaveSellRules.POSTER_SHARE)
		cards = {
			left = { x = edge, y = y, w = side, h = h },
			right = { x = width - edge - side, y = y, w = side, h = h },
		}
	end
	local banner: Rect? = nil
	if free < LeaveSellRules.BIG_SIDE_PX then
		local left = LeaveSellRules.EDGE_PX + LeaveSellRules.BUTTONS_PX
		local span = width - left - LeaveSellRules.EDGE_PX
		local w = math.floor(math.min(span, LeaveSellRules.BANNER_MAX_PX))
		local bh = math.max(
			math.floor(top - 2 * LeaveSellRules.BANNER_PAD_PX),
			LeaveSellRules.BANNER_MIN_H_PX
		)
		if w > 0 then
			banner = {
				x = left + math.floor((span - w) / 2),
				y = LeaveSellRules.BANNER_PAD_PX,
				w = w,
				h = bh,
			}
		end
	end
	if once then
		if free >= LeaveSellRules.MIN_SIDE_PX then
			banner = nil
		elseif banner ~= nil then
			cards = nil
		end
	end
	return { cards = cards, banner = banner }
end

export type Halves = {
	beside: boolean, -- the words stand beside Roblox's menu (a tablet, a computer), else in the strip over it (a phone)
	split: number, -- where the line between the halves stands in the strip at the top; under it the line leans to end
	-- as far from the other side, so each half is half the screen
	left: Rect,
	right: Rect,
	whole: Rect, -- the strip's full width, for one hook alone
	pics: { Rect }, -- extra pictures down the sides: two at the left, then two at the right; empty with no room
}

-- (leaveHalves) Where the two halves meet and where their words go on a screen `width` by `height` px. `insetLeft` and
-- `insetRight` are the px a notch keeps out of the safe area, `bar` where Roblox's own buttons end, from the safe left
-- edge. On a phone the line stands halfway along the strip the buttons leave free. Nil for no screen.
function LeaveSellRules.halves(
	width: number,
	height: number,
	top: number,
	insetLeft: number,
	insetRight: number,
	bar: number
): Halves?
	if not (width > 0) or not (height > 0) then
		return nil
	end
	local gap = LeaveSellRules.GAP_PX
	local outside = math.floor((width - LeaveSellRules.MENU_PX) / 2)
	local free = outside - 2 * gap
	if free >= LeaveSellRules.MIN_SIDE_PX then
		local side = math.min(free, LeaveSellRules.MAX_SIDE_PX)
		local x = math.floor((outside - side) / 2)
		local y = top + gap
		local h = math.floor(height * LeaveSellRules.CARD_BOTTOM) - y
		return {
			beside = true,
			split = width / 2,
			left = { x = x, y = y, w = side, h = h },
			right = { x = width - x - side, y = y, w = side, h = h },
			whole = { x = x, y = y, w = side, h = h },
			pics = {},
		}
	end
	local buttons = math.clamp(bar, LeaveSellRules.BAR_PX, LeaveSellRules.BAR_MOST_PX)
	local from = insetLeft + buttons + LeaveSellRules.BAR_GAP_PX
	local to = width - insetRight - LeaveSellRules.BAR_GAP_PX
	local split = math.floor((from + to) / 2)
	local each = split - LeaveSellRules.SPLIT_GAP_PX - from
	local h = LeaveSellRules.MENU_TOP_PX - 2
	local pics: { Rect } = {}
	local size = LeaveSellRules.EDGE_PIC_PX
	local stripLeft = insetLeft + LeaveSellRules.MENU_EDGE_PX
	local stripRight = insetRight + LeaveSellRules.MENU_EDGE_PX
	if math.min(stripLeft, stripRight) >= LeaveSellRules.EDGE_PIC_ROOM_PX then
		-- near the top and the bottom: the notch itself is at the middle of one side
		for _, x in { stripLeft - 5 - size, width - stripRight + 5 } do
			table.insert(pics, { x = x, y = LeaveSellRules.MENU_TOP_PX + 4, w = size, h = size })
			table.insert(pics, { x = x, y = height - size - 10, w = size, h = size })
		end
	end
	return {
		beside = false,
		split = split,
		left = { x = from, y = 1, w = each, h = h },
		right = { x = split + LeaveSellRules.SPLIT_GAP_PX, y = 1, w = each, h = h },
		whole = { x = from, y = 1, w = to - from, h = h },
		pics = pics,
	}
end

-- (leaveHalves) The strip's two lines: "DAY 2 TOMORROW" over "10 supplies", "EARNS OFFLINE" over "+61 an hour".
function LeaveSellRules.halfWords(hook: Hook): (string, string)
	if hook.key == "reward" then
		local day = string.gsub(hook.heading, " REWARD$", "")
		return `{day} {string.upper(hook.small)}`, hook.big
	end
	return hook.heading, `{hook.big} {hook.small}`
end

-- (leaveFit) The banner's two lines for `hook` when its second line needs `needs` px at the smallest text and has
-- `room`: as they are when it fits, else when the gift comes over the gift alone ("READY NOW!" over "Star Crate +2500",
-- "TOMORROW" over "10 supplies").
function LeaveSellRules.bannerWords(hook: Hook, needs: number, room: number): (string, string)
	if needs <= room or hook.key ~= "reward" then
		return hook.heading, hook.line
	end
	return string.upper(hook.small), hook.big
end

-- The largest text size from `most` down to `least` at which words measuring `wide` px across at size `at` fit a box
-- `boxW` px wide on one line, with `slack` on top of the measure (a real phone draws words a little wider than the
-- cloud gate); `least` when even that does not fit.
function LeaveSellRules.fitSize(
	wide: number,
	at: number,
	boxW: number,
	most: number,
	least: number,
	slack: number?
): number
	if not (wide > 0) or not (at > 0) or not (boxW > 0) then
		return math.floor(math.max(least, 1))
	end
	local size = math.floor(boxW * at / (wide * (slack or 1.15)))
	return math.clamp(size, math.floor(least), math.max(math.floor(most), math.floor(least)))
end

return table.freeze(LeaveSellRules)
