--!strict
-- passBright (issue 5182; Derek 2026-12-29: "cat pass coloring also nothing really stands out", "make the where yo buy
-- paid pass more obvious", "remove the % symbol from these crates"): the CatPass window in the Daily rewards colours, a
-- dark sell panel with a bigger gold button, a gold Unlock button with the price at the head of the locked Paid row, and
-- no "%" on its crates (all on the free track; their odds stay in the crate window). Not while the Christmas look shows.
-- Read by UI/CatPassBright, UI/CatPassWindow and UI/PassPanel. Looks only: no remote, save or price change.
return { default = "off" }
