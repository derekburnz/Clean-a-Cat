--!strict
-- ShadowRules: which parts stop casting a shadow with the switch shadowTrim on (issue 1432, option 3). The street
-- count of 2026-12-01 found 5,603 shadow casters on a full street of 13,718 parts, far past the speed budget
-- (docs/playtests/speed-budget.md), and every caster is drawn a second time for the shadow pass. Two kinds give
-- nothing back for that cost on a phone:
--   a dirt piece    a mud, tangle or fluff piece of a dirty cat: it lies on the fur, so its shadow falls on the cat
--   a small part    longest side under SMALL studs: its shadow is under a stud long
-- A part that is fully see-through casts none anyway and is left alone. Nothing else about a part changes, and the
-- part count stays the same: this trims the shadow pass only. Pure, so tests/specs/ShadowRules.spec.luau covers it.
--
-- ShadowTrimService applies it to the model templates and to what stands in the Workspace, and marks every part it
-- changed with TAG, so the switch off puts exactly those shadows back.

local ShadowRules = {}

ShadowRules.FLAG = "shadowTrim" -- shared/LiveFlags, off by default
ShadowRules.TAG = "CleanACat_ShadowTrimmed" -- CollectionService tag on a part whose shadow this took away
ShadowRules.SMALL = 1 -- studs: a part whose longest side is under this casts no shadow

-- The dirt layers of a dirty cat model, as dirt.py names their pieces: CleanACat_Cat_<Kind>_Dirty_Mud07, and
-- CleanACat_Cat_<Kind>_Dirty_Sit_Mud07 on a pose model.
local DIRT = table.freeze({ "Mud", "Tangle", "Fluff" })

-- Is `name` a dirt piece of a dirty cat: a `_Dirty` model's name ending in a layer and its number?
function ShadowRules.isDirt(name: string): boolean
	if string.find(name, "_Dirty_", 1, true) == nil then
		return false
	end
	for _, layer in DIRT do
		if string.find(name, `_{layer}%d+$`) ~= nil then
			return true
		end
	end
	return false
end

-- Should a part named `name`, `x` by `y` by `z` studs, that casts a shadow now, stop casting it?
function ShadowRules.trims(name: string, x: number, y: number, z: number): boolean
	if ShadowRules.isDirt(name) then
		return true
	end
	local longest = math.max(x, y, z)
	-- NaN compares false, so a broken size keeps its shadow
	return longest < ShadowRules.SMALL
end

return table.freeze(ShadowRules)
