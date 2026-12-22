--!strict
-- MudGoalRules: the goal "Wash 2 muddy cats" (switch mudSure, issue 4009; Derek 2026-12-22: "wash 2 muddy cats goal
-- doesn't work stuck on 1/2"). It counted only dirt levels 3 and 4, but a level 2 cat looks muddy too; a helper could
-- take the one cat dirtyGoal put in the line; and Go pointed at the first cat, muddy or not. With the switch on a
-- hand wash of any cat at dirt level FROM or more counts, helpers leave the muddiest waiting cat for the player while
-- the goal is current, and Go points at that cat. Pure, so tests/specs/MudGoalRules.spec.luau covers it.
local MudGoalRules = {}

MudGoalRules.FLAG = "mudSure"
MudGoalRules.FROM = 2 -- the lowest dirt level that counts as muddy

-- How many cats a hand wash of a cat at dirt level `dirt` (nil with dirtLevels off) adds to the goal. `usual` is the
-- count without the switch (dirt levels 3 and 4 only), which the quests and awards keep.
function MudGoalRules.counts(dirt: number?, usual: number, on: boolean): number
	if not on then
		return usual
	end
	return if dirt ~= nil and dirt >= MudGoalRules.FROM then 1 else 0
end

-- The place of the muddiest cat in a line of dirt levels, front first (a tie goes to the one nearer the front), or
-- nil when none is muddy enough to count.
function MudGoalRules.pick(dirts: { [number]: number }): number?
	local best: number? = nil
	local most = MudGoalRules.FROM - 1
	for place, dirt in dirts do
		if dirt > most then
			best, most = place, dirt
		end
	end
	return best
end

return table.freeze(MudGoalRules)
