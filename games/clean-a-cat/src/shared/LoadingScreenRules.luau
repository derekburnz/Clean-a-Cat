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
--
-- Fast (switch joinFast, issue 3997; Derek, 2026-12-22: "gotta make the loading screen faster somehow it takes
-- forever"): the percent above follows Roblox's whole download queue (every mesh, sound and picture of the street,
-- and the game's own join preload, which keeps refilling it), so the screen nearly always sat until MAX_SECONDS, then
-- waited for the HUD's pictures on top. With the switch on the screen waits only for what the player needs to start:
-- the save, the game itself (game:IsLoaded()) and the HUD's own pictures. FAST_SETTLE seconds after the save and the
-- game are in, the time the player's own spa takes to show (or at once when nothing is left to fetch), it leaves as
-- soon as the pictures are in too (fastPercent). The time floor (MIN_SECONDS), the save's cap (SAVE_MAX_SECONDS) and
-- the creep stay.
--
-- Slow (switch saveSlow, issue 4461): when Roblox cannot load the save, the screen left after SAVE_MAX_SECONDS and the
-- player stood in a game where nothing works. With the switch on it stays while the save is still coming, for as long
-- as the server keeps trying (SaveWaitRules.MAX_SECONDS, then it sends the player off with a message), and after
-- SLOW_SAY_SECONDS the line under Skip says the cats are safe (LoadingTipRules.SLOW).
--
-- Whole (switch loadWhole, issue 4555): the screen waits for all of LoadWholeRules.missing, not only the save and the
-- game (wholePercent).
local LoadWholeRules = require(script.Parent:WaitForChild("LoadWholeRules"))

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
LoadingScreenRules.SLOW_FLAG = "saveSlow"
LoadingScreenRules.SLOW_MAX_SECONDS = 150 -- (saveSlow) past the server's limit and one wait between its tries, so it speaks first
LoadingScreenRules.SLOW_SAY_SECONDS = 15 -- (saveSlow) a save slower than this gets the line that says so
LoadingScreenRules.FAST_FLAG = "joinFast"
-- (skipNow, issue 4178; Derek 2026-12-23: "IF SKIPPING loading screen at start nothing loads") Skip also ends the wait
-- the screen was covering: the HUD's buttons show at once (HUD/PictureReady.skip). The rest is PreloadRules.NOW_FLAG.
LoadingScreenRules.NOW_FLAG = "skipNow"
LoadingScreenRules.FAST_SETTLE = 1 -- (joinFast) seconds the screen stays once the save and the game are in

-- (saveWait) Whether the screen starts before the save is known: the switch on and Visits not set yet.
function LoadingScreenRules.waitsForSave(on: boolean, visits: unknown): boolean
	return on and visits == nil
end

-- (saveWait) Whether a screen that waited for the save goes to 100 at once: the save is a first join (Visits 1), so
-- the tutorial starts the moment the save is in. A Visits that is not a number counts as a first join too.
function LoadingScreenRules.doneNow(visits: unknown): boolean
	return type(visits) ~= "number" or visits <= 1
end

-- (saveSlow) The longest the screen stays for a save: `slow` is the switch, `saved` whether the save is in (nil: known
-- when the screen was built).
function LoadingScreenRules.saveMax(slow: boolean, saved: boolean?): number
	return if slow and saved == false
		then LoadingScreenRules.SLOW_MAX_SECONDS
		else LoadingScreenRules.SAVE_MAX_SECONDS
end

-- (saveSlow) Whether the line under Skip says that the save is slow.
function LoadingScreenRules.saysSlow(slow: boolean, saved: boolean?, elapsed: number): boolean
	return slow and saved == false and elapsed >= LoadingScreenRules.SLOW_SAY_SECONDS
end

-- Whether the screen shows: the switch on, the save's joins known and above 1, within SHOW_BY of the client's start.
function LoadingScreenRules.shows(on: boolean, visits: unknown, waited: number): boolean
	return on and type(visits) == "number" and visits > 1 and waited <= LoadingScreenRules.SHOW_BY
end

-- The percent (0 to 100, whole) after `elapsed` seconds on screen, with `peak` the largest content queue seen, `queue`
-- the queue now, and `loaded` game:IsLoaded(). (saveWait) `saved` false: the save is not in yet, so the percent stays at
-- or under NOT_LOADED_CAP until SAVE_MAX_SECONDS; nil or true is the old rule. (saveCreep) `creep` true: while the save
-- is not in, a percent at NOT_LOADED_CAP keeps creeping toward CREEP_TOP instead of standing still. (saveSlow) `saveMax`:
-- saveMax's answer, in place of SAVE_MAX_SECONDS.
function LoadingScreenRules.percent(
	elapsed: number,
	peak: number,
	queue: number,
	loaded: boolean,
	saved: boolean?,
	creep: boolean?,
	saveMax: number?
): number
	if elapsed ~= elapsed then
		elapsed = 0
	end
	local waiting = saved == false
	local cap = if waiting
		then saveMax or LoadingScreenRules.SAVE_MAX_SECONDS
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

-- (joinFast, issue 3997) Whether the player's own side is in after `elapsed` seconds on screen: the save (`saved`;
-- nil counts as in, the screen was built with the save known) and the game (`loaded`, or MAX_SECONDS on screen, so
-- a place that never reports loaded cannot hold it).
function LoadingScreenRules.fastIn(elapsed: number, saved: boolean?, loaded: boolean): boolean
	return saved ~= false and (loaded or elapsed >= LoadingScreenRules.MAX_SECONDS)
