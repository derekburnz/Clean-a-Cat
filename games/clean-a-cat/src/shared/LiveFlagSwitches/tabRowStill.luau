--!strict
-- tabRowStill (issue 2763): with windowCentre on, the windows of one tab group (Upgrade and Supplies, Settings and
-- Profile, Play gifts and Free cat) share one top edge, the one that centres the group's tallest tab, so a tab tap
-- never moves the tab row. Read by UI/Window (keepOnScreen) and UI init (Window.membersOf).
return { default = "off" }
