--!strict
-- crateBeside (issue 4052; seen at 705 x 338 while fixing the 2026-12-22 bug run's finding 4): on a short phone with
-- Fuse all and the crates row both showing, the Pets window's crates card stands in the heading row beside Fuse all
-- and says its count as "x9" (UI/PetsWindow, shared/CrateBesideRules), so the pets list gets the card's row and a
-- whole tile shows down to its Fuse pill. Off: the card keeps its own row and a tile is cut at the window's foot.
return { default = "off" }
