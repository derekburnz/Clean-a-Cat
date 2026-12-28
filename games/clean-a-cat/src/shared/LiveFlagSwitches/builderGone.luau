--!strict
-- builderGone: (needs buildInstant; issue 4735, Derek 2026-12-27: "remove the 2x building pass ... from the game" and
-- "make everything purchased instant") nothing sells or shows the Second Builder pass or a Finish now, the Starter
-- Pack gives the Extra Worker in its place, and Every Pass and its saving count it no more. An owner of the pass
-- (Every Pass too) gets one swap, once: the Extra Worker, else the second pet slot, else a looks pack, else 2,000
-- coins; a Finish now receipt that still comes in is paid in coins (BuilderGoneRules, BuilderGoneService, Passes,
-- StarterRules, PurchaseService.retire). With buildInstant off it does nothing; off by default
return { default = "off" }
