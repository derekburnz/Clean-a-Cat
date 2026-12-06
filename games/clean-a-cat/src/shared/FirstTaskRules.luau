--!strict
-- FirstTaskRules: which spa task waits on the player, for the first-time pointer (switch firstPointer, issue 1583,
-- Derek 2026-12-03: "all first steps of each new task ... point/show with a pointer animation what they need to do
-- until they start doing it"). The finger itself and whether a save has met a task are Motion-FX's (UI/HUD/ShowHow,
-- ShowHowRules.TASK_SAY); this only names the task from what the server already tells the client, and says when the
-- player has done one. Pure, so the tests cover it.
--
-- The ids are ShowHowRules.TASK_SAY's: takeCat, tubCat and tip. Its fourth, pickUp, has no step in the game today:
-- the clean cat walks back to its owner by itself (ownerPickup), so nothing here ever names it.
local FirstTaskRules = {}

FirstTaskRules.FLAG = "firstPointer"
FirstTaskRules.TAKE = "takeCat"
FirstTaskRules.TUB = "tubCat"
FirstTaskRules.TIP = "tip"

local DOOR = "door" -- CarryRules.DOOR: the next cat waits with its customer
local ARMS = "arms" -- CarryRules.ARMS: the player carries it

-- The task that waits on the player now, or nil. `carry` is the Player attribute CarryRules.ATTRIBUTE, `jarCoins` the
-- attribute JarRules.ATTRIBUTE and `jarOn` whether the tip jar's switch is on. One at a time: a cat in the arms comes
-- first, then a cat to take, then tips to collect.
function FirstTaskRules.waiting(carry: any, jarCoins: any, jarOn: boolean?): string?
	if carry == ARMS then
		return FirstTaskRules.TUB
	elseif carry == DOOR then
		return FirstTaskRules.TAKE
	elseif
		jarOn == true
		and type(jarCoins) == "number"
		and jarCoins == jarCoins
		and jarCoins > 0
	then
		return FirstTaskRules.TIP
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

-- Whether the jar going from `was` coins to `now` was a collect: it held coins and now holds none. The server
-- clears the attribute for an empty jar, so none is nil as well as 0 (it was only 0 before, and the finger came
-- back on every full jar: issue 1871). The caller asks only while the jar's switch is on.
function FirstTaskRules.collected(was: any, now: any): boolean
	return type(was) == "number"
		and was > 0
		and (now == nil or (type(now) == "number" and now <= 0))
end

return FirstTaskRules
