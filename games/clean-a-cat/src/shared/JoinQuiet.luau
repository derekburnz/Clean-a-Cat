--!strict
-- JoinQuiet: a save that is past its first session gets no first session pointer when it joins (switch joinQuiet,
-- issue 1871). Derek on dev, 2026-12-06: "lots of the old areas like picking up crates in store, or pointing to front
-- of store for first tutorial start still happen on join even tho those things don't exist or are not needed anymore".
--
-- Three things pointed at a step that is gone or long done:
--   1. The first-time finger (firstPointer) asks the save which tasks it has met. A save older than that switch has
--      met none on paper, so "Take the cat" pointed at the front of the spa for a player with a hundred washes. An
--      old save is given the tasks every finished wash has in it (MET).
--   2. The first session's own guide cards (FIRST_ONLY) could still show to an old save that never saw them.
--   3. "You got a crate!" trailed to the crate's old spot in the spa. With crateMenu on no crate stands there: the
--      crate is in the Pets window, so "Show me" opens that window and no trail is drawn (window).
-- Pure, so tests/specs/JoinQuiet.spec.luau covers it. MetService and BubbleService fill the save as it loads;
-- BubbleController opens the window. Nothing is paid or unlocked by any of it.
local JoinQuiet = {}

JoinQuiet.FLAG = "joinQuiet"

-- Whether a save was past its first session as it loaded: it has played `tutorialEnds` seconds or more and has
-- stars, which only a customer's finished wash gives.
function JoinQuiet.old(playSeconds: unknown, stars: unknown, tutorialEnds: number): boolean
	if type(playSeconds) ~= "number" or type(stars) ~= "number" then
		return false
	end
	if playSeconds ~= playSeconds or stars ~= stars then
		return false
	end
	return playSeconds >= tutorialEnds and stars > 0
end

-- The steps and tasks every finished customer wash has in it (ShowHowRules.STEP_ID and TASK_SAY ids). Not the bath,
-- the claws or the tip: an old save may never have had one.
JoinQuiet.MET =
	table.freeze({ "takeCat", "tubCat", "scrub", "brush", "bow", "photo" }) :: { string }

-- Marks MET in the save's met set `met`. True when the set changed.
function JoinQuiet.fillMet(met: { [string]: boolean }): boolean
	local changed = false
	for _, id in JoinQuiet.MET do
		if met[id] ~= true then
			met[id] = true
			changed = true
		end
	end
	return changed
end

-- Suds's guide cards that belong to the first session only (BubbleRules ids).
JoinQuiet.FIRST_ONLY = table.freeze({ "openSpa", "firstCustomer" }) :: { string }

-- Marks FIRST_ONLY as shown in the save's list `seen`. True when the list changed.
function JoinQuiet.fillSeen(seen: { [string]: boolean }): boolean
	local changed = false
	for _, id in JoinQuiet.FIRST_ONLY do
		if seen[id] ~= true then
			seen[id] = true
			changed = true
		end
	end
	return changed
end

JoinQuiet.CRATE_MENU_FLAG = "crateMenu" -- CrateViewRules.MENU_FLAG: a held crate is in the Pets window, not the spa

-- (switch noOldCrateArrow, issue 2492, Derek 2026-12-09: "random arrow briefly on join pointing to old crate
-- location") Every pointer to the held crate follows where it is now: with crateMenu on no crate stands in the spa,
-- so no floor arrow leads there (the guide card, the Next goal's Go and the stuck pointer open the Pets window
-- instead); with crateMenu off and crateCorner on the arrow leads to the side wall, where the crate is drawn.
JoinQuiet.ARROW_FLAG = "noOldCrateArrow"
JoinQuiet.CRATE_CORNER_FLAG = "crateCorner" -- CrateController's: the held crate waits at SpotCrateCorner
JoinQuiet.CRATE_WINDOW = "Pets" -- where a held crate is opened under crateMenu

-- The SpaLayout spot a pointer to the held crate leads to, or nil when no crate stands in the spa.
function JoinQuiet.crateSpot(isOn: (string) -> boolean): string?
	if not isOn(JoinQuiet.ARROW_FLAG) then
		return "Crate"
	end
	if isOn(JoinQuiet.CRATE_MENU_FLAG) then
		return nil
	end
	return if isOn(JoinQuiet.CRATE_CORNER_FLAG) then "SpotCrateCorner" else "Crate"
end

-- The window guide card `id`'s "Show me" opens in place of a floor trail to a spot where nothing stands, or nil.
function JoinQuiet.window(id: string, isOn: (string) -> boolean): string?
	if
		id == "crate"
		and (isOn(JoinQuiet.FLAG) or isOn(JoinQuiet.ARROW_FLAG))
		and isOn(JoinQuiet.CRATE_MENU_FLAG)
	then
		return JoinQuiet.CRATE_WINDOW
	end
	return nil
end

-- (noOldCrateArrow) The window a Next goal's Go opens for a step whose place is `spot` (GuideViewRules.go), given
-- the step's own `window`: a crate step's goes to the Pets window while no crate stands in the spa.
function JoinQuiet.goWindow(window: string?, spot: string, isOn: (string) -> boolean): string?
	if spot == "crate" and isOn(JoinQuiet.ARROW_FLAG) and isOn(JoinQuiet.CRATE_MENU_FLAG) then
		return JoinQuiet.CRATE_WINDOW
	end
	return window
end

return table.freeze(JoinQuiet)
