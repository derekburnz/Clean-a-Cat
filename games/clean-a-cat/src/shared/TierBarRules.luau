--!strict
-- TierBarRules (switch tierBar, issue 2601; Derek 2026-12-09: "make the spa tier a sticky bar at the top of upgrades
-- menu showing how close to being done with a progress bar instead of making it look like a normal
-- building/upgrade"). Pure rules for the Build window's tier bar: which row is the next spa tier up, how far along
-- it is, and the list without it. UI/BuildWindow draws the bar; nothing here fires a remote or decides an outcome.
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))

local TierBarRules = {}

TierBarRules.FLAG = "tierBar"

-- The next spa tier up's row in `rows` (a build row that gives a tier and is not built yet), or nil.
function TierBarRules.pick(rows: { BuildViewRules.Row }): BuildViewRules.Row?
	for _, row in rows do
		if row.kind == "build" and row.tier ~= nil and row.state ~= "done" then
			return row
		end
	end
	return nil
end

-- How many of the tier up's pieces are built, of how many. Ready, building or waiting for its tap: all of them.
-- Waiting with no piece list (buildPieces off): what it still needs counts as not done, of that many plus none done.
-- `whole` (switch levelEvery, issue 3706): once its pieces stand the row has no piece list, so "all of them" is the
-- tier up's own needs (SpaTierRules), "3/3", not "1/1".
function TierBarRules.progress(row: BuildViewRules.Row, whole: boolean?): (number, number)
	local pieces: { BuildViewRules.Piece } = row.pieces or {}
	if row.state ~= "locked" then
		local total = math.max(#pieces, 1)
		local up = if whole and #pieces == 0 then SpaTierRules.up(row.id) else nil
		if up then
			total = math.max(#(row.needs or up.needs), 1)
		end
		return total, total
	end
	if #pieces > 0 then
		local done = 0
		for _, piece in pieces do
			if piece.done then
				done += 1
			end
		end
		return done, #pieces
	end
	local needs: { string } = row.lockIcons or {}
	return 0, math.max(#needs, 1)
end

-- `rows` without `picked` (a new list; the rows themselves unchanged).
function TierBarRules.without(
	rows: { BuildViewRules.Row },
	picked: BuildViewRules.Row?
): { BuildViewRules.Row }
	if picked == nil then
		return rows
	end
	local out: { BuildViewRules.Row } = {}
	for _, row in rows do
		if row ~= picked then
			table.insert(out, row)
		end
	end
	return out
end

return TierBarRules
