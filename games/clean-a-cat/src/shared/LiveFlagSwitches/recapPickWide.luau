--!strict
-- recapPickWide: (issue 3212, round 6 of the wash loop polish, docs/playtests/2026-12-15-wash-loop-timing-r6.md;
-- Derek 2026-12-15: "the fun part of the game is meant to be the most polished frictionless experience") three fixes.
-- recapPick's waiting cat faces also show on the wide recap card (more than four coin rows: every recap of a new
-- save), in a row inside its foot just left of Next cat, where no pill fits beside the card. A guide card that waits
-- for calm (calmCards: "Build an upgrade") also waits for the visit's first finished wash, so none opens at join.
-- "Bring the cat to the tub" shows as Suds's naming card closes instead of about 4 s later. First session change.
-- Client only: RecapPickWideRules, UI/Recap, BubbleController, RecapController. The faces need recapPick (and all it
-- needs) and recapCalm; the join hold needs calmCards; the tub guide needs sudsBubble. Off: nothing changes.
return { default = "off" }
