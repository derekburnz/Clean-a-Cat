--!strict
-- BellIntroRules (switch bellIntro, issue 3393; Derek, 2026-12-16: "the winter event gacha / bells are not obvious ...
-- if they get bells do a quick scene showing the gacha (make sure its quick so people don't get fed up) can have a
-- loading skip button in bottom right so people can see that they can almost skip"). When the Event Booth intro is
-- owed, when the client may start it and how its Skip bar fills. Pure, so tests/specs/BellIntroRules.spec.luau
-- covers it.
--
-- The server decides: BellService sets the Player attribute BellIntro while the intro is owed (the switch on, the event
-- running, the opening done, bells held, never seen). The client starts the scene when calm and asks the server to mark
-- it seen with BellIntroSeen() the moment it starts, so a save sees it once and a player who leaves mid-scene is never
-- shown it twice.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local BellIntroRules = {}

BellIntroRules.FLAG = "bellIntro"
BellIntroRules.ATTRIBUTE = "BellIntro"
BellIntroRules.REMOTE = "BellIntroSeen"
BellIntroRules.SECONDS = 4 -- the way in and the look; the Skip bar fills over this (introQuick: QUICK_TIMES)
BellIntroRules.TAP_AFTER = 0 -- Skip works at once: nobody is ever stuck behind the scene
BellIntroRules.SHOW_SPOT_SECONDS = 0.6 -- the camera's glide in and out (WashCamera's own ease)
BellIntroRules.WAIT_MAX = 60 -- seconds the client waits for calm before it gives up until the next join
-- (switch introAfterRecap, issue 3879) the intro waits for the wash results card to close
BellIntroRules.RESULTS_FLAG = "introAfterRecap"
-- Seconds after the results were last seen on screen: the client looks once a second, so this leaves at least half a
-- second after the card closes for its coins to fly.
BellIntroRules.AFTER_RESULTS = 1.5
-- (switch introNoWash, issue 4166; Derek 2026-12-23: "after like 3rd cat showed camera in middle of map during a
-- wash minigame") the intro also waits while a wash is on its way in or another scripted shot has the camera
BellIntroRules.WASH_FLAG = "introNoWash"
-- (switch introDoorCat, issue 4485) a customer's cat waiting at the counter, there in nearly every running spa, no longer
-- keeps the intro away: only one in the player's arms does. And it waits for the first main quests, so the first
-- minutes stay the wash's own.
BellIntroRules.DOOR_FLAG = "introDoorCat"
BellIntroRules.QUESTS_FIRST = 2 -- main quests claimed before the intro
BellIntroRules.OPENING_DONE = 2 -- SudsRules.DONE: washed and named, the opening is over

-- (switch introQuick, issue 4578; Derek, 2026-12-25: "make the scene where it shows the town much faster like a quick
-- 2 seconds") The scene's times in seconds. `glide` is the way in and is part of `look`, the time until the way out
-- starts (the Skip bar fills over it); `out` is the way back. The whole scene is look + out: 2 quick, 4.5 before.
export type Times = { glide: number, look: number, out: number }
BellIntroRules.QUICK_FLAG = "introQuick"
BellIntroRules.TIMES = { glide = 0.8, look = BellIntroRules.SECONDS, out = 0.5 } :: Times
BellIntroRules.QUICK_TIMES = { glide = 0.4, look = 1.65, out = 0.35 } :: Times

function BellIntroRules.times(quick: boolean): Times
	return if quick then BellIntroRules.QUICK_TIMES else BellIntroRules.TIMES
end

-- Whether the server owes the intro: `on` the switch, `running` the event, `suds` the save's opening stage, `bells`
-- the bells held and `seen` the save's bellsIntro mark.
function BellIntroRules.owed(
	on: boolean,
	running: boolean,
	suds: unknown,
	bells: unknown,
	seen: unknown
): boolean
	if not (on and running) or seen == true then
		return false
	end
	if type(suds) ~= "number" or suds < BellIntroRules.OPENING_DONE then
		return false
	end
	return type(bells) == "number" and bells > 0
end

-- Whether the client may start now: the intro is owed and nothing else holds the screen.
function BellIntroRules.calm(
	owed: unknown,
	window: boolean,
	washing: boolean,
	carrying: boolean,
	busy: boolean
): boolean
	return owed == true and not (window or washing or carrying or busy)
end

-- (switch introNoWash, issue 4166) Whether a wash has the screen, for calm's `washing`: `active` the wash view is up,
-- `wanted` it is held or on its way in (Spa/WashView.wanted: the view is not up yet between "Put in tub" and the
-- veil's swap, and the intro started in that gap, over the wash), `scripted` some scripted shot has the camera. With
-- the switch off (`on` false) only `active` counts, as before.
function BellIntroRules.washing(
	on: boolean,
	active: boolean,
	wanted: boolean,
	scripted: boolean
): boolean
	if not on then
		return active
	end
	return active or wanted or scripted
end

-- (switch introDoorCat) Whether the player's cat (CarryRules.ATTRIBUTE) keeps the intro waiting. With the switch off
-- (`on` false) a cat at the counter does too, as before.
function BellIntroRules.carrying(on: boolean, where: unknown): boolean
	return if on then where == CarryRules.ARMS else where ~= nil
end

-- (switch introDoorCat) Whether the guide at `at` (GuideRules.AT_ATTRIBUTE) is still on its list's first quests. With
-- no guide place there is nothing to wait for.
function BellIntroRules.tooSoon(on: boolean, at: unknown): boolean
	if not on or type(at) ~= "number" or at ~= at then
		return false
	end
	local _, base = GuideRules.listAt(at)
	return at - base <= BellIntroRules.QUESTS_FIRST
end

-- (switch introAfterRecap, issue 3879) Whether the wash's results still have the screen, so the intro waits: the
-- recap card or strip is open or on its way (the cat leaving, the photo printing), or a tapped waiting cat is being
-- fetched to the tub.
function BellIntroRules.resultsHold(
	recapOpen: boolean,
	recapComing: boolean,
	catLeaving: boolean,
	fetching: boolean
): boolean
	return recapOpen or recapComing or catLeaving or fetching
end

-- (introAfterRecap) Whether the results are far enough behind: `since` seconds since they last held the screen.
function BellIntroRules.settled(since: number): boolean
	return since >= BellIntroRules.AFTER_RESULTS
end

-- How full the Skip bar is, 0 to 1, `elapsed` seconds into a scene whose look lasts `look` seconds.
function BellIntroRules.fill(elapsed: number, look: number): number
	if elapsed ~= elapsed or elapsed <= 0 then
		return 0
	end
	return math.min(elapsed / look, 1)
end

-- Whether the look is over and the camera starts back.
function BellIntroRules.over(elapsed: number, look: number): boolean
	return elapsed == elapsed and elapsed >= look
end

-- The scene's words, kept short and beside pictures: bell, then Snow Globe.
BellIntroRules.LINE_BELLS = "Wash cats to earn bells"
BellIntroRules.LINE_GLOBE = "Spin the Snow Globe at the Event Booth"

return BellIntroRules
