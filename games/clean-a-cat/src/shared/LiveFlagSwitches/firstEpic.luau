--!strict
-- firstEpic: (issue 4732; Derek 2026-12-27: "make the first cat after spuds a scripted epic or better cat customer so
-- players get hyped and want to stay") a new save's first customer after Suds always brings the Epic cat Galaxy in
-- place of a common one, at the first customer's own easy dirt level, with the same steps as before (no dry, no
-- perfume), paid as an Epic. As it can be taken it glows and sparkles in the Epic lilac with the visitor's chime, then
-- sparkles softly until it is taken, and the big first arrow says "Take the Epic cat". Server SpaService, client
-- FirstEpicController, FirstTakeController and ScrubController, rules FirstEpicRules. A save that has served a
-- customer sees no change.
return { default = "off" }
