--!strict
-- SaveStampRules: the times DataService stamps on a save it holds (issues 2951 and 2952). Pure, so the specs check it.
local SaveStampRules = {}

-- The createdAt a save should have at a load at `now`. A save made by ProfileStore from SaveSchema.template(0)
-- holds 0 (issue 2951); it takes ProfileStore's first session time (`first`, the profile meta data) when that is a
-- real time not in the future, else `now`. A save that already has a time keeps it.
function SaveStampRules.createdAt(createdAt: number, first: unknown, now: number): number
	if createdAt > 0 then
		return createdAt
	end
	if type(first) == "number" and first == first and first > 0 and first <= now then
		return first
	end
	return now
end

return SaveStampRules
