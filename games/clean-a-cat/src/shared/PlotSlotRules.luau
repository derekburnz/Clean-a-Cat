--!strict
-- PlotSlotRules (issue 2300): which spa plot a joining player gets. Pure, so a spec can prove that two players never
-- share a plot. PlotService keeps the owners table (slot -> player) and calls claim on join and release on leave.
-- Neither yields, so a claim and a release can never interleave between the check and the write.
-- The server size is set to SpaLayout.PLOT_COUNT (6) on dev and live, so a full street should never happen; if it
-- does, PlotService waits a moment for a leaver's plot and then sends the player off with FULL_TEXT rather than
-- give them a plot that is already taken.

local PlotSlotRules = {}

PlotSlotRules.FULL_WAIT_SECONDS = 5 -- how long a joiner on a full street waits for a leaver's plot
PlotSlotRules.FULL_TEXT = "This town is full. Please join again to get your own spa."

export type Owners<P> = { [number]: P? }

-- The slot the player already owns, or nil.
function PlotSlotRules.slotOf<P>(owners: Owners<P>, player: P, count: number): number?
	for slot = 1, count do
		if owners[slot] == player then
			return slot
		end
	end
	return nil
end

-- The lowest slot with no owner, or whose owner is gone (isHere false: left without a release). Nil when full.
function PlotSlotRules.freeSlot<P>(owners: Owners<P>, count: number, isHere: (P) -> boolean): number?
	for slot = 1, count do
		local owner = owners[slot]
		if owner == nil or not isHere(owner) then
			return slot
		end
	end
	return nil
end

-- Gives the player a slot and writes it to owners: the one they already own, else the lowest free one. Nil when
-- every slot is taken by a player who is here; owners is then unchanged.
function PlotSlotRules.claim<P>(
	owners: Owners<P>,
	player: P,
	count: number,
	isHere: (P) -> boolean
): number?
	local mine = PlotSlotRules.slotOf(owners, player, count)
	if mine ~= nil then
		return mine
	end
	local slot = PlotSlotRules.freeSlot(owners, count, isHere)
	if slot ~= nil then
		owners[slot] = player
	end
	return slot
end

-- Frees every slot the player holds.
function PlotSlotRules.release<P>(owners: Owners<P>, player: P)
	for slot, owner in owners do
		if owner == player then
			owners[slot] = nil
		end
	end
end

return PlotSlotRules
