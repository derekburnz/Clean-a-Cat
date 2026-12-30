--!strict
-- NotifyAskRules: Suds asks once about notifications in the first session (issue 814, switch notifyAsk with askQueue,
-- sudsBubble and longBuildOffer). The GDD's 1:45 row and Design's timeline (row notify, 105 s): Suds's bubble, and
-- Roblox's opt-in prompt only from a tap on its button. Players Roblox will not ask (under 13, or already opted in)
-- never see it, since the client asks CanPromptOptInAsync first. Shown once per save: the server keeps it in
-- save.asks[SAVE_KEY] once the client reports the bubble went up. The words are Design-Agent's (2026-11-26); the
-- notification is the build finished one (issue 816).
-- Pure, so tests/specs/NotifyAskRules.spec.luau covers it; NotifyAskService and NotifyAskController use it.
local BubbleRules = require(script.Parent:WaitForChild("BubbleRules"))
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local ComeBackRules = require(script.Parent:WaitForChild("ComeBackRules"))
local NotifyRules = require(script.Parent:WaitForChild("NotifyRules"))
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))

local NotifyAskRules = {}

NotifyAskRules.FLAG = "notifyAsk"
NotifyAskRules.ASK_ID = "notify" -- AskRules.IDS
NotifyAskRules.ATTRIBUTE = "NotifyAskDue" -- Player attribute: true while the ask is due
NotifyAskRules.SAVE_KEY = "notifyAsk" -- save.asks key: the bubble went up once
NotifyAskRules.AT = 105 -- seconds of play (1:45)

NotifyAskRules.BUBBLE = table.freeze({
	id = "notify",
	title = "Want a heads up?",
	line = "We'll tell you when a build is done. Once a day at most.",
	showMe = false,
	button = "Sure!",
}) :: BubbleRules.Bubble

-- With the switch contextAsks (issue 877; the owner: "wait until they build something to ask this one"): the ask
-- comes only once the save has started or finished a build, when "a build is done" means something to the player.
NotifyAskRules.CONTEXT_FLAG = "contextAsks"

-- Whether the ask is due for a save with `played` seconds of play that has `asked` it before. With contextAsks on
-- (`isOn`) it also needs `built`: a build started or finished.
function NotifyAskRules.due(
	played: number,
	asked: boolean,
	built: boolean?,
	isOn: ((flag: string) -> boolean)?
): boolean
	if asked then
		return false
	end
	if isOn ~= nil and isOn(NotifyAskRules.CONTEXT_FLAG) then
		return built == true
	end
	return played >= NotifyAskRules.AT
end

