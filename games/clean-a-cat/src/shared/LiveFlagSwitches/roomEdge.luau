--!strict
-- roomEdge: (issue 3351, Derek 2026-12-16: "the pets menu seems to open up off screen after a certain amount of pets")
-- on a big screen (UI scale over 1, such as 1805 x 1002) every window keeps 4% of the room's height clear above and
-- below it, so the Pets window with many pets (a whole room frame, tabFrameFirst) no longer runs from the top bar to
-- the screen's bottom; and on any screen an X that would stand above the room tucks into the card's corner. Phones
-- keep the whole room. Client only: UI/Window (keepOnScreen). Off: nothing changes.
return { default = "off" }
