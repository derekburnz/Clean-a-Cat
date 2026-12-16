--!strict
-- scrubFair: every honest rub of the scrub counts at a child's pace (issue 3145): the starter sponge reaches 1.15
-- times as far, a patch takes its pace's own rubbing (scrubGrit's 1.75 times dropped) but never less than 1.1 sweeps
-- of the sponge's whole reach, the rest pops off at 90 percent, and rubbing while the cat turns is kept for the next
-- rub. Numbers in shared/ScrubFairRules; read by client/Controllers/ScrubController. Client only; the server's
-- washTimeFloor still passes (0.5 s scrub floor). Touches the first session's wash.
return { default = "off" }
