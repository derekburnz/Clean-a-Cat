--!strict
-- LoadingScreenRules (switch loadingScreen, issue 2719): when the quick loading screen shows and what its percent
-- reads. Derek, 2026-12-09: "Sometimes player stuff takes a bit to load, not on the first join where they're just
-- getting the quick tutorial, but after that maybe put a quick loading screen with a skip button ... It just gets rid
-- of the screen is all it does. Also make sure there's no black bars on the top or bottom on phone during it."
--
-- It shows only on a join after the first (the Visits attribute, StarterRules.VISITS_ATTRIBUTE, above 1), and only
-- when the save is known soon after the client starts (SHOW_BY), so it never drops over a player who is already
-- walking about. The percent is the share of Roblox's content queue fetched since it was largest, never past 90
-- before the game says it is loaded, and never ahead of the time shown (MIN_SECONDS), so it climbs smoothly over about
-- a second. At MAX_SECONDS it reads 100 whatever is left, so a slow phone is never stuck behind it. UI/LoadingScreen
-- draws it. Pure, so the spec covers it.
--
-- Skip (switch skipClean, issue 3285; Derek, 2026-12-16: "the skip button in the loading screen looks bad"): a small
-- white and pink pill. While a gamepad is the input in use it shows the controller's B picture (PAD_HINT), and B or
-- A skips.
--
-- Save wait (switch saveWait, issue 3547; Derek, 2026-12-17: "fix no loading screen on join while save loads"): the
-- screen builds as soon as the switches are read, without waiting for the save, so the join's slow-save gap is
-- covered. Until the save is known (Visits set) the percent stays at or under NOT_LOADED_CAP, for at most
-- SAVE_MAX_SECONDS. Once it is known, a later join finishes as before; a first join goes to 100 at once (doneNow), so
-- the tutorial start is not held. A save already known when the screen would start keeps the old rule (shows).
--
-- Creep (switch saveCreep, issue 3718; Derek, 2026-12-21: "loading screen stuck on 90%"): a save that waits on another
-- server's session lock (a fast rejoin, a crashed server, a stopped Studio test) can take 5 to 40 s, and the percent
-- sat on 90 all that time. With the switch on, a percent held at NOT_LOADED_CAP for the save keeps creeping toward
-- CREEP_TOP (never 100 until the save is in or SAVE_MAX_SECONDS), so the screen never looks frozen. The server also sets
-- Visits first thing when the save loads (StarterService), before any other join work.
local LoadingScreenRules = {}

LoadingScreenRules.FLAG = "loadingScreen"
LoadingScreenRules.SKIP_FLAG = "skipClean"
LoadingScreenRules.PAD_HINT = "ButtonB" -- the Enum.KeyCode whose picture Skip shows on a gamepad: B, as a window's close
LoadingScreenRules.SHOW_BY = 6 -- seconds after the client starts: a save known later shows no screen
LoadingScreenRules.MIN_SECONDS = 1 -- the percent climbs over at least this long
LoadingScreenRules.MAX_SECONDS = 6 -- after this the screen goes whatever is still loading
LoadingScreenRules.NOT_LOADED_CAP = 0.9 -- the share the percent stops at until game:IsLoaded()
LoadingScreenRules.HOLD_SECONDS = 0.25 -- 100% stays this long before the fade
LoadingScreenRules.FADE_SECONDS = 0.35
LoadingScreenRules.SAVE_FLAG = "saveWait"
LoadingScreenRules.SAVE_MAX_SECONDS = 30 -- (saveWait) a save not in by then: the screen goes anyway
LoadingScreenRules.CREEP_FLAG = "saveCreep"
LoadingScreenRules.CREEP_TOP = 0.98 -- (saveCreep) the share a held percent creeps toward while the save is not in
LoadingScreenRules.CREEP_SECONDS = 10 -- (saveCreep) how slowly it creeps: about two thirds of the way in this long
LoadingScreenRules.SLOW_SAVE_SECONDS = 5 -- (saveCreep) a save slower than this is noted in the output

-- (saveWait) Whether the screen starts before the save is known: the switch on and Visits not set yet.
function LoadingScreenRules.waitsForSave(on: boolean, visits: unknown): boolean
	return on and visits == nil
