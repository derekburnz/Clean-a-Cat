--!strict
-- tagInside (issue 3875, with tagAlways; Derek 2026-12-22: "cat bubbles show too far away outside spa"): the cat face
-- bubbles over waiting counter cats show only while the player is inside their own spa, under its roof
-- (client/Spa/OwnRoof, the test doorMarks uses), and come back at the doorway (shared/RarityMarkRules.insideOnly;
-- CounterCardController reads it). Pictures only, this device only, nothing on the server. Off: they show from 80
-- studs off, through the spa's front wall.
return { default = "off" }
