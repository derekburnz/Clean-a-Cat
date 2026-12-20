--!strict
-- roomFill: issue 3646 (Derek 2026-12-19: "menus like the daily reward menu show a bunch of empty space"). The windows
-- the UI gate's emptyspace check flagged fill their frame: a list taller than its rows spreads the rows over it
-- (UI/RoomFill), a short tab of a group grows its list into the group's frame (Window.fillSpare), and an empty list
-- shows a big picture and its words in the middle. Client only; needs tabFill for the tab part.
return { default = "off" }
