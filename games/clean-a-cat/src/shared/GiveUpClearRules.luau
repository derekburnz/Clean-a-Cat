--!strict
-- GiveUpClearRules: a Give up never leaves a stuck customer (switch giveUpClear, issue 4170). Derek, 2026-12-23: "if
-- someone gives up the waiting customer stays which fills up all waiting spots causing issues". Two things stayed
-- behind after a Give up (GiveUpRules, issue 3363):
--   the copy of the owner who had sat down in the waiting area (Spa/OwnerPickup) waited on for WAIT_SECONDS though
--   their cat was back at the counter, so a few Give ups filled every seat with owners waiting for nothing;
--   and while a cat is in the tub its counter place goes to a newcomer, so a cat sent back stood in front of a line
--   that was already full: one customer more than the counter has places.
-- Now the owner leaves the waiting area the moment the cat is given up. The cat goes back to them at the counter when a
-- place is free there (it can be taken again, as before); when the counter is full they go home with their cat, and
-- the next cat is handed out as after a wash. A special visitor always goes back to the counter: only the player can
-- wash that cat, so it is never sent home by a Give up.
-- Pure, so tests/specs/GiveUpClearRules.spec.luau covers it; SpaService decides and OwnerPickup moves the owner.
local GiveUpClearRules = {}

GiveUpClearRules.FLAG = "giveUpClear"

-- Whether the counter has a place for a customer who comes back: `waiting` customers stand in the line (the cat in
-- the tub is not one of them) at a counter of `places`.
function GiveUpClearRules.room(waiting: number, places: number): boolean
	return waiting < places
end

-- Whether the owner of a cat given up goes home with it, instead of back to the counter.
function GiveUpClearRules.goesHome(waiting: number, places: number, special: boolean?): boolean
	return special ~= true and not GiveUpClearRules.room(waiting, places)
end

-- Which waiting owner a Give up of a cat of `kind` is about: the newest of the player's own (never a helper's
-- customer, `helper` set) whose cat is that kind. `owners` is oldest first; returns its index, or nil.
function GiveUpClearRules.ownerOf(
	owners: { { kind: string?, helper: string? } },
	kind: string?
): number?
	for index = #owners, 1, -1 do
		local owner = owners[index]
		if owner.helper == nil and (kind == nil or owner.kind == nil or owner.kind == kind) then
			return index
		end
	end
	return nil
end

return GiveUpClearRules
