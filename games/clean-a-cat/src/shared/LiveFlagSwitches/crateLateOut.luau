--!strict
-- crateLateOut (issue 3784, Derek 2026-12-21: "missing cats but floating symbols at start sometimes"): a counter cat
-- still hidden waiting for its crate scene comes out on the counter CARD_LATEST (20 s) past CounterReadyAt, the moment
-- its face bubble and heart bar show (Effects/CounterCrate, step). Right after join a customer standing a little off
-- a stale WalkTo kept the cat hidden for good under its bubble. This device only, nothing on the server.
return { default = "off" }
