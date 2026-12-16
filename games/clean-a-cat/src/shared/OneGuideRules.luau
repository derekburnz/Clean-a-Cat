--!strict
-- OneGuideRules (switch oneGuide, issue 3228; the final wash check, docs/playtests/2026-12-16-wash-loop-final.md).
-- Two pop-ups still came at the wrong moment. With the switch on:
--   1. The opening shows one guide at a time. On a new save the "Take the cat" finger (firstPointer, UI/HUD/ShowHow)
--      came at 1.75 s after "Open the spa!", and the "Bring the cat to the tub" card landed on top of it at 4.33 s
--      and closed itself 2.9 s later, unread. recapPickWide did show the card with the tap, but the wash screen was
--      still up and the calm after a wash (popupHold) kept it out of sight until 4.3 s, and its stay (6 s from the
--      cat at the door) had nearly run out by then. The finger already guides the take, and "Put the cat in the tub"
--      follows it with the cat in the arms, so where the finger guides, the card does not show at all: no card by
--      itself, none closing unread. Where the finger is off the card shows as before.
--   2. A reward popup that waits for the player to stand free (popsWait) also waits while a window is open. The Shop
--      opened during a Next cat walk counted as "free", so "You got a crate!" popped over it 2.6 s later and took
--      the tap meant for the Shop's X. A popup that comes while a window is open (something just bought or claimed
--      there) still shows at once: only one already waiting stays back.
-- Pure, so tests/specs/OneGuideRules.spec.luau covers it. BubbleController and UI/init read it. Nothing here decides
-- anything the server decides.
local ShowHowRules = require(script.Parent:WaitForChild("ShowHowRules"))

local OneGuideRules = {}

OneGuideRules.FLAG = "oneGuide"
OneGuideRules.TUB_GUIDE = "firstCustomer" -- BubbleRules: "Bring the cat to the tub" (contextAsks' words)

-- Whether the first-time finger guides the take and the tub: its two switches on.
function OneGuideRules.fingerGuides(isOn: ((flag: string) -> boolean)?): boolean
	return isOn ~= nil and isOn(ShowHowRules.FLAG) and isOn(ShowHowRules.FIRST_FLAG)
end

-- Whether the opening's tub guide card is left out: the switch on and the finger guiding in its place.
function OneGuideRules.cutsTubCard(isOn: ((flag: string) -> boolean)?): boolean
	return isOn ~= nil and isOn(OneGuideRules.FLAG) and OneGuideRules.fingerGuides(isOn)
end

-- Whether the card `id` is left out.
function OneGuideRules.cuts(id: string?, isOn: ((flag: string) -> boolean)?): boolean
	return id == OneGuideRules.TUB_GUIDE and OneGuideRules.cutsTubCard(isOn)
end

-- Whether a reward popup already waiting stays back: `held` as popsWait says, or a window open with the switch on.
function OneGuideRules.popWaits(held: boolean, window: boolean, on: boolean): boolean
	return held or (on and window)
end

return table.freeze(OneGuideRules)
