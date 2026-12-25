--!strict
-- ClaimWaitRules (switch claimWait, issue 4486): the custom event claim_wait. Since questTapClaim a main quest counts when
-- its Claim is tapped, so the goals funnel cannot tell a player who left from one who never saw the Claim. One event a
-- finished quest: the value is the seconds it waited in this visit, field 1 the quest's id, field 2 how it ended,
-- "claimed" or "left". Pure, so tests/specs/ClaimWaitRules.spec.luau covers it; GuideService keeps the waits.
local ClaimWaitRules = {}

ClaimWaitRules.FLAG = "claimWait"
ClaimWaitRules.EVENT = "claim_wait"
ClaimWaitRules.CLAIMED = "claimed"
ClaimWaitRules.LEFT = "left"

export type Wait = { id: string, since: number }

-- The wait to keep now that the quest `id` is finished and waits (nil: none does), `now` in seconds. The same quest
-- keeps its start.
function ClaimWaitRules.keep(wait: Wait?, id: string?, now: number): Wait?
	if id == nil then
		return nil
	end
	if wait and wait.id == id then
		return wait
	end
	return { id = id, since = now }
end

-- The event of a wait that ends at `now` as `how`: its value and fields.
function ClaimWaitRules.event(wait: Wait, how: string, now: number): (number, { string })
	return math.max(0, math.floor(now - wait.since + 0.5)), { wait.id, how }
end

return table.freeze(ClaimWaitRules)
