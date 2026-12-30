--!strict
-- TreatsBoardRules: the daily treats board on the spa's wall (issue 1772, Design-Agent's spec treats-board.md), behind
-- the switch treatsBoard with checkinCard, both needed. It is the Check in card shown in the world: the same seven
-- rewards from CheckinViewRules.tiles, the same save and the same server check (the card's RequestCheckin). Nothing
-- new is paid or stored, and there is no remote of its own.
--
-- Each device places the board (Model-Agent's CleanACat_Prop_TreatsBoard) at the TreatsBoardSpot Attachment of its own
-- player's plot only, and draws it from the Player attributes CheckinReady and CheckinDays. It shows once the card has
-- something (the first day comes ready at about 3:45 of the first session), so it is not part of the first minutes.
-- A tap at its hand prompt claims today when a day waits, else opens the Check in card; nothing opens by itself. No
-- streak, timer or "come back" words: days played count, so missing one loses nothing. Pure, so
-- tests/specs/TreatsBoardRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))

local TreatsBoardRules = {}

TreatsBoardRules.FLAG = "treatsBoard"
TreatsBoardRules.ASSET = "CleanACat_Prop_TreatsBoard" -- ReplicatedStorage.Assets.<ASSET>
TreatsBoardRules.SPOT = "TreatsBoardSpot" -- an Attachment in each plot model, the board's front facing the room
TreatsBoardRules.MODEL_NAME = "TreatsBoard" -- the placed copy, in the player's own plot, on that device only
TreatsBoardRules.CARD = "Card" -- Card1 to Card7: the parts the day cards are drawn on (front face)
TreatsBoardRules.STAMP = "Stamp" -- Stamp1 to Stamp7: the paw stamp parts, shown on a taken day
TreatsBoardRules.PROMPT = "Prompt" -- the Attachment the hand prompt sits on
TreatsBoardRules.REACH = 10 -- studs
-- treatsTidy (issue 3726, Derek 2026-12-21: "present symbol but inside wall", "buggy pink squares"): the present floats
-- PRESENT_OUT studs out from the board's front so its picture never dips into the wall from a side or low angle, and a
-- taken day draws a paw in its card's corner while the bare pink Stamp parts stay hidden.
TreatsBoardRules.TIDY_FLAG = "treatsTidy"
TreatsBoardRules.PRESENT_OUT = 1.6 -- studs out from the board's front, more than half the 2.4 stud present
TreatsBoardRules.PRESENT_UP = 3.2 -- studs over the board's middle
-- treatsSnappy (issue 3871, Derek 2026-12-22: "little lag when claiming 7 day reward"): the board shows a claimed day as
-- taken at the tap, before the server's answer, and draws again only the cards that changed. The claim is pending until
-- the server's days have it, or until PENDING_SECONDS pass (the server said no), when the day waits again. The server
-- still decides and pays (CheckinService); this only changes what the board draws meanwhile.
TreatsBoardRules.SNAPPY_FLAG = "treatsSnappy"
TreatsBoardRules.PENDING_SECONDS = 5

export type Look = "today" | "next" | "got" | "plain"

-- True when the board shows: both switches on and the card has started (a day waits or one was taken).
function TreatsBoardRules.shown(isOn: (string) -> boolean, ready: number?, days: number): boolean
	return isOn(TreatsBoardRules.FLAG) and isOn(CheckinRules.FLAG) and (ready ~= nil or days > 0)
end

-- The day after today's, or the day that waits for the next day played; nil past the last day. The card's own reading.
function TreatsBoardRules.nextDay(ready: number?, days: number): number?
	local after = if ready then ready + 1 else days + 1
	return if after <= CheckinRules.DAYS then after else nil
end

-- How day card `day` looks: today (gold edge, tilted), next (lilac edge), got (dimmed with the paw stamp) or plain.
-- A day 1 waiting after day 7 starts a fresh card, so nothing shows taken then (CheckinViewRules.tiles).
function TreatsBoardRules.look(day: number, ready: number?, days: number): Look
	if CheckinRules.waits(day, ready, days) then
		return "today"
	elseif ready ~= 1 and day <= days then
		return "got"
	elseif day == TreatsBoardRules.nextDay(ready, days) then
		return "next"
	end
	return "plain"
end

-- Whether the server's `days` taken do not have the claim of day `pending` yet (nil: no claim was sent).
function TreatsBoardRules.waits(days: number, pending: number?): boolean
	return pending ~= nil and days ~= pending
end

-- (treatsSnappy) The day waiting and the days taken as the board draws them: the server's own, or, while the claim of
-- day `pending` waits for the server, what they become once it is taken (CheckinRules.claim: the days are that day).
function TreatsBoardRules.drawn(ready: number?, days: number, pending: number?): (number?, number)
	if pending ~= nil and TreatsBoardRules.waits(days, pending) then
		return nil, pending
	end
	return ready, days
end

-- (treatsSnappy) Everything a day card's drawing depends on, so a card whose key did not change is left alone.
function TreatsBoardRules.cardKey(
	icon: string,
	what: string,
	look: Look,
	tidy: boolean,
	still: boolean
): string
	return `{icon}/{what}/{look}/{tidy}/{still}`
end

-- What a tap at the board does: "claim" today's reward through the card's RequestCheckin, or "open" the card.
function TreatsBoardRules.tap(ready: number?): "claim" | "open"
	return if ready ~= nil then "claim" else "open"
end

-- The count drawn under a card's picture: the tile's own words when they are a number ("50", "x2", "+1"), else
-- nothing, so a card is one picture and one count with no words.
function TreatsBoardRules.count(what: string): string
	if string.match(what, "^[x+]?[%d,]+$") then
		return what
	end
	return ""
end

return table.freeze(TreatsBoardRules)
