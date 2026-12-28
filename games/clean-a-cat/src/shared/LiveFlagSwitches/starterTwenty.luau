--!strict
-- starterTwenty: (issue 4746, Derek 2026-12-27: "have a timer lets make ours 20 minutes ... only start the 15 min
-- after the group join is either X'd or finished") the Starter Pack is offered for 20 minutes of real time, once a
-- save, in place of 72 hours. The clock starts when the Join group offer is answered (its X, a join, or a member the
-- server found); before that the pack is nowhere. The time left shows as "19:35" on the offer and in its window,
-- counts on through a rejoin, and at zero the pack is gone from the screen and the Shop for good. A save with some of
-- its 72 hours left gets the 20 minutes in their place. Server and client; no new save field (save.asks and
-- starterEndsAt), no remote, no price. Read by StarterRules, StarterService, GroupAskService, StarterViewRules,
-- HUD/StarterAd and HUD/SideButtons.
return { default = "off" }
