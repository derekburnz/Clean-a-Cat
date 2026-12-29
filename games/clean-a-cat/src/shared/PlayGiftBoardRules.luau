--!strict
-- PlayGiftBoardRules: what the Play gifts window shows as a board of gift cards (issue 2710, switch giftBoard). Derek,
-- 2026-12-09: the timed rewards window "is not structured or menu updated properly"; built after the Tip Jar in his
-- Catch a Cat Cafe (a strip with the time played and the next gift over a grid of gift cards, each with its minutes,
-- its prize and one state). Pure, so tests/specs/PlayGiftBoardRules.spec.luau covers it; UI/PlayGiftBoard draws it.
-- The server's clock and count stay the only truth (PlayGiftService, Player attributes PlayGiftStart and PlayGiftGot):
-- the client counts on from the start each second and never decides a gift.
--   cards(seconds, got) -> { CardView }   each gift's state, in order
--   strip(seconds, got) -> Strip          the strip: time played, the next gift's countdown, the bar, how many wait
--   comeBack(done, switchOn) -> boolean   true when the cards gray out under "Come back tomorrow"
--   what(index) -> string                 what a card says under its picture, short enough for a phone: "50", "Crate"
--   words(index) -> Words                  (giftBright) what a gift gives in a few words, longest first
--   pressed(views, pending, all) -> { CardView }   (giftBright) the cards with a pressed Claim shown as taken
--   played(seconds) -> string             "4:05" under an hour, "1:02:05" past it
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local PlayGiftRules = require(script.Parent:WaitForChild("PlayGiftRules"))

local PlayGiftBoardRules = {}

PlayGiftBoardRules.FLAG = "giftBoard"
PlayGiftBoardRules.BRIGHT_FLAG = "giftBright"
PlayGiftBoardRules.TOMORROW_FLAG = "giftsTomorrow"
PlayGiftBoardRules.TOMORROW_TEXT = "Come back tomorrow"
PlayGiftBoardRules.COLUMNS = 5 -- cards in a row: the five gift ladder is one row, the ten gift ladder two
PlayGiftBoardRules.PENDING_SECONDS = 1.5 -- a pressed Claim waits this long for the server's answer, then lights again
PlayGiftBoardRules.CLAIM_GAP = 1.1 -- the server takes one claim a second: any Claim rests this long after a press

-- taken: faded with a tick. claim: the next gift in order and its time has come, the one Claim. ready: its time has
-- come but an earlier gift is still to take (Claim all takes it, or the Claim before it). next: the gift the clock
-- runs toward. later: still to come after that.
export type CardState = "taken" | "claim" | "ready" | "next" | "later"

export type CardView = {
	index: number,
	state: CardState,
	left: number, -- seconds until its time, 0 once it has come
	minutes: number, -- the minute of play it opens at
}

export type Strip = {
	played: number, -- seconds played today
	nextIn: number?, -- seconds until the next gift's time, nil when one waits or all are taken
	fill: number, -- the bar, 0 to 1: from the last gift's minute to the next one's, full while one waits
	waiting: number, -- gifts whose time has come and that are not taken
	done: boolean, -- every gift of today taken
}

local function safe(seconds: number): number
	if seconds ~= seconds or seconds == math.huge or seconds == -math.huge then
		return 0
	end
	return math.max(0, seconds)
end

function PlayGiftBoardRules.cards(seconds: number, got: number): { CardView }
	local now = safe(seconds)
	local out: { CardView } = {}
	local toward = false
	for index, step in PlayGiftRules.steps() do
		local left = math.max(0, step.at - now)
		local state: CardState
		if index <= got then
			state = "taken"
		elseif left <= 0 then
			state = if index == got + 1 then "claim" else "ready"
		elseif not toward then
			state = "next"
			toward = true
		else
			state = "later"
		end
		table.insert(out, {
			index = index,
			state = state,
			left = if state == "next" or state == "later" then left else 0,
			minutes = step.at // 60,
		})
	end
	return out
end

