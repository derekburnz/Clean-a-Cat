--!strict
-- cardAfterClaim: (issue 4483, minutes one to three on live 118) Suds's "Build an upgrade" card and the other guide
-- cards wait while the first quest's Claim is untouched, so nothing else asks for the player first.
-- Rules: CardAfterClaimRules; BubbleController asks. Needs calmCards (on) and questTapClaim (on). Client only. First
-- session change.
return { default = "off" }
