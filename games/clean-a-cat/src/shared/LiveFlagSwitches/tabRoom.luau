--!strict
-- tabRoom (issue 3474): a tab group's shared width (tabRowWide) never runs past the room of the window being fit, so
-- a sibling's width remembered while hidden cannot push the Advent card's X, doors and OPEN under a sideways notch
-- phone's notch. Read by UI/Window (groupWidth).
return { default = "off" }
