--!strict
-- CalmRules: a calm first minute (switch calmStart, issue 1604; Sync-Agent's run on dev, 2026-12-03: "The Starter
-- Pack ad shows from second 1, before step 1 ... The Check-in card opened by itself at about 9 minutes, in the middle
-- of play ... 'A new pet, how cute! a like helps' opened by itself after the first wash"). Three rules:
--   * an offer or a like ask waits until the first session has settled: the tutorial's time is up and the first cat
--     is washed. Time alone let a slow first wash run past 2:45 with the tutorial still going. A save that never
--     washes a cat still settles after CAP of play, so nothing waits for ever;
--   * on dev the starterAlways switch keeps the pack on offer for testing, and it no longer skips that wait, so a new
--     save on dev sees what a new player on live sees;
--   * a card that opens by itself (the ask queue: check in, the like ask, the tips) also waits until the player
--     stands still, so it never lands while they walk a cat to the tub.
-- Pure, so tests/specs/CalmRules.spec.luau covers it. StarterService, LikeAskService and AskController use it.
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))

local CalmRules = {}

CalmRules.FLAG = "calmStart"
CalmRules.CAP = 10 * 60 -- seconds of play after which a save with no cat washed counts as settled anyway
CalmRules.STILL = 0.05 -- a walk direction shorter than this is standing still (Humanoid.MoveDirection is 0 to 1 long)

-- Whether the first session has settled after `played` seconds of play: the tutorial's time is up
-- (SpaRules.TUTORIAL_ENDS_AT) and the first cat is washed (`firstWash`), or CAP of play has passed.
function CalmRules.settled(played: number, firstWash: boolean): boolean
	if played ~= played or played < SpaRules.TUTORIAL_ENDS_AT then
		return false
	end
	return firstWash or played >= CalmRules.CAP
end

-- Whether a character whose walk direction is `move` long is walking. Nil (no character yet) is standing still.
function CalmRules.walking(move: number?): boolean
	return move ~= nil and move == move and move > CalmRules.STILL
end

return table.freeze(CalmRules)
