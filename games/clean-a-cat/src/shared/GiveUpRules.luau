--!strict
-- GiveUpRules: the Give up button of a wash (switch giveUp, issue 3363). Derek, 2026-12-16: "should have a small give up
-- button in bottom left corner of the screen when washing incase a player wants to stop their cat wash or is stuck and
-- it will just make the cat go back to owner in waiting area". While a customer's cat is washed, a small button sits
-- in the bottom left; a first tap asks "Sure?" and a second tap, within CONFIRM_SECONDS, sends the cat back to its
-- owner at the counter (the state of a cat the player has not taken yet, so it can be taken again). Nothing is paid
-- and the wash starts over; the owner's heart bar and the wash grade's clock are not reset, so giving up is never a
-- way to a better grade or a better cat. The kitten of the opening, a stray and a tutorial customer's cat cannot be
-- given up: the first minutes keep their path.
-- Pure, so tests/specs/GiveUpRules.spec.luau covers it; UI/HUD/GiveUpButton draws it and SpaService decides.
local GiveUpRules = {}

GiveUpRules.FLAG = "giveUp"
GiveUpRules.CONFIRM_SECONDS = 4 -- the "Sure?" asks for a second tap this long, then the button goes back to "Give up"
GiveUpRules.HEIGHT = 44 -- design px; never under MIN_HEIGHT real px, a thumb's tap
GiveUpRules.MIN_HEIGHT = 44
GiveUpRules.EDGE = 14 -- design px from the screen's left edge and from the bottom of the safe area
GiveUpRules.ZONE_WIDE = 200 -- a phone's thumbstick: bottom left, 200 px wide (QuickFitViewRules.ZONE_WIDE)
GiveUpRules.CLEAR = 8 -- real px kept right of that zone on a touch screen
GiveUpRules.ASK = "Give up"
GiveUpRules.SURE = "Sure?"
-- (switch giveUpSure, issue 4169) A button that shows always works. The ask was sent once, and a lost, rate limited or
-- refused one got no reply, so the cat stayed in the tub with nothing said. Now the device names its cat and asks again
-- until the cat is gone (RESEND_TRIES more times, RESEND_SECONDS apart: just past the remote's 1 each 2 seconds), and
-- the server answers an ask for a cat it does not have in the tub by clearing that cat from the device (`answer`).
GiveUpRules.SURE_FLAG = "giveUpSure"
GiveUpRules.RESEND_SECONDS = 2.2
GiveUpRules.RESEND_TRIES = 2
-- (switch giveUpPhoto, issue 5400) On a phone the button covered a leg of the photo camera, so a tap there asked "Sure?"
-- and took no photo. One tap ends the wash then: the button stays away for the first PHOTO_SECONDS the camera waits,
-- and comes back for a player who is stuck.
GiveUpRules.PHOTO_FLAG = "giveUpPhoto"
GiveUpRules.PHOTO_SECONDS = 10

export type CatFacts = {
	kind: string?,
	stage: string,
	photoTaken: boolean?,
	mascot: boolean?,
	stray: boolean?,
	tutorial: boolean?,
}

-- Whether the server may send this cat back: a customer's cat in the middle of its wash.
-- `tutorialDone` (giveUpSure): the player's first minutes are over (the Player attribute TutorialDone, which is also
-- what shows the button). One of a new spa's first customers still waiting then may be given up like any other; before,
-- the button showed for it and the server said no for good.
function GiveUpRules.allowed(cat: CatFacts, tutorialDone: boolean?): boolean
	return cat.kind ~= nil
		and cat.stage ~= "done"
		and cat.photoTaken ~= true
		and cat.mascot ~= true
		and cat.stray ~= true
		and (cat.tutorial ~= true or tutorialDone == true)
end

export type Answer = "wash" | "clear" | "none"

-- (giveUpSure) What the server does with an ask that names the device's cat `askedId` (nil from a device that names
-- none: as before the switch), when its own cat is `serverId` (nil: none), stands `where` ("door", "arms" or nil for
-- the tub) and `washable` says that cat may be given up (`allowed`):
--   "wash"   the cat named is in the tub and may go: it is sent back
--   "clear"  the server has no such cat in its tub (another cat, none, or it is at the door or in the arms): the device
--            shows a cat that is not there, so it is told to take it away and where the real one is
--   "none"   nothing: the cat is there but cannot be given up (its photo is taken, a stray, the kitten)
function GiveUpRules.answer(
	askedId: number?,
	serverId: number?,
	where: string?,
	washable: boolean
): Answer
	if askedId ~= nil and (serverId ~= askedId or where ~= nil) then
		return "clear"
	end
	return if serverId ~= nil and where == nil and washable then "wash" else "none"
end

-- (giveUpSure) Whether the device asks once more: the same cat still sits in the tub with the button shown.
function GiveUpRules.asksAgain(sameCat: boolean, shown: boolean, triesLeft: number): boolean
	return sameCat and shown and triesLeft > 0
end

-- Whether the button shows: the switch is on, the first minutes are over and a customer's cat is mid wash.
function GiveUpRules.shows(
	on: boolean,
	tutorialDone: boolean,
	washing: boolean,
	mascot: boolean,
	stray: boolean
): boolean
	return on and tutorialDone and washing and not mascot and not stray
end

-- The word on the button: the question after the first tap.
function GiveUpRules.word(sure: boolean): string
	return if sure then GiveUpRules.SURE else GiveUpRules.ASK
end

-- Px from the screen's left edge to the button: the corner, or on a touch screen just right of the thumbstick's zone
-- so a thumb on the stick never presses it. `still` (switch washTidy, issue 3893): walking is paused in the wash's
-- close-up view, so there is no stick to keep clear of and the corner itself is free; beside the zone the button stood
-- over the tub on a small phone.
function GiveUpRules.left(touch: boolean, scale: number, still: boolean?): number
	local edge = math.floor(GiveUpRules.EDGE * scale + 0.5)
	if touch and not still then
		return math.max(edge, GiveUpRules.ZONE_WIDE + GiveUpRules.CLEAR)
	end
	return edge
end

function GiveUpRules.height(scale: number): number
	return math.max(GiveUpRules.MIN_HEIGHT, math.floor(GiveUpRules.HEIGHT * scale + 0.5))
end

-- A tap at `now`: the first asks (sure at `now`), a second inside CONFIRM_SECONDS confirms. Returns (confirmed,
-- surePressedAt).
function GiveUpRules.tap(surePressedAt: number?, now: number): (boolean, number?)
	if surePressedAt ~= nil and now - surePressedAt <= GiveUpRules.CONFIRM_SECONDS then
		return true, nil
	end
	return false, now
end

return GiveUpRules
