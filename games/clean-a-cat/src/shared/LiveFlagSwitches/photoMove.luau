--!strict
-- photoMove: (issue 5192, Derek 2026-12-29: "sometime after camera shot the picture gets stuck there on screen for a
-- bit and lags") the photo's big print stood dead still for most of a second, then the frame that opens the result
-- card ran long: the card's cat faces looked for the counter's cats by reading every part of every customer. With the
-- switch on the print is 0.15 s shorter and grows and sways the whole time it is up (needs photoBeat, cardSooner and
-- printGone, as on dev), and the counter's cats are found with one look per customer. Read by Effects/PhotoFx at each
-- tap and Controllers/CarryController; rules in PhotoBeatRules, BigPrint.alive and CounterRules.catsIn. Client only.
return { default = "off" }
