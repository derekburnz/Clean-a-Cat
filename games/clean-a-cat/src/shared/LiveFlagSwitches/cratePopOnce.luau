--!strict
-- cratePopOnce: one prize pop up for a claimed crate (issue 4137; Derek 2026-12-23: "after clicking claim it pops up
-- twice its repetitive only needs 1"). When a claim's notice names a crate (the Daily card's "Day 1: Royal Crate!"),
-- the first crate's line "You got a crate! Open it in Pets" stays away: it showed the same crate in a second pop up.
-- The Pets button's red "!" still marks the crate. ToastRules.crateClaim and firstCrateDue, read by
-- Controllers/CrateController. Client only; needs pets and crateMenu.
return { default = "off" }
