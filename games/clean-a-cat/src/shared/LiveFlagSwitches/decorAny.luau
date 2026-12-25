--!strict
-- decorAny: (issue 4522) a Decor Crate gives any of its pieces the player has not built, each the same chance, whatever
-- the build order or the spa's level. Off, only the piece the Build window offers next. The Market's odds, the card,
-- the roll and the server's pick read the same list. Needs decorCrates.
-- Read by DecorCrateService (DecorCrateRules.ANY_FLAG).
return { default = "off" }
