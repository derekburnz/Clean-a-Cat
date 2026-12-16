--!strict
-- recapTidy: (issue 3242; Derek 2026-12-15: "the menus are off centred and not using the entire screen still they are
-- like towards the bottom", "make issue/qa all of menus make sure they show properly on all devices") the leftovers of
-- recapMiddle on the wash recap card in the middle of the screen: a coin row's words keep clear of its amount (they
-- shrink to their room: "Happy owner tip, doubled" ran under a three digit amount where rows stand two to a line), a
-- card with nine coin rows keeps the one frame (its rows share the frame's height, so it stays in the middle and Next
-- cat keeps its spot), and on a tablet, a desktop and a TV the card grows to about six tenths of the room's height.
-- First session change (the first recap). Client only: RecapTidyRules, UI/Recap. Needs recapMiddle (and so
-- recapCalm). Off: nothing changes.
return { default = "off" }
