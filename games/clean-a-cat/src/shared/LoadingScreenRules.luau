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

-- Whether the screen shows: the switch on, the save's joins known and above 1, within SHOW_BY of the client's start.
function LoadingScreenRules.shows(on: boolean, visits: unknown, waited: number): boolean
	return on and type(visits) == "number" and visits > 1 and waited <= LoadingScreenRules.SHOW_BY
end

-- The percent (0 to 100, whole) after `elapsed` seconds on screen, with `peak` the largest content queue seen, `queue`
-- the queue now, and `loaded` game:IsLoaded().
function LoadingScreenRules.percent(
	elapsed: number,
	peak: number,
	queue: number,
	loaded: boolean
): number
	if elapsed ~= elapsed then
		elapsed = 0
	end
	if elapsed >= LoadingScreenRules.MAX_SECONDS then
		return 100
	end
	local fetched = if peak > 0 then math.clamp((peak - math.max(queue, 0)) / peak, 0, 1) else 1
	if not loaded then
		fetched = math.min(fetched, LoadingScreenRules.NOT_LOADED_CAP)
	end
	local timed = math.clamp(elapsed / LoadingScreenRules.MIN_SECONDS, 0, 1)
	return math.floor(math.min(fetched, timed) * 100 + 1e-6)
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
