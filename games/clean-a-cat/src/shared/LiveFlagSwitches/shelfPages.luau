--!strict
-- shelfPages (issue 4290): round side arrows beside the Crates window's row when it does not all fit, whole cards only,
-- and on a goal to open a crate the yellow arrow leads to the held crate: the Pets window's crates row, the side arrow
-- toward its card, then its Open. Client only (ShelfPageRules, UI/SidePager, UI/CrateShelf, GuideController). Needs
-- crateShelf; the yellow arrow needs goArrow.
return { default = "off" }
