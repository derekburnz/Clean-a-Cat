--!strict
-- AdventRules: what is left of the advent calendar (issue 2178), which ended on 2026-12-24 and was taken out of the
-- game with its board, card and doors (issue 4713): who owns the big star door 24 gave. The save field adventOpened
-- (the doors a player opened, 1 to 24) is only read here and never written; the star itself is a kept spa look
-- (switch adventStar, issue 2225; PassWearRules.KEPT). Pure, so tests/specs/AdventRules.spec.luau covers it.
local AdventRules = {}

AdventRules.DOORS = 24
AdventRules.STAR_DOOR = 24
AdventRules.STAR = "AdventStar" -- the star door 24 gave, kept for good

-- A clean opened list: whole door numbers 1 to DOORS, once each, smallest first.
function AdventRules.clean(raw: unknown): { number }
	local out: { number } = {}
	if type(raw) == "table" then
		for _, value in raw :: { unknown } do
			if
				type(value) == "number"
				and value == math.floor(value)
				and value >= 1
				and value <= AdventRules.DOORS
				and not table.find(out, value)
			then
				table.insert(out, value)
			end
		end
	end
	table.sort(out)
	return out
end

-- Whether the save owns the big star: door 24 opened.
function AdventRules.ownsStar(opened: { number }): boolean
	return table.find(opened, AdventRules.STAR_DOOR) ~= nil
end

return table.freeze(AdventRules)
