--!strict
-- tabFrameFirst: (issue 3243, from the all menus pass, issue 3223; Derek 2026-12-15: "the menus are off centred and
-- not using the entire screen still") the first open of a tab group in a visit is framed too. A card that nearly
-- fills the room (the Advent calendar, Looks, Free cat, the Index tabs on a phone) still hangs from the top of the
-- room, as tabRowWide has it, but the group's frame is then the whole room: the card reaches the bottom, its list
-- grows into it, and every tab tapped while the group stays open fills that same frame, so the tab row never moves.
-- A later open, with every tab's height known, centres the tallest tab's frame. Client only: UI/Window
-- (keepOnScreen). Needs tabFrame and tabRowWide. Off: nothing changes.
return { default = "off" }
