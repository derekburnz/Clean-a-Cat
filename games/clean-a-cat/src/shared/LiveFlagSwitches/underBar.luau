--!strict
-- underBar: (issue 3809, Derek 2026-12-21 on a PC: "sometimes when swapping to looks tab it brings it too high
-- overlapping buttons from roblox") an open window's card is checked where it really stands each time it moves or
-- changes size, and one above the room's top (under Roblox's top bar) moves down to it with its X tucked into the
-- card's corner. Client only: UI/Window (underBar). Off: nothing changes, no watch is hooked.
return { default = "off" }
