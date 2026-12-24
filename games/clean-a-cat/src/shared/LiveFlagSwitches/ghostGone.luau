--!strict
-- ghostGone (issue 4210; Derek, 2026-12-23: "the finished building blue outline z fights with other models and looks
-- buggy maybe just leage it out"): the see-through blue copy of a build that waits for its tap is never seen. It
-- stood on the same faces as the models around it (the counter under a counter upgrade, the tub under a Rinser) and
-- flickered. The copy itself stays, fully see-through, because the finish scene frames its camera and builder with
-- it. What still says a build is ready: the "Tap to finish" pill, the Build window's top bar and the builder.
-- Needs buildScene. Client only: Effects/BuildScene (tint). Off by default.
return { default = "off" }
