--!strict
-- slotsFill: (issue 3880, the 2026-12-22 bug run on a 705 x 338 phone: "Only You is seen, and the helpers need a scroll
-- nobody would guess") the Pets window's slot list is as tall as its column: the room the screen leaves, or the left
-- column as it stands where that is taller, and it follows the pets list when the window's placement trims or grows
-- that one (read by UI/PetsWindow; UI/Window leaves a list marked Window.FOLLOWS_ATTR alone). Off: the list also
-- gives up the height of the crates row and of Fuse all's heading, which stand only in the left column, and leaves a
-- blank band under its rows.
return { default = "off" }
