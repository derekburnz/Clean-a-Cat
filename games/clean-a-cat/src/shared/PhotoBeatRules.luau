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
-- script nothing).
-- (switch cardSooner, issue 3901; Derek, 2026-12-22: "the score card should popup slightly faster after photo pops
-- up") The print takes at most SOONER_SECONDS, so the card comes 0.3 s sooner. Everything after the photo (the big
-- print going, the cat leaving, the wipe, the card) follows the print's end, so it all moves together.
-- (switch printBack, issue 3901; Derek, 2026-12-22: "the camera photo is supposed to print out back not top") The
-- upright print slides straight out of the camera's back, its face still to the player; the big print pops from there
-- too.
-- (switch photoMove, issue 5192; Derek, 2026-12-29: "sometime after camera shot the picture gets stuck there on screen
-- for a bit and lags") With cardSooner the print takes MOVE_SECONDS, and the big print grows and sways a little the
-- whole time it is up (BigPrint.alive), so it never stands still like a frozen screen. Pure; Effects/PhotoFx, ScrubController and SpaRules use it; a spec covers it.
local PhotoBeatRules = {}

PhotoBeatRules.FLAG = "photoBeat"
PhotoBeatRules.PRINT_SECONDS = 1.4 -- washFinal's was 0.84
PhotoBeatRules.SOONER_FLAG = "cardSooner"
PhotoBeatRules.SOONER_SECONDS = 1.1 -- between washFinal's 0.84, which read as over at once, and PRINT_SECONDS
PhotoBeatRules.MOVE_FLAG = "photoMove"
PhotoBeatRules.MOVE_SECONDS = 0.95 -- still over 0.84, which read as over at once
PhotoBeatRules.BACK_FLAG = "printBack"
PhotoBeatRules.BACK_OUT = 0.9 -- of the card's width ends out of the back; the rest stays in the slot
PhotoBeatRules.TUTORIAL_VISIT_SECONDS = 5
PhotoBeatRules.HINT_STAGE = "photo" -- the show-how hint's stage once the camera is tapped: no hint has it

-- The print's seconds: PRINT_SECONDS with the switch `on`, else `old`; with `sooner` (cardSooner) never over
-- SOONER_SECONDS, and with `move` (photoMove) as well never over MOVE_SECONDS.
function PhotoBeatRules.printSeconds(
	on: boolean,
	old: number,
	sooner: boolean?,
	move: boolean?
): number
	local print = if on then PhotoBeatRules.PRINT_SECONDS else old
	if not sooner then
		return print
	end
	return math.min(
		print,
		if move then PhotoBeatRules.MOVE_SECONDS else PhotoBeatRules.SOONER_SECONDS
	)
end

-- (printBack) Studs from the camera's back face to the middle of a print `wide` studs across, `share` (0 to 1) of the
-- way out. Below zero it is still inside the body, where it starts whole.
function PhotoBeatRules.backMiddle(wide: number, share: number): number
	return wide * (PhotoBeatRules.BACK_OUT * math.clamp(share, 0, 1) - 0.5)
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
