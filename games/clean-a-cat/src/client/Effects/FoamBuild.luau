--!strict
-- FoamBuild: the pure rules for soap that builds up on the cat (switch foamBuild, issue 1726). Derek, 2026-12-04:
-- "make the foam being added a little better looking and less like it just foam bubbles appearing seperately apart
-- from the cat infront of it". FoamStick puts the blobs on the fur; with this switch on they behave as lather:
--
--   build    a scrub hit within MERGE studs of a blob already there makes that blob bigger (GROW a step, up to BIG)
--            instead of adding a new one, so a stroke over one spot thickens one clump and clumps that touch merge
--   stay     blobs stay on the cat until the shake or the photo clears them (no LIFE timer), so the coat fills up as
--            the player soaps; at MAX blobs a new spot grows the nearest clump instead of removing the oldest
--   sit in   each blob's middle sits just under the fur (SINK of its size), so only a low dome shows on the coat,
--            never a ball standing out in front of it
--
-- No Instances and no TweenInfo here, so the specs can require it.
--
--   FoamBuild.mergeIndex(points, point) -> number?   pure: the nearest of `points` within MERGE of `point`
--   FoamBuild.grown(size) -> number                  pure: a clump's size after one more hit
--   FoamBuild.offset(size) -> number                 pure: studs from the fur out to the blob's middle (negative: in)
local FoamBuild = {}

FoamBuild.FLAG = "foamBuild"
FoamBuild.MERGE = 0.32 -- studs: a hit this close to a clump feeds it
FoamBuild.GROW = 0.07 -- studs added to a clump per hit
FoamBuild.BIG = 0.85 -- studs: the largest a clump gets
FoamBuild.SINK = 0.18 -- share of a blob's size its middle sits under the fur
FoamBuild.MAX = 40 -- blobs on one cat at once (the phone budget; same as FoamStick.MAX)

function FoamBuild.mergeIndex(points: { Vector3 }, point: Vector3): number?
	local best: number? = nil
	local bestGap = FoamBuild.MERGE
	for i, at in points do
		local gap = (at - point).Magnitude
		if gap <= bestGap then
			best, bestGap = i, gap
		end
	end
	return best
end

-- The nearest of `points` to `point`, at any distance (the clump fed when the cat holds MAX blobs).
function FoamBuild.nearestIndex(points: { Vector3 }, point: Vector3): number?
	local best: number? = nil
	local bestGap = math.huge
	for i, at in points do
		local gap = (at - point).Magnitude
		if gap < bestGap then
			best, bestGap = i, gap
		end
	end
	return best
end

function FoamBuild.grown(size: number): number
	return math.min(size + FoamBuild.GROW, FoamBuild.BIG)
end

function FoamBuild.offset(size: number): number
	return -size * FoamBuild.SINK
end

-- (issue 1788 fix) Whether FoamStick's sweep removes a blob: no cat holds it, or what it is welded to has left the
-- Workspace (a cat taken out without being destroyed leaves its clumps to fall onto the tub rim).
function FoamBuild.stray(held: boolean, weldedIn: boolean): boolean
	return not held or not weldedIn
end

return FoamBuild
