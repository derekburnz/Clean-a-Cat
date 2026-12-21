--!strict
-- PhotoBeatRules (switch photoBeat, issue 3736; Derek on dev, 2026-12-21: "camera minigame is now instantly finishing
-- instead of showing the flash and picture before finishing" and "tutorial gets stuck on camera for a bit and arrow
-- pointing to camera should disappear after clicked instead of lagging"). A Studio check on e6fcb18 with dev's
-- switches timed it from the tap:
--   * the flash came at 0.16 s and the recap card covered the print at 1.08 s (washFinal's short lead, its 0.84 s
--     print, and the card asked for as the print ends), so the photo read as over at once;
--   * on Suds and the first customers a quick wash taps before the server's MIN_VISIT_SECONDS (15) from the cat's
--     arrival: the server held the pay, the tub stood empty and the show-how ring kept tapping the camera's spot for
--     up to 9 s, as that hint only goes when the stage changes, which waited on the pay.
-- With the switch on: the print takes PRINT_SECONDS, so the big print is on screen about 1.3 s before the card; the
-- show-how hint goes the moment the camera is tapped (ScrubController.snap); and the server's wait for a tutorial
-- customer or Suds is TUTORIAL_VISIT_SECONDS (those pay once, at a fixed small amount, so a short visit there gains a
-- script nothing). Pure; Effects/PhotoFx, ScrubController and SpaRules use it; a spec covers it.
local PhotoBeatRules = {}

PhotoBeatRules.FLAG = "photoBeat"
PhotoBeatRules.PRINT_SECONDS = 1.4 -- washFinal's was 0.84
PhotoBeatRules.TUTORIAL_VISIT_SECONDS = 5
PhotoBeatRules.HINT_STAGE = "photo" -- the show-how hint's stage once the camera is tapped: no hint has it

-- The print's seconds: PRINT_SECONDS with the switch `on`, else `old`.
function PhotoBeatRules.printSeconds(on: boolean, old: number): number
	return if on then PhotoBeatRules.PRINT_SECONDS else old
end

-- The shortest visit before the photo pays: `normal`, or TUTORIAL_VISIT_SECONDS for a `tutorial` cat (a new spa's
-- first customers, or Suds) with the switch `on`. Never longer than `normal`.
function PhotoBeatRules.minVisit(on: boolean, tutorial: boolean, normal: number): number
	if on and tutorial then
		return math.min(PhotoBeatRules.TUTORIAL_VISIT_SECONDS, normal)
	end
	return normal
end

return table.freeze(PhotoBeatRules)
