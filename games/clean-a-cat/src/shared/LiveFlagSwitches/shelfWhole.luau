--!strict
-- shelfWhole (issue 3874): the Crates window opens with every picture already in, on every open. The cards are drawn
-- while the Pets window is open and kept while the crates are the same, the Decor Crate's pieces are kept ready too, a
-- ready picture never fades in, and a tap before all are ready waits up to 0.5 s with the Pets window still showing.
-- Client only (UI/CrateShelf, CrateShelfRules.cardsKey). Needs crateShelf, shelfReady and shelfShow.
return { default = "off" }
