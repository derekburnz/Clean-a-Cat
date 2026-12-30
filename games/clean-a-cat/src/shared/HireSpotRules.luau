--!strict
-- HireSpotRules (switch hireSpot, issues 4708 and 4709; Derek 2026-12-25: "slightly dim screen and point to helpers on
-- side more obviously for that step"): when the screen dims slightly round the HUD's Helpers button. Only the first
-- "Hire Jo" quest gets it, and only while all of these hold:
--   * the guide's yellow arrow is on that button (hireLead), so Jo can be paid for and hired now
--   * nothing else goes on: no wash (washing), no cat in the arms, no window, card or recap, no loading screen
--   * Hints are on (Settings)
--   * the player has not opened Helpers since this quest came up in this visit; a rejoin shows it again
-- and once they have held for SETTLE seconds. The first that fails takes it away at once.
-- (switch questLead, issue 5112) The Main Quests that lead by themselves (QuestLeadRules) light the HUD button their arrow
-- is on the same way; once its window was opened the dim stays away and only the gold ring comes back.
-- (switch hireAgain, issue 5187) Helpers opened and closed without a hire: one more wash and the light may come again.
-- (switch arrowRing, issue 5303) A menu button of the HUD with no free place beside it for the arrow gets the ring alone in
-- calm moments, whoever points at it and also with Hints off, where the arrow lay small on the button's own picture.
-- Pure, so tests/specs/HireSpotRules.spec.luau covers it; HireSpotController asks it and UI/HireSpot draws it.
local HireSpotRules = {}

HireSpotRules.FLAG = "hireSpot"
HireSpotRules.AGAIN_FLAG = "hireAgain" -- (issue 5187) the light comes back after one more wash; one arrow with a cat in the arms
HireSpotRules.RING_FLAG = "arrowRing" -- (issue 5303) the ring instead of an arrow that has no place
HireSpotRules.STEP = "hireJo" -- the GuideRules step it is for
HireSpotRules.WINDOW = "Helpers"
HireSpotRules.SETTLE = 0.6 -- seconds of calm before it shows

export type Facts = {
	on: boolean, -- the switch
	step: string?, -- the guide's step now; nil until the save loads
	leads: boolean?, -- (questLead) the step is one that leads by itself
	ready: boolean, -- the step waits for its pay
	opened: boolean, -- Helpers was opened since the step came up
	pointed: boolean, -- the guide's arrow is on the Helpers button
	hints: boolean, -- the player's Hints setting
	carrying: boolean, -- a cat is in the arms
	washing: boolean, -- a wash is under way
	busy: boolean, -- a window, a card, the recap or the loading screen is up
}

-- Whether a wash is under way, from ScrubController.stage() and .leaving(). The tub keeps the stage "done" after a wash
-- until the next cat sits down, so "done" is a wash only while that cat is still on its way out; "waiting" is an empty
-- tub.
function HireSpotRules.washing(stage: string?, leaving: boolean): boolean
	if stage == "done" then
		return leaving
	end
	return stage ~= nil and stage ~= "waiting"
end

-- (questLead) Whether the button a quest's arrow is on gets the light in calm moments, so the arrow need not lie on it.
function HireSpotRules.comes(on: boolean, leads: boolean, hints: boolean): boolean
	return on and leads and hints
end

-- (hireAgain) Whether "Helpers was opened" is forgotten now: a wash is under way and Jo is still not hired.
function HireSpotRules.forgets(
	step: string?,
	washing: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return washing and step == HireSpotRules.STEP and isOn(HireSpotRules.AGAIN_FLAG)
end

-- (arrowRing) Whether the arrow gives way to the ring on a button with no clear place beside it. `menu`: it is one of the
-- HUD's menu buttons.
function HireSpotRules.givesWay(menu: boolean, isOn: (flag: string) -> boolean): boolean
	return menu and isOn(HireSpotRules.RING_FLAG) and isOn(HireSpotRules.FLAG)
end

-- (arrowRing) Whether that ring shows now. `coming`: the button's full light is due and only waits its SETTLE seconds.
function HireSpotRules.rings(facts: Facts, coming: boolean): boolean
	return facts.on and not coming and not facts.carrying and not facts.washing and not facts.busy
end

function HireSpotRules.due(facts: Facts): boolean
	return facts.on
		and (facts.leads == true or (facts.step == HireSpotRules.STEP and not facts.opened))
		and not facts.ready
		and facts.pointed
		and facts.hints
		and not facts.carrying
		and not facts.washing
		and not facts.busy
end

-- (groupGiftClear, issue 4981) Whether this visit's light is still to come or shows now: from the quest coming up until
-- Helpers is opened or Jo is hired. A window, a wash or a cat in the arms takes the light away only for a while, so none
-- of them ends this. It reads fewer facts than due.
function HireSpotRules.ahead(
	on: boolean,
	step: string?,
	ready: boolean,
	opened: boolean,
	hints: boolean
): boolean
	return on and step == HireSpotRules.STEP and not ready and not opened and hints
end

-- Since when it is due (nil: it is not), from the last look's answer.
function HireSpotRules.track(since: number?, due: boolean, now: number): number?
	return if due then since or now else nil
end

function HireSpotRules.shows(since: number?, now: number): boolean
	return since ~= nil and now - since >= HireSpotRules.SETTLE
end

return table.freeze(HireSpotRules)
