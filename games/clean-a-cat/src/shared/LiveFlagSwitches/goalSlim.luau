--!strict
-- goalSlim (issue 2623, Derek 2026-12-09): a goal's Go (GuideController, the stuck pointer's Go too) draws a slim,
-- more see-through guide line (TrailLine.slimOf) and, with counterLine, points at the first cat on the counter with the
-- small arrow over it and no floor ring, instead of the wide line to the customer's feet. Read by Spa/FloorTrail and
-- Controllers/GuideController. Client only.
return { default = "off" }
