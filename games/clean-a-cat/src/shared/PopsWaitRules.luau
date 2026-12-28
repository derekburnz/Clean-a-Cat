--!strict
-- PopsWaitRules (switch popsWait, issue 3193). Round 5 of the wash loop polish (Derek, 2026-12-15: "the fun part of
-- the game is meant to be the most polished frictionless experience"; Studio report
-- docs/playtests/2026-12-15-wash-loop-timing-r5.md) found three pop-ups that came at the wrong moment. With the
-- switch on:
--   * a reward popup ("You got a crate! Open it in Pets", "Sherbet left you a crate!") waits out the whole wash loop:
--     the recap card, the Next cat walk, the cat in the arms, the cat in the tub, the wash and the moment after it.
--     recapCalm held it only for the recap, so it showed during the walk and the wash's start closed it before a
--     child could read it. It shows once the player has stood free for STILL seconds, and a popup the wash screen
--     takes down comes back the same way (`holds`, `track`, `ready`). A popup over an open window (something just
--     bought or claimed there) is not held.
--   * (switch questFinale, issue 4990) it also waits out the Main Quest's final scene, from the last quest's pay to the
--     scene's end, over an open window too: "Main Quest: +1 Cosmetic Crate!" lay over the hotel's own scene.
--   * a popup that says "Tap to close" stays until it is tapped (`stays`). The pet reveal card always did.
--   * "Find us again! Favorite" waits for the player's first finished wash of the visit (`favouriteDue`); it came at
--     join. And no ask starts during a Next cat fetch or its walk (`askFree`).
--   * the finger hint's wait starts again when a finger lifts (`hintSince`): a finger held still for the wait and then
--     lifted showed the hint 0.12 s after the stroke.
-- Pure, so tests/specs/PopsWaitRules.spec.luau covers it; UI/init, UI/HUD/ShowHow, AskController and
-- FavouriteAskController read it.
local PopsWaitRules = {}

PopsWaitRules.FLAG = "popsWait"

-- Seconds the player stays free before a held popup shows. It also covers the short gaps inside the loop (the cat
-- leaves the arms a moment before the server says it is in the tub).
PopsWaitRules.STILL = 1.5
-- Seconds after the wash screen closes that still count as the wash: the photo and the recap card follow.
PopsWaitRules.AFTER_WASH = 4
-- At most this many popups wait; past that the oldest goes (its reward is in Pets or the coin pill all the same).
PopsWaitRules.MOST = 4

-- What the player's device sees now.
export type Look = {
	window: boolean, -- a window is open
	recap: boolean, -- the recap card or strip is up
	wash: boolean, -- the wash screen is up, or closed less than AFTER_WASH ago
	tub: boolean, -- a cat is in the tub
	arms: boolean, -- a cat in the player's arms
	fetch: boolean, -- a Next cat fetch is under way
	walk: boolean, -- the Next cat walk moves the player
	finale: boolean, -- the Main Quest's final scene plays, or is due with the player at their spa
}

-- Whether a reward popup waits now.
function PopsWaitRules.holds(look: Look, on: boolean): boolean
	if not on then
		return false
	end
	if look.finale then
		return true
	end
	if look.window then
		return false
	end
	return look.recap or look.wash or look.tub or look.arms or look.fetch or look.walk
end

-- When the free time began, after a look at `now`: `since` kept while free (or `now` as it starts), nil while held.
function PopsWaitRules.track(since: number?, held: boolean, now: number): number?
	if held then
		return nil
	end
	return since or now
end

-- Whether free time that began at `since` has lasted STILL by `now`.
function PopsWaitRules.ready(since: number?, now: number): boolean
	return since ~= nil and now - since >= PopsWaitRules.STILL
end

-- Whether the wash screen, closed at `closedAt` (nil: never this visit), still counts as up at `now`.
function PopsWaitRules.afterWash(closedAt: number?, now: number): boolean
	return closedAt ~= nil and now - closedAt < PopsWaitRules.AFTER_WASH
end

-- Whether a popup that says "Tap to close" stays until tapped.
function PopsWaitRules.stays(on: boolean): boolean
	return on
end

-- Whether the favourite ask is due: `due` as the server says, and with the switch on only after `washes` finished
-- washes this visit.
function PopsWaitRules.favouriteDue(due: boolean, washes: number, on: boolean): boolean
	return due and (not on or washes >= 1)
end

-- Whether the screen is free for an ask as far as the Next cat fetch goes.
function PopsWaitRules.askFree(fetch: boolean, walk: boolean, on: boolean): boolean
	return not (on and (fetch or walk))
end

-- The time the finger hint counts its wait from, after a touch report: `now` as a finger lifts, else `since`.
function PopsWaitRules.hintSince(
	since: number,
	wasTouching: boolean,
	touching: boolean,
	now: number,
	on: boolean
): number
	if on and wasTouching and not touching then
		return now
	end
	return since
end

return table.freeze(PopsWaitRules)
