--!strict
-- PerfumeJetRules (switch perfumeJet, issue 5213). Derek, 2026-12-29: "make perfume actually shoot out with each perfume
-- circle click". Every press that settles a circle of the perfume's rhythm game (PerfumeBeatRules), a late one too, makes
-- the bottle turn to that circle, kick back and shoot a jet of pink mist from its nozzle to it. Before, a hit only puffed
-- on the cat and the bottle hung beside him. Pure: ScrubController.sprayWait moves the bottle and has Effects/PerfumeJet
-- draw the jet; tests/specs/PerfumeJetRules.spec.luau covers this.
local PerfumeJetRules = {}

PerfumeJetRules.FLAG = "perfumeJet"
PerfumeJetRules.HOLD = 0.28 -- seconds the bottle stays on the tapped circle before it turns to the next
PerfumeJetRules.KICK = 0.22 -- studs it is knocked back, at the most
PerfumeJetRules.KICK_UP = 0.05 -- seconds to its farthest; it eases home over the rest of HOLD
PerfumeJetRules.FLIGHT = 0.2 -- seconds the mist takes from the nozzle to the circle
PerfumeJetRules.LEAST, PerfumeJetRules.MOST = 4, 30 -- studs a second, so an odd distance never gives an odd jet

-- Is the bottle still on a circle tapped `ago` seconds before?
function PerfumeJetRules.holds(ago: number): boolean
	return ago >= 0 and ago < PerfumeJetRules.HOLD
end

-- How far back the bottle is, in studs, `ago` seconds after the tap; `still` (Reduced Motion) keeps it where it is.
function PerfumeJetRules.kick(ago: number, still: boolean): number
	if still or not PerfumeJetRules.holds(ago) then
		return 0
	end
	if ago < PerfumeJetRules.KICK_UP then
		return PerfumeJetRules.KICK * ago / PerfumeJetRules.KICK_UP
	end
	local home = (ago - PerfumeJetRules.KICK_UP) / (PerfumeJetRules.HOLD - PerfumeJetRules.KICK_UP)
	return PerfumeJetRules.KICK * (1 - home) ^ 2
end

-- How fast the mist flies to a circle `distance` studs from the nozzle.
function PerfumeJetRules.speed(distance: number): number
	if distance ~= distance then
		return PerfumeJetRules.LEAST
	end
	return math.clamp(
		distance / PerfumeJetRules.FLIGHT,
		PerfumeJetRules.LEAST,
		PerfumeJetRules.MOST
	)
end

return table.freeze(PerfumeJetRules)
