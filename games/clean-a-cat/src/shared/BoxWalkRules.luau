--!strict
-- BoxWalkRules: the opening's closed box opens as the player walks up to it (switch boxWalkOpen, issue 4724; Derek
-- 2026-12-27: "box opened (maybe make it auto open when they walk up and they just have to click take)"). A tap on
-- the box or its arrow still opens it from anywhere. A player who stands still opens nothing: the start spot is about
-- 6 studs off along the floor, past REACH, so it takes a step toward the box. Then Suds gets the same big arrow with
-- "Take" on it (Effects/BoxPointer), and the tips say what is next.
-- Pure, so tests/specs/BoxWalkRules.spec.luau covers it; Controllers/OpeningController asks.
local BoxWalkRules = {}

BoxWalkRules.FLAG = "boxWalkOpen"
BoxWalkRules.REACH = 5 -- studs along the floor to the box's middle
BoxWalkRules.EVERY = 0.15 -- seconds between two looks while the box waits
BoxWalkRules.TAKE = "Take" -- on Suds's prompt and over his arrow

-- Whether the box opens now. `box`: where it waits closed with the camera the player's again, else nil; `feet`: where
-- the player stands; `busy`: a window is open.
function BoxWalkRules.opens(on: boolean, box: Vector3?, feet: Vector3?, busy: boolean): boolean
	if not on or busy or box == nil or feet == nil then
		return false
	end
	local gap = feet - box
	return Vector2.new(gap.X, gap.Z).Magnitude <= BoxWalkRules.REACH
end

return table.freeze(BoxWalkRules)
