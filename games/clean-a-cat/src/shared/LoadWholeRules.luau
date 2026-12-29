--!strict
-- LoadWholeRules (switch loadWhole, issue 4555; Derek 2026-12-25: "sometimes loading screen finishes without skipping
-- before everything (mostly ui is needed) is actually loaded"): what the loading screen waits for before it leaves by
-- itself. joinFast started its last second as soon as the save was in, before the server had sent the coins, builds,
-- pets and quests; the HUD's pictures were awaited 10 s from the client's start, all used up on a slow device; and a
-- save slower than 30 s ended the screen the moment it came.
--
-- With the switch on every one of these must be in (missing): the save, the client's controllers, the server's join
-- sends (the JoinSent remote, sent last), the game itself, the HUD's pictures and, for a player who has them, the menu
-- buttons on screen. SETTLE seconds later the screen leaves. A first join has no menu yet, so it waits only for the
-- save, the controllers and the sends and then goes at once: the tutorial is not held.
--
-- (switch introWait, issue 5062) The opening's truck stands still until the game has loaded, so a first join that left
-- at once looked at a still street. With it on a first join waits for the game too, FIRST_MOST seconds at most.
--
-- MOST_SECONDS after the save it leaves whatever is missing. That time counts frames, each FRAME_MOST at most, so a
-- device that stood still for 20 s while it built the menus has not used it up. Pure: tests/specs/LoadWholeRules.spec.
local LoadWholeRules = {}

LoadWholeRules.FLAG = "loadWhole"
LoadWholeRules.FIRST_FLAG = "introWait"
LoadWholeRules.REMOTE = "JoinSent" -- () server -> client, once, after everything else a join sends
LoadWholeRules.MOST_SECONDS = 20 -- seconds past the save: the screen leaves then whatever is missing
LoadWholeRules.FIRST_MOST = 10 -- (introWait) seconds a first join waits for the game alone, by the clock, not by frames
LoadWholeRules.FRAME_MOST = 0.25 -- the most one frame counts toward MOST_SECONDS
LoadWholeRules.SETTLE = 0.5 -- seconds everything has been in before 100%: the last words and buttons are drawn

export type Look = {
	first: boolean, -- a first join: no menu yet
	saved: boolean, -- the save is in
	started: boolean, -- every controller has started
	sent: boolean, -- the server has sent all it sends at join
	loaded: boolean, -- game:IsLoaded()
	pictures: boolean, -- every HUD picture can be drawn
	menu: boolean, -- the menu buttons are on screen, or this player has none yet
}

-- The first thing still missing, in the order a join brings them; nil once the screen may leave. `firstWaits`: introWait.
function LoadWholeRules.missing(look: Look, firstWaits: boolean?): string?
	if not look.saved then
		return "save"
	elseif not look.started then
		return "controllers"
	elseif not look.sent then
		return "server state"
	elseif look.first then
		return if firstWaits and not look.loaded then "game" else nil
	elseif not look.loaded then
		return "game"
	elseif not look.pictures then
		return "HUD pictures"
	elseif not look.menu then
		return "menu buttons"
	end
	return nil
end

-- The time waited past the save after one more frame of `dt` seconds.
function LoadWholeRules.waited(before: number, dt: number): number
	return before + math.clamp(if dt == dt then dt else 0, 0, LoadWholeRules.FRAME_MOST)
end

-- Whether the wait past the save is used up.
function LoadWholeRules.over(waited: number): boolean
	return waited >= LoadWholeRules.MOST_SECONDS
end

-- (introWait) Whether a first join has waited long enough for the game: `heldFor` is the seconds since only the game was
-- missing, nil while it is not.
function LoadWholeRules.firstOver(heldFor: number?): boolean
	return heldFor ~= nil and heldFor >= LoadWholeRules.FIRST_MOST
end

-- Whether the menu needs no more waiting: a player who has not washed the first cat has no menu buttons yet.
function LoadWholeRules.menuIn(washed: unknown, shown: boolean): boolean
	return washed ~= true or shown
end

return table.freeze(LoadWholeRules)
