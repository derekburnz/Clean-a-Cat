--!strict
-- RinseRestRules: water from a finger that rests beside the cat in the rinse (switch rinseRest, issue 5210). At two
-- thirds of the bar he turns about a quarter round, and a finger that rested on the side of his face then pointed past
-- him: no water counted and the bar stood still at 0.67 for as long as the finger stayed. With the switch on, a finger
-- off him but still beside him sprays the foam nearest to where it points. On a cat with the longer wash (washThorough)
-- the water lands where the finger passes him, and WashThoroughRules.work counts it as slowly as any hand that stays on
-- one spot. The shower is then held in front of him (`front`), as at the depth of his middle his own side covered it.
-- Pure: ScrubController.rinseBeside sprays, ScrubController.holdTool holds the shower.
local RinseRestRules = {}

RinseRestRules.FLAG = "rinseRest"
-- How far from his middle still counts, as a share of his box's corner to corner. Half of that is a ball round him that
-- holds him however he is turned, so a finger that was on him before a turn still counts after it. The rest is for a
-- box whose middle moves as he turns.
RinseRestRules.NEAR = 0.6

-- The point nearest to `point` on the line from `origin` along the unit vector `unit`.
local function nearestOn(origin: Vector3, unit: Vector3, point: Vector3): Vector3
	return origin + unit * math.max((point - origin):Dot(unit), 0)
end

-- Where a finger pointing from `origin` along `direction` passes him closest, or nil when that is too far off him:
-- `middle` and `size` are his box's.
function RinseRestRules.beside(
	origin: Vector3,
	direction: Vector3,
	middle: Vector3,
	size: Vector3
): Vector3?
	if direction.Magnitude <= 0 then
		return nil
	end
	local at = nearestOn(origin, direction.Unit, middle)
	return if (at - middle).Magnitude <= size.Magnitude * RinseRestRules.NEAR then at else nil
end

-- The one of `foam` (the puffs still on him) that such a finger sprays, or nil when it points too far off him.
function RinseRestRules.aim(
	origin: Vector3,
	direction: Vector3,
	middle: Vector3,
	size: Vector3,
	foam: { Vector3 }
): Vector3?
	if RinseRestRules.beside(origin, direction, middle, size) == nil then
		return nil
	end
	local best: Vector3? = nil
	local least = math.huge
	for _, puff in foam do
		local off = (nearestOn(origin, direction.Unit, puff) - puff).Magnitude
		if off < least then
			best, least = puff, off
		end
	end
	return best
end

-- How far in front of him the shower is held, in studs: it is drawn a little behind the point it is held at.
RinseRestRules.CLEAR = 0.5

-- The middle of the side of his box (`box`, `size`) that a camera at `eye` looking along `look` sees, CLEAR nearer to
-- it, and never past halfway to it.
function RinseRestRules.front(eye: Vector3, look: Vector3, box: CFrame, size: Vector3): Vector3
	local deep = math.abs(box.XVector:Dot(look)) * size.X
		+ math.abs(box.YVector:Dot(look)) * size.Y
		+ math.abs(box.ZVector:Dot(look)) * size.Z
	local far = math.max((box.Position - eye):Dot(look), 0)
	return box.Position - look * math.min(deep / 2 + RinseRestRules.CLEAR, far / 2)
end

return table.freeze(RinseRestRules)
