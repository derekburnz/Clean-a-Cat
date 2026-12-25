--!strict
-- emptyLeaves: (issue 4633; Derek 2026-12-25: "Some cats hit 0 patience and they just get stuck on 0 patience. Make
-- sure they actually leave.") the hold of a wash and of the pauses between washes (washPause, holdWhileWashing,
-- holdPauses) skips a heart bar with HeartRules.LAST_SHARE or less left: it runs out in a few seconds and the customer
-- leaves with their cat, where it stood still at under 1%, drawn as 0, for the whole wash. Every other bar is held as
-- before, and before 10 minutes of play no cat leaves (HeartRules.runsOut, SpaService.tickHearts and sendQueue).
return { default = "off" }
