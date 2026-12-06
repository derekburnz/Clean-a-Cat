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

-- The window guide card `id`'s "Show me" opens in place of a floor trail to a spot where nothing stands, or nil.
function JoinQuiet.window(id: string, isOn: (string) -> boolean): string?
	if id == "crate" and isOn(JoinQuiet.FLAG) and isOn(JoinQuiet.CRATE_MENU_FLAG) then
		return "Pets"
	end
	return nil
end

return table.freeze(JoinQuiet)
