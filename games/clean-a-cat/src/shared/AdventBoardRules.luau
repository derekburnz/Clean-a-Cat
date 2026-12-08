--!strict
-- AdventBoardRules: the advent board on Bubble Square (issue 2376; Model-Agent's CleanACat_Prop_AdventBoard, issue
-- 2343; TownPropRules station Advent at the town's Spot_Advent). Pure, so tests/specs/AdventBoardRules.spec.luau
-- covers it. AdventBoardController does the drawing, on each player's own device:
--   the ring:   a gold ring on the ground in front of the board, touching its front. Walking into it opens the advent
--               card (the walk-up rule of docs/design/clean-a-cat/features/cat-cafe-stations.md section 2: a step
--               in from outside opens it, never while another window is open or a cat is carried; walking out past
--               the ring and LEAVE_EXTRA closes it; a card closed by hand stays shut until the player walks out and
--               back in). Derek's exception to "no menu opens by itself" for town stands with a drawn ring.
--   the doors:  each door the player has opened turned on its hinge by the model's DoorOpenDegrees, the prize's
--               picture in the nook behind it; the rest shut. Nobody else sees another player's doors.
--   the red !:  over the star (BangAnchor) while today's door waits unopened.
-- Nothing here opens a door: the card's tap fires OpenAdventDoor and AdventService decides.
local AdventBoardRules = {}

AdventBoardRules.STATION = "Advent" -- TownPropRules' station; the board is Town<STATION> in the Stations folder
AdventBoardRules.DOOR_ATTRIBUTE = "Door" -- each door Model's number, 1 to 24
AdventBoardRules.ANGLE_ATTRIBUTE = "DoorOpenDegrees" -- the board's turn for an open door, about the hinge's Y
AdventBoardRules.DEFAULT_ANGLE = -100
AdventBoardRules.PROMPT_ANCHOR = "PromptAnchor" -- the board's Attachment the ring sits in front of
AdventBoardRules.BANG_ANCHOR = "BangAnchor"
AdventBoardRules.PRIZE_PREFIX = "Prize_" -- Prize_1 to Prize_24: the nook behind each door
-- Cat Cafe's town ring: radius 8 at 0.7 on its square (5.6). Opens at or under RADIUS from the middle, closes past
-- RADIUS plus LEAVE_EXTRA, so standing on the edge never flickers.
AdventBoardRules.RADIUS = 5.6
AdventBoardRules.LEAVE_EXTRA = 2
AdventBoardRules.SWING_SECONDS = 0.6 -- a newly opened door's swing; at once with Reduced Motion

export type Step = { inside: boolean, open: boolean, close: boolean }

-- One look at the ring: the flat distance from the character to its middle, whether the player was inside last
-- time, and whether they may be shown the card now (offered, no other window, no cat carried). A step in from
-- outside opens; a step out past the leave edge closes. While blocked, standing in the ring opens nothing, so a
-- card closed by hand stays shut until the player steps out and back in.
function AdventBoardRules.step(distance: number, wasInside: boolean, free: boolean): Step
	local inside = if wasInside
		then distance <= AdventBoardRules.RADIUS + AdventBoardRules.LEAVE_EXTRA
		else distance <= AdventBoardRules.RADIUS
	return {
		inside = inside,
		open = inside and not wasInside and free,
		close = wasInside and not inside,
	}
end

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
