--!strict
-- offerSmall (issue 5134; Derek 2026-12-29: "the starter pack is too in the middle of screen and to big on mobile and
-- prob all devices" and "the gap between the 2x couns and the cost 5robux showing is too big bring the 5 robux part up
-- more"): the Starter Pack's pile (starterStack) is about a third smaller each way on every screen, so it ends nearer
-- the edge, and the 2x money's price stands close under its "x2", never over it. Client only: no price, save or remote
-- change. Read by StarterStackRules, CoinBoostViewRules, HUD/StarterAd and HUD/SideButtons.
-- Go-live line: docs/growth/go-live/offerSmall.md.
return { default = "off" }
