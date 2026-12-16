--!strict
-- passOpenFast (issue 3376; Derek 2026-12-16: "pass menu when first opening is a little laggy"): the CatPass window's
-- first open drew its 60 reward tiles up to five times in a burst (on show, on its layer's first size, and up to three
-- fill passes) and loaded the pictures then. With it on, redraws asked in one frame are drawn once, and the pictures
-- are fetched before the first open. Read by UI/CatPassWindow. Never changes what is shown.
return { default = "off" }
