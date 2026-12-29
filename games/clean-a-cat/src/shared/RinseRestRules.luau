--!strict
-- RinseRestRules: water from a finger that rests beside the cat in the rinse (switch rinseRest, issue 5210). At two
-- thirds of the bar he turns about a quarter round, and a finger that rested on the side of his face then pointed past
-- him: no water counted and the bar stood still at 0.67 for as long as the finger stayed. With the switch on, a finger
-- off him but still beside him sprays the foam nearest to where it points. Pure: ScrubController.rinseBeside sprays.
local RinseRestRules = {}

RinseRestRules.FLAG = "rinseRest"
-- How far from his middle still counts, as a share of his box's corner to corner. Half of that is a ball round him that
-- holds him however he is turned, so a finger that was on him before a turn still counts after it. The rest is for a
-- box whose middle moves as he turns.
RinseRestRules.NEAR = 0.6

-- How far `point` is from the line from `origin` along the unit vector `direction`.
local function gap(origin: Vector3, direction: Vector3, point: Vector3): number
	local along = math.max((point - origin):Dot(direction), 0)
	return (origin + direction * along - point).Magnitude
end

-- The one of `foam` (the puffs still on him) that a finger pointing from `origin` along `direction` sprays, or nil when
-- it points too far off him: `middle` and `size` are his box's.
function RinseRestRules.aim(
	origin: Vector3,
	direction: Vector3,
	middle: Vector3,
	size: Vector3,
	foam: { Vector3 }
): Vector3?
	if direction.Magnitude <= 0 then
		return nil
	end
	local unit = direction.Unit
	if gap(origin, unit, middle) > size.Magnitude * RinseRestRules.NEAR then
		return nil
	end
	local best: Vector3? = nil
	local least = math.huge
	for _, puff in foam do
		local off = gap(origin, unit, puff)
		if off < least then
			best, least = puff, off
		end
	end
	return best
end

return table.freeze(RinseRestRules)
