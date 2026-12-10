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
local LoadingScreenRules = {}

LoadingScreenRules.FLAG = "loadingScreen"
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

-- The percent to show: never lower than the one already shown.
function LoadingScreenRules.climb(shown: number, now: number): number
	return math.clamp(math.max(shown, now), 0, 100)
end

return table.freeze(LoadingScreenRules)
