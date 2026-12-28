--!strict
-- SaveWaitRules (issues 4460, 4461, 4462): what a join does while Roblox cannot answer. Pure, so the spec covers it;
-- DataService and the loading screen (LoadingScreenRules.saveMax) read it.
--
-- saveSlow (4461): a save that cannot be loaded used to keep the player in a game where nothing works for as long as
-- the outage lasted. With the switch on the join is given up after MAX_SECONDS and the player is told to come back.
-- A server that could not read its switches either (LiveFlags.missed) does the same: it is in that same outage.
--
-- leaveKeep (4460): a player who leaves while saves fail and comes straight back to the same server got the save from
-- before the last one, because that last write was still being tried. With the switch on the join waits for it.
local SaveWaitRules = {}

SaveWaitRules.FLAG = "saveSlow"
SaveWaitRules.KEEP_FLAG = "leaveKeep"
SaveWaitRules.MAX_SECONDS = 120 -- ProfileStore takes a save another server still holds within about 45 s, so well over
SaveWaitRules.SWITCH_SECONDS = 20 -- (4462) the longest a join waits for the server's first read of the switches
-- (leaveKeep) another write of this save that lands after the leave is one sent before it, or a save that another
-- server has taken over since. In the second case the last write never lands, so the join waits this long at most.
SaveWaitRules.OTHER_SECONDS = 10
SaveWaitRules.SORRY =
	"Roblox is slow right now. Your cats are safe! Please come back in a few minutes."

-- Whether a join that has waited `waited` seconds for its save is given up.
function SaveWaitRules.givesUp(on: boolean, missed: boolean, waited: number): boolean
	return (on or missed) and waited >= SaveWaitRules.MAX_SECONDS
end

-- (issue 4764) Whether a join by `userId` waits: one of `holders`, the user ids of the other players whose saves this
-- server holds, is the same person from the visit before. A quick rejoin gets a new Player while the old one's leave
-- steps still run.
function SaveWaitRules.stillHeld(holders: { number }, userId: number): boolean
	return table.find(holders, userId) ~= nil
end

-- Whether `saved`, a copy of the save that just landed, is the one the player left with. The leave adds the visit to
-- playSeconds and stamps lastSeen, so a copy sent before it differs.
function SaveWaitRules.isLast(
	saved: unknown,
	last: { playSeconds: number, lastSeen: number }
): boolean
	if type(saved) ~= "table" then
		return false
	end
	local copy = saved :: { [string]: unknown }
	return copy.playSeconds == last.playSeconds and copy.lastSeen == last.lastSeen
end

return table.freeze(SaveWaitRules)
