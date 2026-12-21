--!strict
-- recapLoneLeft: (issue 3735; Derek 2026-12-21: "when the rows of breakdown of reward get soo many it centers the single
-- line instead which is odd keep them to their sides") on the wash recap card, where coin rows stand two to a line, a
-- lone last row keeps to its column on the left side under the rows above it instead of standing centred. First
-- session change (the first recap). Client only: RecapEvenRules, UI/Recap. Needs recapEven (and so recapTidy,
-- recapMiddle and recapCalm). Off: the lone row stays centred as recapEven draws it.
return { default = "off" }
