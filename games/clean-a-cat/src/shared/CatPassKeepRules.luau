--!strict
-- CatPassKeepRules (switch passKeep, issue 3601; Derek 2026-12-19: "battlepass is a little laggy and loads in slowly
-- when opened", the third time after passOpenFast and passOpenSmooth): the CatPass window keeps the reward columns it
-- built and builds again only what changed. These are the keys it compares: a column's key holds everything its tiles
-- show, so two equal keys draw the same column. Pure, so the unit tests can run it.
--   CatPassKeepRules.columnKey(column, wear, picture)  one column's key; `picture` gives the picture a tile draws
--   CatPassKeepRules.changed(old, new)                 the columns whose keys differ, or nil when the count differs
--                                                      (the track is built again whole)
local CatPassViewRules = require(script.Parent:WaitForChild("CatPassViewRules"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))

local CatPassKeepRules = {}

CatPassKeepRules.FLAG = "passKeep"
-- (passSteady, issue 3762) one draw per open, pieces built again only when they change, every picture warmed
CatPassKeepRules.STEADY_FLAG = "passSteady"

local function cellKey(
	cell: CatPassViewRules.Cell,
	wear: PassWearRules.State?,
	picture: (CatPassViewRules.Cell) -> string
): string
	return table.concat({
		cell.state,
		cell.icon,
		picture(cell),
		cell.words,
		cell.says,
		cell.crate or "",
		cell.wearKind or "",
		cell.wearItem or "",
		cell.pet or "",
		CatPassViewRules.wearOf(cell, wear) or "",
	}, "\31")
end

function CatPassKeepRules.columnKey(
	column: CatPassViewRules.Column,
	wear: PassWearRules.State?,
	picture: (CatPassViewRules.Cell) -> string
): string
	return table.concat({
		tostring(column.level),
		if column.reached then "1" else "0",
		cellKey(column.free, wear, picture),
		cellKey(column.paid, wear, picture),
	}, "\30")
end

function CatPassKeepRules.changed(old: { string }, new: { string }): { number }?
	if #old ~= #new or #new == 0 then
		return nil
	end
	local out: { number } = {}
	for index, key in new do
		if old[index] ~= key then
			table.insert(out, index)
		end
	end
	return out
end

return CatPassKeepRules
