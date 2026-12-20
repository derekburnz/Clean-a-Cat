--!strict
-- boardLeave (issue 3569): the What's new window opened from the Ideas Board's Look prompt closes once the player walks
-- more than BoardRules.LEAVE_REACH studs from the board; a window closed by hand or opened elsewhere is left alone.
-- Read by BoardController (client only).
return { default = "off" }