function PlayGiftBoardRules.strip(seconds: number, got: number): Strip
	local now = safe(seconds)
	local steps = PlayGiftRules.steps()
	local waiting = PlayGiftRules.waiting(now, got)
	local nextIn: number? = nil
	if waiting == 0 then
		for index, step in steps do
			if index > got and now < step.at then
				nextIn = step.at - now
				break
			end
		end
	end
	return {
		played = now,
		nextIn = nextIn,
		fill = PlayGiftRules.ringFill(now, got),
		waiting = waiting,
		done = got >= #steps,
	}
end

-- Whether the cards are grayed out under the "Come back tomorrow" panel (issue 3375, switch giftsTomorrow): every
-- gift of today taken and the switch on.
function PlayGiftBoardRules.comeBack(done: boolean, switchOn: boolean): boolean
	return done and switchOn
end

function PlayGiftBoardRules.what(index: number): string
	local step = PlayGiftRules.steps()[index]
	if step == nil then
		return ""
	end
	if step.reward.crate or step.reward.cosmetic then
		return "Crate" -- the crate's own picture says which; "Bubble crate" did not fit a phone's card
	end
	return CheckinViewRules.what(step.reward)
end

-- (giftBright, issue 5166) A gift in words: `title` on one line ("4 supplies"), or `amount` ("x4") over `thing`
-- ("supplies"). Each is a list, the longest first, for a card to take the first that fits.
export type Words = { title: { string }, amount: { string }, thing: { string } }

function PlayGiftBoardRules.words(index: number): Words
	local step = PlayGiftRules.steps()[index]
	if step == nil then
		return { title = { "" }, amount = { "" }, thing = { "" } }
	end
	local reward = step.reward
	if reward.crate or reward.cosmetic then
		-- "Cosmetic Crate", or only "Crate" where that is too long: its picture says which
		local name = CheckinRules.nameOf(reward)
		local kind = string.match(name, "^(.+) [Cc]rate$")
		return {
			title = { name, "Crate" },
			amount = if kind then { kind, "Crate" } else { "Crate" },
			thing = { "Crate" },
		}
	elseif reward.supplies then
		local count = 0
		for _, supply in reward.supplies do
			count += supply.uses
		end
		local known = if #reward.supplies == 1
			then CheckinViewRules.SUPPLY_WORDS[reward.supplies[1].item]
			else nil
		local things: { string } = if known then { known[2] } else { "supplies", "items" }
		local title: { string } = {}
		for _, thing in things do
			table.insert(title, `{count} {thing}`)
		end
		return { title = title, amount = { `x{count}` }, thing = things }
	elseif reward.coins then
		return {
			title = { `{reward.coins} coins`, `{reward.coins}` },
			amount = { `{reward.coins}` },
			thing = { "coins" },
		}
	end
	local what = PlayGiftBoardRules.what(index)
	return { title = { what }, amount = { what }, thing = { what } }
end

-- (giftBright) While a pressed Claim waits for the server, the gift it takes (with `all`, every waiting one) already
-- shows as taken, so a tap answers at once.
function PlayGiftBoardRules.pressed(
	views: { CardView },
	pending: boolean,
	all: boolean
): { CardView }
	if not pending then
		return views
	end
	local out: { CardView } = {}
	for _, view in views do
		local took = view.state == "claim" or (all and view.state == "ready")
		local shown = table.clone(view)
		if took then
			shown.state = "taken"
		end
		table.insert(out, shown)
	end
	return out
end

function PlayGiftBoardRules.played(seconds: number): string
	local total = math.ceil(safe(seconds))
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local secs = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end
	return string.format("%d:%02d", minutes, secs)
end

-- Whether a pressed Claim (pressed at `pressedAt`, os.clock) still waits for the server at `now`: until the count
-- of gifts taken moves past `gotAtPress`, or PENDING_SECONDS have gone by.
function PlayGiftBoardRules.pending(
	pressedAt: number?,
	gotAtPress: number?,
	got: number,
	now: number
): boolean
	if pressedAt == nil or gotAtPress == nil then
		return false
	end
	return got <= gotAtPress and now - pressedAt < PlayGiftBoardRules.PENDING_SECONDS
end

return table.freeze(PlayGiftBoardRules)
