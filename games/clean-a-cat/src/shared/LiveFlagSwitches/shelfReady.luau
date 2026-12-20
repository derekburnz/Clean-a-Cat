--!strict
-- shelfReady (issue 3584): the Crates window opens whole, never its pictures popping in one by one. While the Pets
-- window (the way in) is open the cards' pictures are fetched and kept ready to draw, and a picture still loading on
-- open keeps the body covered until all are in (0.6 s at most). Client only (UI/CrateShelf, UI/Motion.coverBody).
return { default = "off" }
