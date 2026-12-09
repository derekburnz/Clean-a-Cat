--!strict
-- FirstTaskRules: which spa task waits on the player, for the first-time pointer (switch firstPointer, issue 1583,
-- Derek 2026-12-03: "all first steps of each new task ... point/show with a pointer animation what they need to do
-- until they start doing it"). The finger itself and whether a save has met a task are Motion-FX's (UI/HUD/ShowHow,
-- ShowHowRules.TASK_SAY); this only names the task from what the server already tells the client, and says when the
-- player has done one. Pure, so the tests cover it.
--
-- The ids are ShowHowRules.TASK_SAY's: takeCat and tubCat. Its pickUp has no step in the game today: the clean cat
-- walks back to its owner by itself (ownerPickup), and its tip went with the tip jar (issue 2311), so nothing here
-- names either.
local FirstTaskRules = {}

FirstTaskRules.FLAG = "firstPointer"
FirstTaskRules.TAKE = "takeCat"
FirstTaskRules.TUB = "tubCat"

local DOOR = "door" -- CarryRules.DOOR: the next cat waits with its customer
local ARMS = "arms" -- CarryRules.ARMS: the player carries it

-- The task that waits on the player now, or nil. `carry` is the Player attribute CarryRules.ATTRIBUTE. One at a
-- time: a cat in the arms comes first, then a cat to take.
function FirstTaskRules.waiting(carry: any): string?
	if carry == ARMS then
		return FirstTaskRules.TUB
	elseif carry == DOOR then
		return FirstTaskRules.TAKE
	end
	return nil
end

-- The task the player did when the carry attribute went from `was` to `now`, or nil: the cat came into their arms
-- (taken), or left them for the tub (put in). `asked` is whether the player's own "Put in tub" was asked for that
-- cat: the attribute also clears when the server replaces the cat or the carry switch goes off, and that is no task
-- done.
function FirstTaskRules.carried(was: any, now: any, asked: boolean?): string?
	if now == ARMS and was ~= ARMS then
		return FirstTaskRules.TAKE
	elseif was == ARMS and now == nil and asked == true then
		return FirstTaskRules.TUB
	end
	return nil
end

return FirstTaskRules
