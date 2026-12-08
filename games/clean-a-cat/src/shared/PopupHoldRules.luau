--!strict
-- PopupHoldRules: one hold for every pop-up over play (switch popupHold, issue 2064). Sync-Agent on dev, 2026-12-08:
-- the reminder, the gift, the Bubble Soap offer and the special visitor kept covering washes in a 10 minute session.
-- With the switch on:
--   - nothing pops while a wash is on screen, nor for AFTER_WASH seconds after it ends: an ask waits in the ask line
--     (AskRules), a notice waits in the toast line, a special visitor's arrival waits, a helper's coin pop is skipped;
--   - an ask's bubble that is up when a wash starts stays hidden through the calm after it too (UI.setWashFocus);
--   - one pop-up at a time: no ask starts while the big reward popup is up, nor for POP_GAP seconds after it, and the
--     reward popup waits while an ask's bubble is up (at most POP_WAIT_MAX seconds);
--   - in the first session (Visits 1 or unknown) no ask that would open a menu by itself (SELF_OPENING) is wanted.
-- Pure, so tests/specs/PopupHoldRules.spec.luau covers it; AskController holds one State for the session.
local PopupHoldRules = {}

PopupHoldRules.FLAG = "popupHold"
PopupHoldRules.AFTER_WASH = 4 -- seconds of calm after a wash screen closes before anything pops
PopupHoldRules.POP_GAP = 3 -- seconds between the reward popup closing and an ask showing
PopupHoldRules.POP_WAIT_MAX = 30 -- seconds the reward popup waits for an ask's bubble to go

-- Asks whose turn opens a menu (a window) by itself: never in the first session.
PopupHoldRules.SELF_OPENING = table.freeze({ checkin = true }) :: { [string]: boolean }

export type State = {
	washing: boolean,
	washEnd: number, -- when the last wash screen closed
	popUp: boolean,
	popEnd: number, -- when the last reward popup closed
}

function PopupHoldRules.new(): State
	return { washing = false, washEnd = -math.huge, popUp = false, popEnd = -math.huge }
end

-- Records what is on screen at `now`.
function PopupHoldRules.see(state: State, now: number, washing: boolean, popUp: boolean)
	if state.washing and not washing then
		state.washEnd = now
	end
	if state.popUp and not popUp then
		state.popEnd = now
	end
	state.washing = washing
	state.popUp = popUp
end

-- True while a wash is on screen or just ended: nothing may pop.
function PopupHoldRules.washHeld(state: State, now: number): boolean
	return state.washing or now - state.washEnd < PopupHoldRules.AFTER_WASH
end

-- True while nothing new may pop: a wash, its calm after, the reward popup or the gap after it.
function PopupHoldRules.held(state: State, now: number): boolean
	return PopupHoldRules.washHeld(state, now)
		or state.popUp
		or now - state.popEnd < PopupHoldRules.POP_GAP
end

-- The first session: Visits (StarterRules.VISITS_ATTRIBUTE, the first join included) is 1, or not known yet.
function PopupHoldRules.firstSession(visits: unknown): boolean
	return type(visits) ~= "number" or visits <= 1
end

-- May ask `id` be wanted? False for one that opens a menu by itself, in the first session.
function PopupHoldRules.mayAsk(id: string, visits: unknown): boolean
	return not (PopupHoldRules.SELF_OPENING[id] and PopupHoldRules.firstSession(visits))
end

return table.freeze(PopupHoldRules)
