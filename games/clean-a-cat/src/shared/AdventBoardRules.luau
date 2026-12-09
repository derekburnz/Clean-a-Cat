--!strict
-- AdventBoardRules: the advent board on Bubble Square (issue 2376; Model-Agent's CleanACat_Prop_AdventBoard, issue
-- 2343; TownPropRules station Advent at the town's Spot_Advent). Pure, so tests/specs/AdventBoardRules.spec.luau
-- covers it. AdventBoardController does the drawing, on each player's own device:
--   the ring:   a gold ring on the ground in front of the board, touching its front; walking into it opens the advent
--               card. Since issue 2320 it is WalkUpController's station Advent, the one walk-up rule (WalkUpRules) and
--               ring (UI/StandRing) every town stand uses.
--   the doors:  each door the player has opened turned on its hinge by the model's DoorOpenDegrees, the prize's
--               picture in the nook behind it; the rest shut. Nobody else sees another player's doors.
--   the red !:  over the star (BangAnchor) while today's door waits unopened (`bang`; the shared UI/ReadyBang draws it,
--               issue 2339).
-- Nothing here opens a door: the card's tap fires OpenAdventDoor and AdventService decides.
local AdventBoardRules = {}

AdventBoardRules.STATION = "Advent" -- TownPropRules' station; the board is Town<STATION> in the Stations folder
AdventBoardRules.DOOR_ATTRIBUTE = "Door" -- each door Model's number, 1 to 24
AdventBoardRules.ANGLE_ATTRIBUTE = "DoorOpenDegrees" -- the board's turn for an open door, about the hinge's Y
AdventBoardRules.DEFAULT_ANGLE = -100
AdventBoardRules.PROMPT_ANCHOR = "PromptAnchor" -- the board's Attachment the ring sits in front of
AdventBoardRules.BANG_ANCHOR = "BangAnchor"
AdventBoardRules.PRIZE_PREFIX = "Prize_" -- Prize_1 to Prize_24: the nook behind each door
AdventBoardRules.SWING_SECONDS = 0.6 -- a newly opened door's swing; at once with Reduced Motion

-- Door `door`'s turn in degrees for this player: the board's open angle when opened, else 0 (shut).
function AdventBoardRules.angle(door: number, opened: { number }, openDegrees: unknown): number
	if not table.find(opened, door) then
		return 0
	end
	return if type(openDegrees) == "number"
			and openDegrees == openDegrees
			and math.abs(openDegrees) <= 180
		then openDegrees
		else AdventBoardRules.DEFAULT_ANGLE
end

-- Whether the red ! shows: the calendar runs and today's door waits.
function AdventBoardRules.bang(running: boolean, today: number?): boolean
	return running and today ~= nil
end

return table.freeze(AdventBoardRules)
