--!strict
-- BoardFadeRules: when a board stands between the camera and the player (switch boardFade, issue 1687). Sync-Agent's
-- new-save run: at the spa door the follow camera sat behind the Tools board, which hid the door cat and the counter
-- for as long as the player stood there. The boards do not collide, so Roblox's camera never moves in front of them
-- the way it does for a wall. Pure, so tests/specs/BoardFadeRules.spec.luau covers it; BoardFadeController reads the
-- world and fades the parts.
local BoardFadeRules = {}

BoardFadeRules.FLAG = "boardFade"
BoardFadeRules.SEE_THROUGH = 0.75 -- LocalTransparencyModifier on a board in the way
BoardFadeRules.STEP = 0.25 -- a look's change in see-through: three looks from solid to SEE_THROUGH
BoardFadeRules.LOOK_SECONDS = 0.1 -- between looks
BoardFadeRules.PAD = 1 -- studs added round a board's box, so a board over half the view counts too
-- true on a board's root while it is see-through, so a controller that owns something drawn over the board (the
-- Builder board's "come back" line, a BillboardGui that cannot fade) can take it off for that long
BoardFadeRules.FADED_ATTRIBUTE = "BoardFaded"

-- Whether the straight line between two points crosses a box. The points are in the box's own space (its middle at
-- 0, 0, 0) and `half` is half its size on each axis. A point inside the box counts.
function BoardFadeRules.crosses(from: Vector3, to: Vector3, half: Vector3): boolean
	local enter, leave = 0, 1
	local starts = { from.X, from.Y, from.Z }
	local ends = { to.X, to.Y, to.Z }
	local halves = { half.X, half.Y, half.Z }
	for axis = 1, 3 do
		local a, b, h = starts[axis], ends[axis], halves[axis]
		if a ~= a or b ~= b or h ~= h or h < 0 then
			return false
		end
		local d = b - a
		if math.abs(d) < 1e-9 then
			if a < -h or a > h then
				return false -- runs beside the box on this axis
			end
		else
			local t1, t2 = (-h - a) / d, (h - a) / d
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			enter = math.max(enter, t1)
			leave = math.min(leave, t2)
			if enter > leave then
				return false
			end
		end
	end
	return true
end

-- The next see-through level one look later: STEP toward SEE_THROUGH while the board is in the way, toward 0 when it
-- is not. Every level is a multiple of STEP, so a part reads back exactly what was written.
function BoardFadeRules.next(level: number, inTheWay: boolean): number
	local now = if level ~= level then 0 else math.clamp(level, 0, BoardFadeRules.SEE_THROUGH)
	if inTheWay then
		return math.min(now + BoardFadeRules.STEP, BoardFadeRules.SEE_THROUGH)
	end
	return math.max(now - BoardFadeRules.STEP, 0)
end

return BoardFadeRules
