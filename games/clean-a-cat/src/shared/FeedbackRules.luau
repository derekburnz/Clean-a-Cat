--!strict
-- FeedbackRules: "Send feedback" in Settings (issue 1081, Derek 2026-11-27: "add a feedback option in settings").
-- Behind the switch feedback, off by default. A player taps one of CHOICES and may add a short note; the server
-- (FeedbackService) runs the note through Roblox's text filter, counts the choice in analytics and keeps the choice
-- and the filtered note in the DataStore STORE, one key per UTC day (dayKey), at most DAY_CAP entries a day. With
-- feedbackSender on an entry also keeps who sent it (entry, below); off, no name or user id is kept. The team reads
-- the entries with the feedback workflow (.github/workflows/feedback.yml, script tools/opencloud/feedback.sh, issue
-- 2046: by hand, or every morning for live and dev), or in Creator Hub > the game > Data Stores, and the counts in
-- its Analytics (custom event "feedback").
-- Pure, so tests/specs/FeedbackRules.spec.luau covers it.
local FeedbackRules = {}

FeedbackRules.FLAG = "feedback"
-- Switch feedbackStand (issue 1766; Derek 2026-12-04: "add a feedback station like this one from catch a cat cafe"),
-- off by default, needs feedback: Model-Agent's CleanACat_Prop_FeedbackStand stands in each spa at the plot's
-- Attachment STAND_SPOT (none placed while a plot has no such spot). Its pad's hand prompt opens the same Send feedback
-- card as Settings, with its picture choices; stepping on the pad alone opens nothing. Same checks and limits.
FeedbackRules.STAND_FLAG = "feedbackStand"
FeedbackRules.STAND_ASSET = "CleanACat_Prop_FeedbackStand"
FeedbackRules.STAND_SPOT = "SpotFeedback"
FeedbackRules.STAND_NAME = "FeedbackStand"
FeedbackRules.STAND_PAD = "Pad" -- the stand's Attachment the hand prompt sits on
FeedbackRules.STAND_REACH = 8 -- studs
-- Switch feedbackMailbox (issue 2185; Derek 2026-12-08: "move the feedback thing out of the player shop. It should just
-- be an area in the game to go to in the town circle"), off by default, needs feedback and the town ring: the mailbox
-- on Bubble Square (station MAILBOX_STATION, TownPropRules) opens the same Send feedback card. With it on, the stand in
-- each spa and Settings' Send feedback button go away. Same remote, checks, limits and save.
FeedbackRules.MAILBOX_FLAG = "feedbackMailbox"
FeedbackRules.MAILBOX_STATION = "Feedback"
FeedbackRules.MAILBOX_NAME = "TownFeedback" -- TownPropRules.NAME_PREFIX .. MAILBOX_STATION
FeedbackRules.MAILBOX_PROMPT = "Prompt" -- the mailbox's Attachment the hand prompt sits on (issue 2232)
-- Switch feedbackWalkUp (issue 2418; Derek 2026-12-08: "having stands that automatically open when you go up to them
-- are nice"), off by default, with walkUpStands: the mailbox opens its card on walking into its ring (WalkUpController)
-- instead of by its hand prompt. A keyboard player gets the cursor in the note only once they have stood still
-- STILL_SECONDS (focusReady), so a held W never types "www"; touch and gamepad players get no keyboard until they tap
-- the box. Nothing to claim there, so no red "!".
FeedbackRules.WALK_UP_FLAG = "feedbackWalkUp"
FeedbackRules.STILL_SECONDS = 0.4
FeedbackRules.FOCUS_WAIT = 20 -- seconds after the ring opened the card that the cursor may still be given
-- Switch feedbackSender (issue 4603; Derek 2026-12-25: "Make sure the feedback also records the user that sends it",
-- "like their username"), off by default: an entry also keeps the username and the user id (a username can change), both
-- read from the Player on the server. They stay in STORE: never in analytics, on a screen or in a public log. A Roblox
-- data deletion request is answered with tools/opencloud/feedback-erase.sh.
FeedbackRules.SENDER_FLAG = "feedbackSender"
-- Switch feedbackNoteKept (issue 4710; Derek 2026-12-25: "feedback choices being saved but not text"), off by default:
-- the filter is asked up to FILTER_TRIES times, FILTER_WAIT seconds apart, when it fails or answers nothing for a text
-- that had something in it (`read`, below), and an entry whose text could not be kept says why in noteLost.
FeedbackRules.KEPT_FLAG = "feedbackNoteKept"
FeedbackRules.FILTER_TRIES = 3
FeedbackRules.FILTER_WAIT = 1.5
FeedbackRules.CLOSE_WAIT = 20 -- seconds a closing server waits for feedback on its way (Roblox gives 30)
-- Switch feedbackText (issue 5033; Derek 2026-12-28: "make the feedback thing more centred around sending text"), off
-- by default: typed words are the feedback. The card's text box comes first and is large, a send needs words (the
-- server keeps nothing for one without), and the choice is an optional tag: NO_CHOICE stands in when none was tapped.
FeedbackRules.TEXT_FLAG = "feedbackText"
FeedbackRules.TEXT_MAX = 300 -- characters (bytes), in place of NOTE_MAX
FeedbackRules.NO_CHOICE = "text"
FeedbackRules.REMOTE = "SendFeedback"
FeedbackRules.STORE = "Feedback_v1"
FeedbackRules.STUDIO_STORE = "Feedback_v1_Studio" -- a Studio test never mixes with players' feedback
FeedbackRules.NOTE_MAX = 140 -- characters (bytes, as Guard.text counts)
FeedbackRules.PER_VISIT = 3 -- sends a player may make in one visit
FeedbackRules.DAY_CAP = 500 -- entries kept a day; past it the choice is still counted in analytics
FeedbackRules.THANKS = "Thanks! We read every one." -- Design-Agent's words
-- Player attribute: how many times the player sent feedback this visit (absent before the first), so Settings can
-- show "Sent, thank you" and stop offering it at PER_VISIT.
FeedbackRules.SENT_ATTRIBUTE = "FeedbackSent"

-- Whether the stand in each spa stands: feedback and feedbackStand on, the mailbox not.
function FeedbackRules.standOn(isOn: (string) -> boolean): boolean
	return isOn(FeedbackRules.FLAG)
		and isOn(FeedbackRules.STAND_FLAG)
		and not isOn(FeedbackRules.MAILBOX_FLAG)
end

-- Whether Settings offers "Send feedback": feedback on, the mailbox not.
function FeedbackRules.settingsOn(isOn: (string) -> boolean): boolean
	return isOn(FeedbackRules.FLAG) and not isOn(FeedbackRules.MAILBOX_FLAG)
end

-- Whether the mailbox's prompt works: feedback and feedbackMailbox on.
function FeedbackRules.mailboxOn(isOn: (string) -> boolean): boolean
	return isOn(FeedbackRules.FLAG) and isOn(FeedbackRules.MAILBOX_FLAG)
end

-- (feedbackWalkUp) Whether the mailbox opens on walking up: the mailbox works and feedbackWalkUp is on.
function FeedbackRules.walkUpOn(isOn: (string) -> boolean): boolean
	return FeedbackRules.mailboxOn(isOn) and isOn(FeedbackRules.WALK_UP_FLAG)
end

-- (feedbackWalkUp) Whether a card the ring opened puts the cursor in the note now: only for a keyboard player
-- (`input` is UserInputService.PreferredInput's name) who has stood still `still` seconds, and only once.
function FeedbackRules.focusReady(input: string, still: number, given: boolean): boolean
	return not given
		and input == "KeyboardAndMouse"
		and still == still
		and still >= FeedbackRules.STILL_SECONDS
end

-- The tap choices, in the window's order: our ids (the window's words are Design-Agent's).
FeedbackRules.CHOICES = table.freeze({ "love", "hard", "bug", "idea" }) :: { string }

-- Why typed text was not kept: the filter answered nothing ("empty"), could not be asked ("error"), or hid all of it
-- ("hidden"). Also the analytics field in place of no_note, so each is a valid one.
export type Lost = "empty" | "error" | "hidden"

export type Entry = {
	choice: string,
	note: string?,
	at: number,
	placeVersion: number,
	name: string?, -- (feedbackSender) the sender's username when it was sent
	userId: number?, -- (feedbackSender) the sender's user id
	noteLost: Lost?, -- (feedbackNoteKept) text was typed and none of it kept: why. Never the text itself
}

export type Sender = { Name: string, UserId: number }

-- One entry to keep. `sender` is the Player with feedbackSender on, nil with it off; `lost` only with feedbackNoteKept.
function FeedbackRules.entry(
	choice: string,
	note: string?,
	at: number,
	placeVersion: number,
	sender: Sender?,
	lost: Lost?
): Entry
	return {
		choice = choice,
		note = note,
		at = at,
		placeVersion = placeVersion,
		name = if sender then sender.Name else nil,
		userId = if sender then sender.UserId else nil,
		noteLost = lost,
	}
end

-- The day's key for time `now` (os.time()): "YYYY-MM-DD" in UTC.
function FeedbackRules.dayKey(now: number): string
	return os.date("!%Y-%m-%d", now) :: string
end

-- The longest note a player may type now.
function FeedbackRules.noteMax(isOn: (string) -> boolean): number
	return if isOn(FeedbackRules.TEXT_FLAG) then FeedbackRules.TEXT_MAX else FeedbackRules.NOTE_MAX
end

-- (feedbackText) How many px of a text box `high` px tall with its top at `top` are seen above a phone's keyboard whose
-- top is at `keyTop` (nil: no keyboard); at least `least` (one line), however high the keyboard. All real px.
function FeedbackRules.seenAbove(top: number, high: number, keyTop: number?, least: number): number
	return if keyTop then math.clamp(keyTop - top, math.min(least, high), high) else high
end

-- A note as typed, trimmed: nil when there is none or it is longer than `most` (NOTE_MAX) or not text.
function FeedbackRules.cleanNote(raw: unknown, most: number?): string?
	if type(raw) ~= "string" then
		return nil
	end
	local text = string.gsub(raw, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if #text == 0 or #text > (most or FeedbackRules.NOTE_MAX) or utf8.len(text) == nil then
		return nil
	end
	return text
end

-- A filtered note worth keeping: nil when the filter gave nothing, or hid all of it (only #s and spaces left).
function FeedbackRules.kept(filtered: string?): string?
	if filtered == nil or string.match(filtered, "^[#%s]*$") ~= nil then
		return nil
	end
	return filtered
end

-- (feedbackNoteKept) What the filter's answer to a typed text gives: the note to keep, or why there is none. `filtered`
-- is nil when the filter could not be asked.
function FeedbackRules.read(filtered: string?): (string?, Lost?)
	if filtered == nil then
		return nil, "error"
	elseif string.match(filtered, "^%s*$") ~= nil then
		return nil, "empty"
	end
	local note = FeedbackRules.kept(filtered)
	return note, if note == nil then "hidden" else nil
end

-- The day's list with `entry` added: a list that is not a list starts again; a full day keeps what it has.
-- Gives the new list and whether the entry went in.
function FeedbackRules.append(old: unknown, entry: Entry): ({ Entry }, boolean)
	local list: { Entry } = if type(old) == "table" then old :: { Entry } else {}
	if #list >= FeedbackRules.DAY_CAP then
		return list, false
	end
	table.insert(list, entry)
	return list, true
end

return table.freeze(FeedbackRules)
