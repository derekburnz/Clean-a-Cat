--!strict
-- WaitingSignRules: the "Waiting for owner" sign in front of every spa nobody has (switch waitSign, issue 1773, Derek
-- 2026-12-04: "have a for rent or waiting for owner sign on it so that people don't get confused with which are real
-- players and which are waiting for someone to join"). Model-Agent's CleanACat_Prop_WaitingSign is a board on a post
-- with a pink door and a gold key for the picture and a blank strip, the part named Screen, for the words. Its front
-- faces -Z, which is the street side of a plot, and its pivot is on the ground under the board.
-- Client/Controllers/WaitingSignController draws them on each client: a plot is free while no player's slot
-- attribute holds it, so nothing new goes over the network and the sign is gone the moment a player takes the plot.
local WaitingSignRules = {}

WaitingSignRules.FLAG = "waitSign"
-- With this switch on the empty spas show shut doors with a small Empty sign instead (issue 3317, StreetDressRules),
-- and no signpost stands.
WaitingSignRules.YIELDS_TO = "emptyDoors"
WaitingSignRules.ASSET = "CleanACat_Prop_WaitingSign"
WaitingSignRules.FOLDER = "CleanACat_WaitingSigns" -- in Workspace, on this client only
WaitingSignRules.SCREEN = "Screen"
WaitingSignRules.TEXT = "Waiting for owner"
-- From the plot's pivot: on the pavement in front of the entrance (the line's mats are at x -5 and end at z -21.5,
-- the opening's spot is at z -27), floor top 0.5. Not in the plot model; Sync-Agent may tune it from a Studio look.
WaitingSignRules.OFFSET = Vector3.new(-5, 0.5, -25)

-- Do the signposts stand?
function WaitingSignRules.on(isOn: (string) -> boolean): boolean
	return isOn(WaitingSignRules.FLAG) and not isOn(WaitingSignRules.YIELDS_TO)
end

function WaitingSignRules.name(slot: number): string
	return `WaitingSign{slot}`
end

-- The slots nobody has, lowest first. `taken` is the slots players hold; anything that is not a whole slot number
-- from 1 to `count` is ignored, so a bad attribute never hides or adds a sign.
function WaitingSignRules.free(taken: { number }, count: number): { number }
	local held: { [number]: boolean } = {}
	for _, slot in taken do
		if type(slot) == "number" and slot == math.floor(slot) and slot >= 1 and slot <= count then
			held[slot] = true
		end
	end
	local free: { number } = {}
	for slot = 1, count do
		if not held[slot] then
			table.insert(free, slot)
		end
	end
	return free
end

return WaitingSignRules
