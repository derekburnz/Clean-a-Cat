--!strict
-- visitorPopOnce: one pop up when a special visitor leaves a crate (issue 4281; Derek 2026-12-24: "no need to have 2
-- popups for the special cat (catname left you a crate then right after you got a crate) just make it one").
-- "Sherbet left you a crate!" stays, with the crate's picture; the first crate's line "You got a crate! Open it in
-- Pets" stays away after it. The Pets button's red "!" still marks the crate. ToastRules.visitorCrate and
-- firstCrateDue, read by Controllers/CrateController. Client only; needs pets, crateMenu and specialVisitors.
return { default = "off" }
