--!strict
-- recapEven: (issue 3501; Derek 2026-12-17: "the boxes sizes are not consistent and some are longer / miscentered")
-- on the wash recap card in the middle of the screen, where coin rows stand two to a line, every row box is the
-- same width: half the line, a lone last row too, centred under the others. Long words shrink to their room
-- (RecapTidyRules.fitRow) instead of taking width from the row beside them (RecapTidyRules.pairSplit); the pass row
-- says "4x Coins + Sponge". First session
-- change (the first recap). Client only: RecapEvenRules, UI/Recap. Needs recapTidy (and so recapMiddle and
-- recapCalm). Off: nothing changes.
return { default = "off" }
