--!strict
-- LeaveLoudRules: what the loud leaving screen says and where each piece goes (issue 4740, switch leaveLoud, off by
-- default; needs pauseSummary and leaveSell, takes the place of leaveHalves while on). Derek, 2026-12-27: "make the
-- leaving screen where its trying to make you stay/come back next day way more enticing ... make it as in your face as
-- needed to either make them stay or remember to come back".
--
-- Loud, never false (a young audience): a gift is one the server pays, a time is the one its clock runs to, and there
-- is no guilt and no made up hurry.
--   Left, tomorrow: the next daily gift (CheckinRules.rewards, the list the server pays). With today's still waiting it
--   is named by its day and says that today's comes first, since a day is only taken by a claim. A new save's day 2 is
--   the exception with dayTwoSure on: it is paid the next day, day 1 claimed or not (CheckinRules.ready).
--   Right, a reason to stay, the first that is true: today's daily gift waits; a play gift waits; the next play gift
--   comes within SOON_SECONDS; a quest is almost done. With none of them, the coins earned offline
--   (LeaveSellRules.earn), which otherwise stand as a line under the reason.
--
-- A "~" in the words is a space no line breaks at ("FREE IN 3~MIN"); LeaveLoudRules.plain gives the words to draw.
-- Pure, so tests/specs/LeaveLoudRules.spec.luau covers it; UI/LeaveLoud draws it, LeaveLinesController feeds it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local LeaveSellRules = require(script.Parent:WaitForChild("LeaveSellRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PlayGiftRules = require(script.Parent:WaitForChild("PlayGiftRules"))
local QuestViewRules = require(script.Parent:WaitForChild("QuestViewRules"))
local Wallet = require(script.Parent:WaitForChild("Wallet"))

local LeaveLoudRules = {}

LeaveLoudRules.FLAG = "leaveLoud"
LeaveLoudRules.SOON_SECONDS = 10 * 60 -- a play gift this near is a reason to stay
LeaveLoudRules.ALMOST = 0.6 -- a quest this far along is almost done

type IsOn = (flag: string) -> boolean

export type Quest = {
	id: string,
	text: string,
	goal: number,
	progress: number,
	coins: number,
	done: boolean,
}

export type Input = LeaveSellRules.Input & {
	playSeconds: number?, -- seconds played today on the play gift clock, nil with no clock
	playGot: number?, -- play gifts taken today
	quests: { Quest }?, -- the open quests, nil with the book off
}

export type Hook = {
	key: string, -- "tomorrow", "stay" or "earn": the side's colours
	icon: string, -- an Icons name
	heading: string, -- beside Roblox's menu, top to bottom
	big: string,
	small: string,
	note: string?,
	top: string, -- in the strip over it on a phone: two short lines
	line: string,
}

function LeaveLoudRules.plain(text: string): string
	return (string.gsub(text, "~", " "))
end

local function whole(n: unknown): number
	return if type(n) == "number" and n == n and n > 0 and n ~= math.huge then math.floor(n) else 0
end

-- A gift's name in loud words ("EPIC PET", "2 STAR CRATES", "150 COINS") and the coins that come with it, 0 for none.
function LeaveLoudRules.gift(
	reward: CheckinRules.Reward,
	week: number,
	isOn: IsOn?
): (string, number)
	local coins = CheckinRules.coinsFor(reward, week)
	local name: string
	if reward.crate or CheckinRules.onlyCosmetic(reward) then
		name = CheckinRules.nameOf(reward, isOn)
	elseif reward.supplies and not reward.credit then
		local uses = 0
		for _, supply in reward.supplies do
			uses += supply.uses
		end
		name = `{uses} supplies`
	elseif reward.pet or reward.lucky or reward.bow or reward.nextBow or reward.credit then
		name = reward.short or CheckinRules.nameOf(reward, isOn)
	else
		name = `{Wallet.format(coins)} coins`
		coins = 0
	end
	return string.upper(name), coins
end

-- The daily gift that comes after today's. Nil with the card off, and while a new save's first gift is not here yet.
function LeaveLoudRules.tomorrow(input: Input, isOn: IsOn?): Hook?
	if not input.checkin then
		return nil
	end
	local ready, days = CheckinViewRules.read(input.ready, input.days)
	if ready == nil and days < 1 then
		return nil
	end
	local taken = ready or days
	local day = CheckinRules.nextDay({ days = taken, lastDay = 0 })
	local week = CheckinViewRules.week(input.week)
	if ready == CheckinRules.DAYS then
		-- claiming today's ends this card, and the next one pays more (CheckinRules.weekTimes)
		week = math.min(week + CheckinRules.WEEK_STEP, CheckinRules.WEEK_MAX)
	end
	local reward = CheckinRules.rewards(input.plus == true, input.best)[day]
	if reward == nil then
		return nil
	end
	local plus = input.plus == true or input.best == true
	local name, coins = LeaveLoudRules.gift(reward, if plus then week else 1, isOn)
	local extra = if coins > 0 then `+{Wallet.format(coins)} coins` else nil
	-- a waiting day 1 with none taken is only ever a new save's first day while dayTwoSure is on
	local sure = ready == 1 and days == 0 and (isOn or LiveFlags.isOn)(CheckinRules.SURE_FLAG)
	if ready ~= nil and not sure then
		return {
			key = "tomorrow",
			icon = CheckinViewRules.icon(reward),
			heading = `DAY~{day} GIFT`,
			big = `FREE {name}!`,
			small = "After today's gift",
			note = extra,
			top = `DAY {day}: FREE`,
			line = `{name}!`,
		}
	end
	return {
		key = "tomorrow",
		icon = CheckinViewRules.icon(reward),
		heading = "TOMORROW",
		big = `FREE {name}!`,
		small = "Come back for it!",
		note = if extra then `Day {day} gift, {extra}` else `Day {day} gift`,
		top = "FREE TOMORROW",
		line = `{name}!`,
	}
end

-- Today's daily gift, waiting for its claim.
local function today(input: Input, isOn: IsOn?): Hook?
	local ready = CheckinViewRules.read(input.ready, input.days)
	if not input.checkin or ready == nil then
		return nil
	end
	local reward = CheckinRules.rewards(input.plus == true, input.best)[ready]
	if reward == nil then
		return nil
	end
	local plus = input.plus == true or input.best == true
	local week = if plus then CheckinViewRules.week(input.week) else 1
	local name, coins = LeaveLoudRules.gift(reward, week, isOn)
	return {
		key = "stay",
		icon = CheckinViewRules.icon(reward),
		heading = "FREE NOW",
		big = `{name}!`,
		small = "Resume to claim it!",
		note = if coins > 0 then `+{Wallet.format(coins)} coins` else nil,
		top = "FREE NOW",
		line = `{name}!`,
	}
end

-- A play gift that waits, or the next one with its true minutes while it is near.
local function play(input: Input, isOn: IsOn?): Hook?
	local seconds, got = input.playSeconds, whole(input.playGot)
	if seconds == nil or seconds ~= seconds then
		return nil
	end
	local step = PlayGiftRules.steps()[got + 1]
	if step == nil then
		return nil
	end
	local waiting = PlayGiftRules.waiting(seconds, got)
	if waiting > 1 then
		return {
			key = "stay",
			icon = "Gift",
			heading = "FREE NOW",
			big = `{waiting}~GIFTS!`,
			small = "Resume to claim them!",
			note = nil,
			top = "FREE NOW",
			line = `{waiting} GIFTS!`,
		}
	end
	local left = step.at - seconds
	-- a saved build skip is no reason to stay (Derek, 2026-12-16: "kinda lame")
	if step.reward.credit or left > LeaveLoudRules.SOON_SECONDS then
		return nil
	end
	local name = LeaveLoudRules.gift(step.reward, 1, isOn)
	local minutes = math.ceil(left / 60)
	return {
		key = "stay",
		icon = CheckinViewRules.icon(step.reward),
		heading = if waiting > 0 then "FREE NOW" else `FREE IN {minutes}~MIN`,
		big = `{name}!`,
		small = if waiting > 0 then "Resume to claim it!" else "Stay and claim it!",
		note = nil,
		top = if waiting > 0 then "FREE NOW" else `FREE IN {minutes} MIN`,
		line = `{name}!`,
	}
end

-- The open quest nearest its end, once it is almost done.
local function quest(input: Input, isOn: IsOn?): Hook?
	local best: Quest? = nil
	local most = 0
	local open: { Quest } = input.quests or {}
	for _, q in open do
		local share = if q.goal > 0 then q.progress / q.goal else 0
		if not q.done and share >= LeaveLoudRules.ALMOST and share < 1 and share > most then
			best, most = q, share
		end
	end
	if best == nil then
		return nil
	end
	local pays = `{Wallet.format(best.coins)} coins`
	return {
		key = "stay",
		icon = QuestViewRules.picture(
			best.id,
			isOn ~= nil and isOn(QuestViewRules.PICTURES_FLAG),
			function()
				return true -- Icons.draw puts its own stand-in for a picture that fails
			end
		),
		heading = "ALMOST DONE",
		big = `{best.progress}~/~{best.goal}`,
		small = best.text,
		note = `Pays {pays}`,
		top = `QUEST {best.progress} / {best.goal}`,
		line = if best.coins > 0 then `{string.upper(pays)}!` else "ALMOST DONE",
	}
end

-- The right side: the best true reason to stay, with the coins earned offline as its last line where it has none of its
-- own; else those coins. Nil when nothing is true.
function LeaveLoudRules.stay(input: Input, isOn: IsOn?): Hook?
	local earn = LeaveSellRules.earn(input, isOn)
	local reason = today(input, isOn) or play(input, isOn) or quest(input, isOn)
	if reason then
		if reason.note == nil and earn then
			-- the window cats' jar holds one hour, so only helpers earn "an hour"
			reason.note = if LeaveSellRules.helperRate(input, isOn) > 0
				then `Offline: {earn.line}`
				else `Offline: {earn.big} coins`
		end
		return reason
	end
	if earn == nil then
		return nil
	end
	return {
		key = "earn",
		icon = earn.icon,
		heading = earn.heading,
		big = earn.big,
		small = earn.small,
		note = earn.note,
		top = earn.heading,
		line = earn.line,
	}
end

-- Tomorrow's gift first (the left side), then the reason to stay (the right side).
function LeaveLoudRules.hooks(input: Input, isOn: IsOn?): { Hook }
	local out: { Hook } = {}
	local tomorrow = LeaveLoudRules.tomorrow(input, isOn)
	if tomorrow then
		table.insert(out, tomorrow)
	end
	local stay = LeaveLoudRules.stay(input, isOn)
	if stay then
		table.insert(out, stay)
	end
	return out
end

-- Every way to break `text` in at most `most` lines, between words.
function LeaveLoudRules.breaks(text: string, most: number): { { string } }
	local out: { { string } } = { { text } }
	if most <= 1 then
		return out
	end
	local list = string.split(text, " ")
	for cut = 1, #list - 1 do
		local first = table.concat(list, " ", 1, cut)
		for _, rest in LeaveLoudRules.breaks(table.concat(list, " ", cut + 1), most - 1) do
			local lines = { first }
			table.move(rest, 1, #rest, 2, lines)
			table.insert(out, lines)
		end
	end
	return out
end

-- Where things go. Roblox's menu covers MENU_PX in the middle of a computer or tablet screen and all of a phone under
-- its top bar (LeaveSellRules); beside it each side is a stack from edge to menu, over it a strip with the picture at
-- the outer end.
LeaveLoudRules.SIDE_MIN_PX = 142 -- a side narrower than this holds no stack: the strip is used
LeaveLoudRules.PAD_PX = 6
LeaveLoudRules.TALLEST = 2.75 -- a stack is at most this many times its width, so its pieces stay together
LeaveLoudRules.STRIP_PIC_PX = 54
LeaveLoudRules.LINE_PX = 8 -- the white line between the halves

export type Rect = LeaveSellRules.Rect
export type Side = {
	pic: Rect,
	heading: Rect,
	big: Rect,
	small: Rect?, -- nil in the strip, as is note
	note: Rect?,
}
export type Layout = {
	beside: boolean,
	split: number, -- where the line between the halves stands
	left: Side,
	right: Side,
	whole: Side?, -- the strip's full width, for one hook alone; beside the menu one hook stands at both sides
	extras: { Rect }, -- more pictures down a notch phone's sides: two at the left, then two at the right
}

local function stack(x: number, y: number, w: number, high: number): Side
	local h = math.floor(math.min(high, w * LeaveLoudRules.TALLEST))
	local top = math.floor(y + (high - h) / 2)
	local side = math.floor(math.min(w, h * 0.375))
	local function row(from: number, share: number): Rect
		return { x = x, y = math.floor(top + h * from), w = w, h = math.floor(h * share) }
	end
	return {
		pic = {
			x = math.floor(x + (w - side) / 2),
			y = math.floor(top + h * 0.175),
			w = side,
			h = side,
		},
		heading = row(0, 0.17),
		big = row(0.555, 0.3),
		small = row(0.86, 0.08),
		note = row(0.945, 0.055),
	}
end

local function strip(x: number, w: number, picLast: boolean): Side
	local size = LeaveLoudRules.STRIP_PIC_PX
	local from = if picLast then x else x + size + 2
	local room = math.floor(w - size - 2)
	return {
		pic = { x = if picLast then math.floor(x + w - size) else x, y = 2, w = size, h = size },
		heading = { x = from, y = 1, w = room, h = 24 },
		big = { x = from, y = 23, w = room, h = 36 },
	}
end

-- The layout on a screen `width` by `height` px; the rest as LeaveSellRules.halves takes it. Nil for no screen.
function LeaveLoudRules.layout(
	width: number,
	height: number,
	top: number,
	insetLeft: number,
	insetRight: number,
	bar: number
): Layout?
	if not (width > 0) or not (height > 0) then
		return nil
	end
	local pad = LeaveLoudRules.PAD_PX
	local outside = math.floor((width - LeaveSellRules.MENU_PX) / 2)
	if outside >= LeaveLoudRules.SIDE_MIN_PX then
		local y = top + pad
		local w, h = outside - 2 * pad, math.floor(height * 0.97) - y
		return {
			beside = true,
			split = math.floor(width / 2),
			left = stack(pad, y, w, h),
			right = stack(width - outside + pad, y, w, h),
			whole = nil,
			extras = {},
		}
	end
	local halves = LeaveSellRules.halves(width, height, top, insetLeft, insetRight, bar)
	if halves == nil then
		return nil
	end
	-- the same strip and split as leaveHalves, which leaves the sides at the same width (the spec holds it)
	local left, right, all = halves.left, halves.right, halves.whole
	return {
		beside = false,
		split = halves.split,
		left = strip(left.x, left.w, false),
		right = strip(right.x, right.w, true),
		whole = strip(all.x, all.w, false),
		extras = halves.pics,
	}
end

-- The sunburst: RAYS rays out of a point, each FAN bars a step apart, so a ray widens outwards with no picture to load.
LeaveLoudRules.RAYS = 10
LeaveLoudRules.FAN = 6
LeaveLoudRules.TURN = 6 -- degrees the first ray stands off the level

export type Bar = { x: number, y: number, w: number, h: number, turn: number } -- its middle, its size, its turn

-- The bars of a sunburst from (x, y) that reaches every corner of a screen `width` by `height` px. With `from`, none
-- passes left of that line (the right half's; the left half's rays run on under the right half).
function LeaveLoudRules.rays(
	x: number,
	y: number,
	width: number,
	height: number,
	from: number?
): { Bar }
	local out: { Bar } = {}
	local wide = if from then width - from else width
	local far = math.sqrt(wide * wide + height * height)
	local step = 360 / LeaveLoudRules.RAYS / 2 / LeaveLoudRules.FAN
	local thick = math.ceil(far * math.rad(step)) + 2
	for ray = 0, LeaveLoudRules.RAYS - 1 do
		for part = 0, LeaveLoudRules.FAN - 1 do
			local turn = ray * 360 / LeaveLoudRules.RAYS + part * step + LeaveLoudRules.TURN
			local across, down = math.cos(math.rad(turn)), math.sin(math.rad(turn))
			local long = far
			if from and across < -0.001 then
				long = math.min(far, (x - from - thick / 2 * math.abs(down)) / -across)
			end
			if long > 0 then
				table.insert(out, {
					x = x + across * long / 2,
					y = y + down * long / 2,
					w = long,
					h = thick,
					turn = turn,
				})
			end
		end
	end
	return out
end

return table.freeze(LeaveLoudRules)
