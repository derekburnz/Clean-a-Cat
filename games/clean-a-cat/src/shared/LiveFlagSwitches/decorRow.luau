--!strict
-- decorRow: (issue 4523) the Pets window's crates row and its red "!" count held Decor Crates too, with the Decor
-- Crate's picture when no pet crate is held. Needs decorCrates, crateMenu and crateShelf.
-- Read by CrateController (DecorCrateRules.ROW_FLAG).
return { default = "off" }
