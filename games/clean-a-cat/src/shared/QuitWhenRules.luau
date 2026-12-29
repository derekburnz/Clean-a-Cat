--!strict
-- QuitWhenRules (switch quitWhen, issue 5114): the custom event quit_when, once as a player leaves their first session:
-- where in the tutorial they stood, how long they had played and what they were doing. quit_point has the step without
-- the minute and session_end the minute without the step, and both use all three of their fields.
--
--   value    the number of the last onboarding_v4 step reached (onboarding_v3 while that one runs)
--   field 1  its name
--   field 2  the minutes band, as session_end's (LeaveRules.band): first_1_3m
--   field 3  what they were doing, as session_end's (LeaveRules.ACTIVITIES)
--
-- FunnelService knows the step as the save is let go, LeaveTrackService the rest as the player leaves, in either order:
-- each hands over its half, and the event is ready once both are there.
-- Pure, so tests/specs/QuitWhenRules.spec.luau covers it.
local LeaveRules = require(script.Parent:WaitForChild("LeaveRules"))

local QuitWhenRules = {}

QuitWhenRules.FLAG = "quitWhen"
QuitWhenRules.EVENT = "quit_when"
QuitWhenRules.WAIT = 10 -- seconds one half waits for the other

export type Step = { number: number, name: string }
export type Leave = { seconds: number, activity: string }
export type Halves = { step: Step?, leave: Leave?, sent: boolean? }

-- The event's value and fields the first time both halves are there, else nil. Only a first session has a step.
function QuitWhenRules.ready(halves: Halves): (number?, { string }?)
	local step, leave = halves.step, halves.leave
	if halves.sent or step == nil or leave == nil then
		return nil, nil
	end
	halves.sent = true
	return step.number, { step.name, LeaveRules.band(leave.seconds, true), leave.activity }
end

return table.freeze(QuitWhenRules)
