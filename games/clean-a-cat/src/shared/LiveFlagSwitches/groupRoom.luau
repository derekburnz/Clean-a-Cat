--!strict
-- groupRoom (issue 3561): a tab group's width leaves out a member's width asked for a room of another width (the
-- screen turned, or a notch phone's side strips came in after the join), so the first tab no longer opens 125 design
-- px too wide and the row no longer moves 24 px on the next tab. Read by UI/Window. Client only.
return { default = "off" }
