--!strict
-- tabRowPop (issue 3004, Studio device test 2026-12-12): a window's tab row is laid at the window's settled scale, not
-- the smaller one it has while it still pops in (Motion.popIn), so the 44 px taps are one height in every tab of a group
-- and the row no longer moves 2 to 3 px from Settings to Profile on a Galaxy A06 (UI/WindowTabs). Off by default.
return { default = "off" }
