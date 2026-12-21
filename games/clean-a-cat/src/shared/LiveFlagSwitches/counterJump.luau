--!strict
-- counterJump: (issue 3771, Derek 2026-12-21) players can jump onto and over the spa counter: the invisible barrier
-- boxes on the counter's pieces (CounterRules.isBarrier) stop blocking players, while the counter's body and top stay
-- solid; off puts the boxes back (CounterJumpService); server only, no remote, nothing saved; off by default
return { default = "off" }
