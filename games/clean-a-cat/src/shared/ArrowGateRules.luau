--!strict
-- ArrowGateRules (switch arrowGate, issue 4607; Derek 2026-12-25: "floating arrows staying after the task is done, or
-- arrows showing when it's something they can't currently do", "set something in place so it stops happening"). Each
-- guide decided for itself when its arrow showed and went, and every new one could forget a case. Now whoever shows an
-- arrow hands over two answers with it, a Why, and the drawer (UI/GuideArrow, Spa/FloorTrail, Effects/PickupPointer,
-- Spa/TapArrow, UI/StuckPointer) asks both as it shows and about ten times a second after:
--   can()   the player can do the thing the arrow points at now
--   done()  it is done, or no longer asked for
-- The arrow goes the moment can() is false or done() is true. It does not come back by itself: the guide that wants it
-- shows it again. An arrow handed over with no Why never shows. The Why is a required argument, so the type check
-- fails a call without it, and tools/vault-checks.sh (`arrow`) fails a new arrow drawn round these drawers.
-- Pure, so tests/specs/ArrowGateRules.spec.luau covers it.
local ArrowGateRules = {}

ArrowGateRules.FLAG = "arrowGate"
ArrowGateRules.EVERY = 0.1 -- seconds between two looks at a shown arrow's Why

export type Why = { can: () -> boolean, done: () -> boolean }
type IsOn = (flag: string) -> boolean

-- For a task that is there to do for exactly as long as `todo()` is true (a cat in the arms, a box not opened).
function ArrowGateRules.during(todo: () -> boolean): Why
	return {
		can = todo,
		done = function(): boolean
			return not todo()
		end,
	}
end

-- Whether an arrow with this Why may show now. With the switch off always, and nothing is asked.
function ArrowGateRules.may(why: Why?, isOn: IsOn): boolean
	if not isOn(ArrowGateRules.FLAG) then
		return true
	end
	if why == nil then
		return false
	end
	return not why.done() and why.can()
end

-- One shown arrow's watch: called every frame with the clock, it asks the Why every EVERY seconds and answers whether
-- the arrow may stay.
function ArrowGateRules.watch(why: Why?, isOn: IsOn): (now: number) -> boolean
	local nextAt = -math.huge
	local stays = true
	return function(now: number): boolean
		if now >= nextAt then
			nextAt = now + ArrowGateRules.EVERY
			stays = ArrowGateRules.may(why, isOn)
		end
		return stays
	end
end

return table.freeze(ArrowGateRules)
