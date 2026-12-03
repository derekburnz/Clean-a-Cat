--!strict
-- IdleRules: which cats are idle, for Motion-FX's idle poses (sit, loaf, sleep, stretch, wash a paw; issue 1139).
-- Behind the switch catIdles, off by default. The server marks each waiting cat model with the attribute ATTRIBUTE,
-- set to where it waits (one of PLACES), and clears it when the cat is picked up, washed, leaves or is gone. Only the
-- client poses the cat, from the mark: a busy cat (no mark) keeps the pose its model was built in.
--   carrier: in a waiting customer's carrier (only loaf or sleep there)
--   table:   on the counter, waiting to be taken
--   stand:   clean on a helper's wash stand, waiting to be fetched
--   room:    in the cat hotel (a room or the desk)
-- A cat drawn before the switch went on has no mark until it is drawn again.

local IdleRules = {}

IdleRules.FLAG = "catIdles"
IdleRules.ATTRIBUTE = "Idle"

IdleRules.PLACES = table.freeze({
	carrier = true,
	table = true,
	stand = true,
	room = true,
}) :: { [string]: boolean }

-- Whether `place` is one of PLACES.
function IdleRules.valid(place: unknown): boolean
	return type(place) == "string" and IdleRules.PLACES[place] == true
end

-- The value the mark of a cat waiting at `place` takes: `place` while the switch is on and the place is known,
-- else nil (no mark).
function IdleRules.markFor(place: string, on: boolean): string?
	return if on and IdleRules.valid(place) then place else nil
end

-- Marks `model` as idle at `place` (switch on), or clears its mark with `place` nil.
function IdleRules.mark(model: Instance, place: string?, on: boolean)
	local value = if place then IdleRules.markFor(place, on) else nil
	if model:GetAttribute(IdleRules.ATTRIBUTE) ~= value then
		model:SetAttribute(IdleRules.ATTRIBUTE, value)
	end
end

-- Clears the mark on `root` and every model inside it (a leaving customer's carrier cat).
function IdleRules.clearIn(root: Instance)
	if root:GetAttribute(IdleRules.ATTRIBUTE) ~= nil then
		root:SetAttribute(IdleRules.ATTRIBUTE, nil)
	end
	for _, item in root:GetDescendants() do
		if item:IsA("Model") and item:GetAttribute(IdleRules.ATTRIBUTE) ~= nil then
			item:SetAttribute(IdleRules.ATTRIBUTE, nil)
		end
	end
end

return table.freeze(IdleRules)
