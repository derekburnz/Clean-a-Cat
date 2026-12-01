--!strict
-- LeaveCleanup: when the server destroys what a player leaves behind (switch leaveCleanup, issue 1395). A replaced
-- character, or a player's last one after they leave, is only taken out of the world by Roblox, not destroyed, so
-- every connection made to it keeps it, and the Player, in memory for the server's life. Server memory then grows
-- with each join and leave. LeaveCleanupService destroys them a short while later, once nothing should need them.
-- Pure, so tests/specs/LeaveCleanup.spec.luau covers it.

local LeaveCleanup = {}

LeaveCleanup.FLAG = "leaveCleanup"
LeaveCleanup.CHARACTER_SECONDS = 5 -- after a character is replaced, or its player leaves
LeaveCleanup.PLAYER_SECONDS = 30 -- after a player leaves, once their save is let go (DataService.get is nil)
LeaveCleanup.SAVE_WAIT_SECONDS = 120 -- the longest a Player is kept waiting for its save to be let go

-- Whether a character can be destroyed now: it is out of the world (no parent) and is not its player's current one.
-- A character still in the world is left alone, whatever moved it there.
function LeaveCleanup.characterGone(hasParent: boolean, isCurrent: boolean): boolean
	return not hasParent and not isCurrent
end

-- Whether a Player who left `waited` seconds ago can be destroyed now: their save is let go (`saveHeld` false) and
-- PLAYER_SECONDS have passed, or SAVE_WAIT_SECONDS have passed whatever the save says (it is ProfileStore's job by
-- then; the Player object is not needed to write it).
function LeaveCleanup.playerGone(waited: number, saveHeld: boolean): boolean
	if waited >= LeaveCleanup.SAVE_WAIT_SECONDS then
		return true
	end
	return not saveHeld and waited >= LeaveCleanup.PLAYER_SECONDS
end

return table.freeze(LeaveCleanup)
