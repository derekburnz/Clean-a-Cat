--!strict
-- stuckGo: a press on the goal card's Go starts the idle hand's 45 seconds over, and the hand and its card wait while Go's
-- floor arrow leads the player (issue 4968). Without it the card comes up in front of the arrow the player follows.
-- Needs stuckPointer. Read by Controllers/StuckPointerController. Client only.
return { default = "off" }
