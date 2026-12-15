--!strict
-- CalmCardRules: Suds's guide cards wait for a calm moment (switch calmCards, issue 3164). The wash loop timing run
-- (PR 3162): "A special visitor!", "You got a crate!" and "Build an upgrade" opened by themselves right after the
-- recap and Next cat, and held the next cat's fetch for about 6 s, against "no menu opens by itself". With the switch
-- on, every card but the opening's own (BubbleRules.OPENING, the first minute's steps):
--   - never shows as a recap card closes: the next cat comes at once (BubbleController.afterRecap);
--   - waits between washes until the player is free: no window or recap, the tub empty, nothing in their arms, no
--     Next cat fetch or customer just at the door, no wash calm, standing still, for STILL_SECONDS in a row;
--   - shows as a small card at the top right, under the coin pill (UI/SudsBubble), never in the middle;
--   - starts no floor trail by itself: the trail is on "Show me" only.
-- Pure, so tests/specs/CalmCardRules.spec.luau covers it.
local BubbleRules = require(script.Parent:WaitForChild("BubbleRules"))

local CalmCardRules = {}

CalmCardRules.FLAG = "calmCards"
CalmCardRules.STILL_SECONDS = 3 -- the player stays free this long before a card shows
CalmCardRules.WIDTH = 460 -- design px: the card's widest at the top right

-- What the player's device sees now. Any true keeps a card waiting.
export type Look = {
	busy: boolean, -- a window, the recap card or the dim step is up, or a wash is on screen or just ended
	tub: boolean, -- a cat is in the tub, or a washed one still sits there
	arms: boolean, -- a cat in the player's arms
	fetch: boolean, -- a Next cat fetch is under way, or a customer just reached the door
	walking: boolean,
}

local function on(isOn: ((flag: string) -> boolean)?): boolean
	return isOn ~= nil and isOn(CalmCardRules.FLAG)
end

-- Whether the card `id` waits for calm (and shows at the top right): the switch on and not one of the opening's.
function CalmCardRules.holds(id: string?, isOn: ((flag: string) -> boolean)?): boolean
	return on(isOn) and id ~= nil and not BubbleRules.OPENING[id]
end

-- Whether the player is free now.
function CalmCardRules.free(look: Look): boolean
	return not (look.busy or look.tub or look.arms or look.fetch or look.walking)
end

-- When the calm began, after a look at `now`: `since` kept while free (or `now` if the calm starts), nil when busy.
function CalmCardRules.track(since: number?, look: Look, now: number): number?
	if not CalmCardRules.free(look) then
		return nil
	end
	return since or now
end

-- Whether a calm that began at `since` has lasted STILL_SECONDS by `now`.
function CalmCardRules.ready(since: number?, now: number): boolean
	return since ~= nil and now - since >= CalmCardRules.STILL_SECONDS
end

return table.freeze(CalmCardRules)
