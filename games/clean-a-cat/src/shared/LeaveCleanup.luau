--!strict
-- LeaveCleanup (issue 1395): server memory. The place does not turn on Workspace.PlayerCharacterDestroyBehavior (a
-- Properties setting no script can set; Sync sets it in the place file), so a character that respawns and a player who
-- leaves are only taken out of the game, not destroyed. Any connection made to them or their parts then keeps them in
-- memory for the server's life (Catch a Cat Cafe measured server memory growing about 97% over a server's life). With
-- the leaveCleanup switch on, LeaveCleanupService destroys an old character CHARACTER_SECONDS after it is replaced or
-- its player leaves, and the Player object PLAYER_SECONDS after the player leaves, well after DataService has released
-- the save (it releases at once on PlayerRemoving). Off keeps the old behaviour. Pure.

local LeaveCleanup = {}

LeaveCleanup.FLAG = "leaveCleanup" -- shared/LiveFlags, off by default
LeaveCleanup.CHARACTER_SECONDS = 5
LeaveCleanup.PLAYER_SECONDS = 30

-- Whether an old character may go: it has left the game (no parent) and is not the player's character any more.
function LeaveCleanup.characterGone(parent: Instance?, isCurrent: boolean): boolean
	return parent == nil and not isCurrent
end

-- Whether a Player object may go: it has left the game (no parent).
function LeaveCleanup.playerGone(parent: Instance?): boolean
	return parent == nil
end

return LeaveCleanup