-- With the switch notifyAsk3 (issue 2299, Derek 2026-12-08: "maybe after 3 minutes or so, and the tutorial is done,
-- to ask them if they want to notify for next update"): the ask is due only once the first session's tutorial is
-- done (past SpaRules.TUTORIAL_ENDS_AT of play and a customer served, as the TutorialDone badge counts it) and this
-- session has lasted SESSION_AT seconds. It covers the events and the daily come back message, so it no longer waits
-- for a build (contextAsks) or the build notification (longBuildOffer). Derek's one exception to "no menu opens by
-- itself": a bubble, not a window, once a save, and only a tap on its button opens Roblox's prompt. Turning
-- notifyAsk3 off puts back notifyAsk's 1:45 ask (the rollback).
NotifyAskRules.FLAG3 = "notifyAsk3"
NotifyAskRules.SESSION_AT = 3 * 60 -- seconds of this session (3:00)

NotifyAskRules.BUBBLE3 = table.freeze({
	id = "notify",
	title = "Want a nudge for new stuff?",
	line = "A ding for new events and your daily spa news.",
	showMe = false,
	button = "Sure!",
	icon = "bell",
}) :: BubbleRules.Bubble

-- Whether the first session's tutorial is over after `played` seconds of play with `served` a customer (stars > 0).
function NotifyAskRules.tutorialDone(played: number, served: boolean): boolean
	return served and played == played and played >= SpaRules.TUTORIAL_ENDS_AT
end

-- notifyAsk3: whether the ask is due `session` seconds into this session, for a save with `played` seconds of play in
-- all, that has `served` a customer and has `asked` before.
function NotifyAskRules.due3(
	session: number,
	played: number,
	served: boolean,
	asked: boolean
): boolean
	if asked then
		return false
	end
	return NotifyAskRules.tutorialDone(played, served)
		and session == session
		and session >= NotifyAskRules.SESSION_AT
end

-- With the switch notifyAskTrue (issue 3060, QA's pick in PR 3059): notifyAsk3's ask promises only what the game
-- really sends. No event message exists and the daily come back message is not sent yet, so it names the build
-- finished ding alone. Turning notifyAskTrue off puts back BUBBLE3's line (the rollback).
NotifyAskRules.TRUE_FLAG = "notifyAskTrue"

NotifyAskRules.BUBBLE3_TRUE = table.freeze({
	id = "notify",
	title = "Want a heads up?",
	line = "A ding when your build is done.",
	showMe = false,
	button = "Sure!",
	icon = "bell",
}) :: BubbleRules.Bubble

-- With the switch eventAsk (Derek 2026-12-16: "ask players to turn on notifications for next event ... sometime
-- throughout min 1-3, if they don't have notifications on already"): the ask is due from EVENT_AT seconds into this
-- session, tutorial or not; the ask queue (AskController) keeps it out of washes, recaps and any open window, so it
-- comes at the first calm moment after that. Once a save (save.asks), only where Roblox would prompt
-- (CanPromptOptInAsync is false for anyone already opted in), and only a tap on its button opens Roblox's prompt. It
-- promises only the next event's message, so it is offered only where the server can send one
-- (NotifyRules.EVENT_READY_ATTRIBUTE). Turning eventAsk off puts back the other asks (the rollback).
NotifyAskRules.EVENT_FLAG = "eventAsk"
NotifyAskRules.EVENT_AT = 60 -- seconds of this session (1:00)

NotifyAskRules.BUBBLE_EVENT = table.freeze({
	id = "notify",
	title = "Want a heads up?",
	line = "A ding when the next event starts.",
	showMe = false,
	button = "Sure!",
	icon = "bell",
}) :: BubbleRules.Bubble

-- (switch comeBackReal, issue 5299) the event ask where the daily message can be sent too.
NotifyAskRules.BUBBLE_DAILY = table.freeze({
	id = "notify",
	title = "Want a heads up?",
	line = "A ding for your daily gift and the next event.",
	showMe = false,
	button = "Sure!",
	icon = "bell",
}) :: BubbleRules.Bubble

-- eventAsk: whether the ask is due `session` seconds into this session for a save that has `asked` before.
function NotifyAskRules.dueEvent(session: number, asked: boolean): boolean
	return not asked and session == session and session >= NotifyAskRules.EVENT_AT
end

-- With the switch askAfter3 (issue 4577, Derek 2026-12-25: "Don't ask for reminder popup (turn on noti's) within first
-- 3 minutes"): whichever ask the other switches pick, none is due before SESSION_AT of this visit, for new and
-- returning players. The bells a player taps themselves are not asks and stay as they are. The group tile (GroupAskRules)
-- comes at about 2:45, so the ask also stays away for TILE_GAP seconds after the tile first came on screen. Turning
-- askAfter3 off puts back each ask's own time (the rollback).
NotifyAskRules.AFTER3_FLAG = "askAfter3"
NotifyAskRules.TILE_GAP = 30 -- seconds

-- askAfter3: whether it is too early for any ask, `session` seconds into this visit.
function NotifyAskRules.tooEarly(session: number, isOn: (flag: string) -> boolean): boolean
	return isOn(NotifyAskRules.AFTER3_FLAG) and not (session >= NotifyAskRules.SESSION_AT)
end

-- askAfter3: the seconds the ask still waits when the group tile first came on screen `since` seconds ago (nil: not
-- this visit); 0 when it may come now.
function NotifyAskRules.tileWait(since: number?, isOn: (flag: string) -> boolean): number
	if since == nil or not isOn(NotifyAskRules.AFTER3_FLAG) then
		return 0
	end
	return math.max(0, NotifyAskRules.TILE_GAP - since)
end

-- The bubble for the switches: notifyAsk3's words and bell when it is on (the honest line with notifyAskTrue), else
-- notifyAsk's. `dailyReady`: the server's word that it can send the daily message (ComeBackRules.READY_ATTRIBUTE).
function NotifyAskRules.bubble(
	isOn: (flag: string) -> boolean,
	dailyReady: unknown?
): BubbleRules.Bubble
	if isOn(NotifyAskRules.EVENT_FLAG) then
		return if dailyReady == true and ComeBackRules.on(isOn)
			then NotifyAskRules.BUBBLE_DAILY
			else NotifyAskRules.BUBBLE_EVENT
	end
	if not isOn(NotifyAskRules.FLAG3) then
		return NotifyAskRules.BUBBLE
	end
	return if isOn(NotifyAskRules.TRUE_FLAG)
		then NotifyAskRules.BUBBLE3_TRUE
		else NotifyAskRules.BUBBLE3
end

-- With the switch notifyReal (issue 3052): the ask comes only where the game can send what its bubble promises. Live
-- had the ask with no build_done string and no notification key, so a player said yes and no message ever came.
-- `due` is the ask as the rules above have it; `ready` is the server's word that it can send the build finished
-- message (the ReplicatedStorage attribute NotifyRules.READY_ATTRIBUTE, set by NotifyService at start). BUBBLE3
-- (notifyAsk3 without notifyAskTrue) promises event and daily messages, which no server sends yet, so it is never
-- offered; the other two bubbles promise the build finished ding and need `ready`. A held back ask is not saved as
-- seen, so it comes once the server can send. Turning notifyReal off puts the ask back as before (the rollback).
NotifyAskRules.REAL_FLAG = NotifyRules.REAL_FLAG

function NotifyAskRules.offered(
	due: boolean,
	isOn: (flag: string) -> boolean,
	ready: unknown,
	eventReady: unknown?
): boolean
	-- eventAsk promises the event message, so it needs the event message ready, not the build one, and (issue 4028)
	-- an event list the sender reads: it asked on dev for days while no message could be queued
	if due and isOn(NotifyAskRules.EVENT_FLAG) then
		return eventReady == true and NotifyRules.eventComing(isOn)
	end
	-- (buildInstant, issue 4734) builds take no time, so an ask that promises "a ding when your build is done" goes
	if
		due
		and BuildRules.allNow(isOn)
		and NotifyAskRules.bubble(isOn) ~= NotifyAskRules.BUBBLE3
	then
		return false
	end
	if not due or not isOn(NotifyAskRules.REAL_FLAG) then
		return due
	end
	if isOn(NotifyAskRules.FLAG3) and not isOn(NotifyAskRules.TRUE_FLAG) then
		return false
	end
	return ready == true
end

return table.freeze(NotifyAskRules)