end

-- (saveWait) Whether a screen that waited for the save goes to 100 at once: the save is a first join (Visits 1), so
-- the tutorial starts the moment the save is in. A Visits that is not a number counts as a first join too.
function LoadingScreenRules.doneNow(visits: unknown): boolean
	return type(visits) ~= "number" or visits <= 1
end

-- Whether the screen shows: the switch on, the save's joins known and above 1, within SHOW_BY of the client's start.
function LoadingScreenRules.shows(on: boolean, visits: unknown, waited: number): boolean
	return on and type(visits) == "number" and visits > 1 and waited <= LoadingScreenRules.SHOW_BY
end

-- The percent (0 to 100, whole) after `elapsed` seconds on screen, with `peak` the largest content queue seen, `queue`
-- the queue now, and `loaded` game:IsLoaded(). (saveWait) `saved` false: the save is not in yet, so the percent stays at
-- or under NOT_LOADED_CAP until SAVE_MAX_SECONDS; nil or true is the old rule. (saveCreep) `creep` true: while the save
-- is not in, a percent at NOT_LOADED_CAP keeps creeping toward CREEP_TOP instead of standing still.
function LoadingScreenRules.percent(
	elapsed: number,
	peak: number,
	queue: number,
	loaded: boolean,
	saved: boolean?,
	creep: boolean?
): number
	if elapsed ~= elapsed then
		elapsed = 0
	end
	local waiting = saved == false
	local cap = if waiting
		then LoadingScreenRules.SAVE_MAX_SECONDS
		else LoadingScreenRules.MAX_SECONDS
	if elapsed >= cap then
		return 100
	end
	local fetched = if peak > 0 then math.clamp((peak - math.max(queue, 0)) / peak, 0, 1) else 1
	if not loaded or waiting then
		fetched = math.min(fetched, LoadingScreenRules.NOT_LOADED_CAP)
	end
	local timed = math.clamp(elapsed / LoadingScreenRules.MIN_SECONDS, 0, 1)
	local share = math.min(fetched, timed)
	if waiting and creep == true and share >= LoadingScreenRules.NOT_LOADED_CAP then
		local held = math.max(elapsed - LoadingScreenRules.MIN_SECONDS, 0)
		local span = LoadingScreenRules.CREEP_TOP - LoadingScreenRules.NOT_LOADED_CAP
		share += span * (1 - math.exp(-held / LoadingScreenRules.CREEP_SECONDS))
	end
	return math.floor(share * 100 + 1e-6)
end

-- (hudReady, issue 3872) The percent while the HUD's own pictures are still awaited (`held`): never past CREEP_TOP, so
-- the screen does not leave before the buttons under it are whole.
function LoadingScreenRules.holdHud(percent: number, held: boolean): number
	return if held
		then math.min(percent, math.floor(LoadingScreenRules.CREEP_TOP * 100))
		else percent
end

-- (skipClean) Whether Skip shows the controller's button: only while a gamepad is the input in use
-- (`input` is UserInputService.PreferredInput's name).
function LoadingScreenRules.padHint(input: unknown): boolean
	return input == "Gamepad"
end

-- (skipClean) Whether a press of the key named `key` (an Enum.KeyCode's name) skips: the button shown, and A, the
-- one a small child presses first.
function LoadingScreenRules.padSkips(key: unknown): boolean
	return key == LoadingScreenRules.PAD_HINT or key == "ButtonA"
end

-- (skipClean) The letter under the button's picture, from Roblox's own name for PAD_HINT on the controller in use
-- (UserInputService:GetStringForKeyCode: "ButtonB" on an Xbox pad, "ButtonCircle" on a PlayStation pad).
function LoadingScreenRules.padLetter(name: unknown): string
	if type(name) == "string" and string.find(name, "Circle", 1, true) ~= nil then
		return "O"
	end
	return "B"
end

-- The percent to show: never lower than the one already shown.
function LoadingScreenRules.climb(shown: number, now: number): number
	return math.clamp(math.max(shown, now), 0, 100)
end

return table.freeze(LoadingScreenRules)
