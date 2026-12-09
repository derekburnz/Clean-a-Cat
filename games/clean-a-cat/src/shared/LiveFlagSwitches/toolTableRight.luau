--!strict
-- toolTableRight: (issue 2599, Derek 2026-12-09: "table just a little too close to screen ... sit well on the right
-- side of the tub/cat in minigame and camera on left") the wash tool table stands on the screen right of the cat
-- beside the tub instead of near the camera, and the photo camera stands left of the tub; on a narrow screen the wash
-- shot slides right just enough to keep the table on it (Shared/BowTableRules.rightPan, Spa/BowTable, Spa/WashView,
-- Controllers/ScrubController.photoSpot). Client only; with bowTable (and pickTool for the tools).
return { default = "off" }