end

-- (joinFast, issue 3997) The percent (0 to 100, whole) after `elapsed` seconds on screen with the fast rule.
-- `inFor` is how many seconds ago fastIn first held, nil while it does not. Until then the percent climbs to
-- NOT_LOADED_CAP over MIN_SECONDS and, with `creep`, keeps creeping toward CREEP_TOP. From then it goes the rest of
-- the way over FAST_SETTLE, or at once when the content `queue` is empty; never ahead of the time floor, and never
-- past CREEP_TOP while the HUD's own pictures are still awaited (`picturesHeld`), so a late picture adds no settle
-- of its own. At SAVE_MAX_SECONDS (or `saveMax`, saveSlow) it reads 100 whatever is missing.
function LoadingScreenRules.fastPercent(
	elapsed: number,
	inFor: number?,
	picturesHeld: boolean,
	queue: number,
	creep: boolean?,
	saveMax: number?
): number
	if elapsed ~= elapsed then
		elapsed = 0
	end
	if elapsed >= (saveMax or LoadingScreenRules.SAVE_MAX_SECONDS) then
		return 100
	end
	local timed = math.clamp(elapsed / LoadingScreenRules.MIN_SECONDS, 0, 1)
	local share
	if inFor == nil or inFor ~= inFor then
		share = math.min(timed, LoadingScreenRules.NOT_LOADED_CAP)
		if creep == true and share >= LoadingScreenRules.NOT_LOADED_CAP then
			local held = math.max(elapsed - LoadingScreenRules.MIN_SECONDS, 0)
			local span = LoadingScreenRules.CREEP_TOP - LoadingScreenRules.NOT_LOADED_CAP
			share += span * (1 - math.exp(-held / LoadingScreenRules.CREEP_SECONDS))
		end
	else
		local settled = if queue <= 0
			then 1
			else math.clamp(inFor / LoadingScreenRules.FAST_SETTLE, 0, 1)
		local rest = 1 - LoadingScreenRules.NOT_LOADED_CAP
		share = math.min(LoadingScreenRules.NOT_LOADED_CAP + rest * settled, timed)
		if picturesHeld then
			share = math.min(share, LoadingScreenRules.CREEP_TOP)
		end
	end
	return math.floor(share * 100 + 1e-6)
end

-- (loadWhole, issue 4555) The percent (0 to 100, whole) after `elapsed` seconds on screen. `inFor` is how many seconds
-- ago everything was first in (LoadWholeRules.missing gave nil), nil while something is missing: until then it climbs
-- to NOT_LOADED_CAP over MIN_SECONDS and creeps toward CREEP_TOP, then goes the rest of the way over SETTLE.
-- `over`: the wait past the save is used up, or the save itself never came (saveMax): 100 whatever is missing.
function LoadingScreenRules.wholePercent(elapsed: number, inFor: number?, over: boolean): number
	if over then
		return 100
	end
	if inFor == nil then
		return LoadingScreenRules.fastPercent(elapsed, nil, true, 1, true, math.huge)
	end
	local top = LoadingScreenRules.NOT_LOADED_CAP
	local settled = math.clamp(inFor / LoadWholeRules.SETTLE, 0, 1)
	local timed = math.clamp(elapsed / LoadingScreenRules.MIN_SECONDS, 0, 1)
	return math.floor(math.min(top + (1 - top) * settled, timed) * 100 + 1e-6)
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
