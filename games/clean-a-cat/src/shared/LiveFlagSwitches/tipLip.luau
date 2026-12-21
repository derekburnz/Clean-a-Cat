--!strict
-- tipLip (issue 3742): the tutorial tip pill's ink lip ("Open the box") is the pill's own ink back, grown round it by
-- AutomaticSize, not a frame sized from the pill's AbsoluteSize, which drew far too big on a phone. Read by
-- client/UI/HUD/TipLine.luau. Client only, no remote or save. First session, so off by default.
return { default = "off" }
