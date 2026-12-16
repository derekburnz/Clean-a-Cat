--!strict
-- ScrubSpotRules (switch scrubSpot, issue 3347; Derek 2026-12-16: "the dirt section should not just fully go down
-- whenever someone scrubs anywhere it should be they have to scrub the section"). A tub cat is about 1.8 studs wide
-- and 2.6 tall, and the sponge rubbed every mud patch within its whole reach of the touch (1.04 studs for the starter
-- sponge, 1.52 for the best): one spot rubbed took the mud down over half the cat, and the grime film faded over the
-- whole coat with it. With the switch on:
--   * a patch is rubbed only while the sponge is on it: the touch is on one of the patch's own parts, or within
--     MARGIN of the sponge's reach of one (a fingertip beside it still counts, and a better sponge is still wider).
--     scrubReach's low band stays: paw mud under the water is also rubbed from the leg just over it
--   * a patch takes NEED of the rubbing it took, never under ONE_SWIPE sweeps across it and its margin, because a
--     rub now counts for the one patch under it and not for every patch near it
--   * the grime film on a part of the coat fades with the mud near that part, not with the mud left on the whole cat
-- Pure, so tests/specs/ScrubSpotRules.spec.luau covers it, with the scrubFair replay on patches of real size.
--
--   ScrubSpotRules.margin(reach) -> number                       how far off a patch's own parts a touch still rubs it
--   ScrubSpotRules.gap(localPoint, size) -> number               studs from a point (in a part's own frame) to the part
--   ScrubSpotRules.onPatch(gaps, margin) -> boolean              whether a touch with these gaps to its parts rubs it
--   ScrubSpotRules.toClear(need, reach, widest, on) -> number    studs of rubbing a patch needs
--   ScrubSpotRules.near(distances, within) -> { number }         the patches (by index) near a part of the coat
--   ScrubSpotRules.filmShare(near, cleared, overall) -> number   the film left on that part
local ScrubSpotRules = {}

ScrubSpotRules.FLAG = "scrubSpot"
ScrubSpotRules.MARGIN = 0.35 -- of the sponge's reach: 0.36 studs for the starter sponge, 0.53 for the best
ScrubSpotRules.NEED = 0.6 -- of the rubbing a patch took: the starter's 2.6 studs becomes 1.56
ScrubSpotRules.ONE_SWIPE = 1.1 -- a patch needs at least this many sweeps across it and its margin
ScrubSpotRules.FILM_NEAR = 0.45 -- studs: mud this near a part of the coat is that part's mud

local function good(n: number): boolean
	return n == n and n > 0 and n < math.huge
end

function ScrubSpotRules.margin(reach: number): number
	return if good(reach) then reach * ScrubSpotRules.MARGIN else 0
end

-- Studs from `localPoint` (a point in a part's own frame, as CFrame:PointToObjectSpace gives it) to the part's box
-- of `size`: 0 on or inside it.
function ScrubSpotRules.gap(localPoint: Vector3, size: Vector3): number
	local x = math.max(math.abs(localPoint.X) - size.X / 2, 0)
	local y = math.max(math.abs(localPoint.Y) - size.Y / 2, 0)
	local z = math.max(math.abs(localPoint.Z) - size.Z / 2, 0)
	return math.sqrt(x * x + y * y + z * z)
end

-- Whether a touch rubs a patch: `gaps` are its distances to the patch's parts (ScrubSpotRules.gap). A bad number
-- never counts.
function ScrubSpotRules.onPatch(gaps: { number }, margin: number): boolean
	local most = if margin == margin and margin > 0 then margin else 0
	for _, d in gaps do
		if d == d and d >= 0 and d <= most then
			return true
		end
	end
	return false
end

-- `need` is the rubbing the patch took before the switch (ScrubFairRules.toClear), `reach` the sponge's reach and
-- `widest` the patch's widest side in studs. Never more than `need`.
function ScrubSpotRules.toClear(need: number, reach: number, widest: number, on: boolean): number
	if not on or not good(need) then
		return need
	end
	local across = (if good(widest) then widest else 0) + 2 * ScrubSpotRules.margin(reach)
	return math.min(need, math.max(need * ScrubSpotRules.NEED, ScrubSpotRules.ONE_SWIPE * across))
end

-- The patches near a part of the coat: `distances[i]` is the gap from patch i's middle to the part.
function ScrubSpotRules.near(distances: { number }, within: number?): { number }
	local out: { number } = {}
	local most = within or ScrubSpotRules.FILM_NEAR
	for index, d in distances do
		if d == d and d <= most then
			table.insert(out, index)
		end
	end
	return out
end

-- The share of its film a part of the coat keeps: the share of the mud near it (`near`, patch indexes) not yet in
-- `cleared`. A part with no mud near it follows `overall`, the share of mud left on the whole cat.
function ScrubSpotRules.filmShare(
	near: { number },
	cleared: { [number]: boolean },
	overall: number
): number
	if #near == 0 then
		return if overall == overall then math.clamp(overall, 0, 1) else 0
	end
	local left = 0
	for _, index in near do
		if cleared[index] ~= true then
			left += 1
		end
	end
	return left / #near
end

return table.freeze(ScrubSpotRules)
