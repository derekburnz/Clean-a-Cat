--!strict
-- ShowMeRules: a guide card's "Show me" always shows something (switch showMeRow, issue 1811; Sync-Agent's fresh save
-- run of 2026-12-05: the card "Buy the Bubble Soap ... Show me" was up for 6 s as a recap card closed, and a tap that
-- came as it went showed nothing: no window, no trail, no hand). With the switch on:
--
--   stay   a "Show me" card shown as a recap card closes stays up STAY_SECONDS instead of the 6 s the next cat waits
--          (the next cat still comes after those 6 s; the card no longer goes with it), so a child has time to read
--          it and tap
--   row    a card whose "Show me" opens the Build window (MenuRules.windowFor) also names the row it is about: the
--          window opens on that row's tab with the row first, ringed in gold with a hand on its button, for
--          MARK_SECONDS or until the row is pressed or the window closes
--
-- Nothing opens by itself: the window still opens only on the player's own tap of "Show me". First session, so off
-- by default (rule 16). Pure, so tests/specs/ShowMeRules.spec.luau covers it.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local ShowMeRules = {}

ShowMeRules.FLAG = "showMeRow"
ShowMeRules.STAY_SECONDS = 20 -- BubbleController's ASK_UP_SECONDS: as long as a card shown between washes stays
ShowMeRules.MARK_SECONDS = 15

type IsOn = (flag: string) -> boolean

export type Row = { kind: string, id: string } -- a BuildViewRules.Row's kind and id

-- How long a card shown as a recap card closes stays up: `base` (the old 6 s), or STAY_SECONDS for a "Show me" card
-- with the switch on. Never shorter than `base`.
function ShowMeRules.stay(isOn: IsOn, showMe: boolean, base: number): number
	if showMe and isOn(ShowMeRules.FLAG) then
		return math.max(base, ShowMeRules.STAY_SECONDS)
	end
	return base
end

-- The Build window row guide card `id` (a BubbleRules id) is about, or nil: the switch is off, or the card is not
-- about a row there.
function ShowMeRules.row(id: string, isOn: IsOn): Row?
	if not isOn(ShowMeRules.FLAG) then
		return nil
	elseif id == "newSoap" then
		return { kind = "tool", id = "BubbleSoap" }
	elseif id == "wetCat" then
		return { kind = "build", id = "Dryer" }
	elseif id == "build" then
		-- BubbleController's fact: with the tubs on the first build is the Second Tub
		return {
			kind = "build",
			id = if BuildRules.shown("SecondTub", isOn) then "SecondTub" else "BrushTable",
		}
	elseif id == "longBuild" then
		return { kind = "build", id = "VipRoom" }
	elseif id == "longBuildTub" then
		return { kind = "build", id = "ThirdTub" }
	end
	return nil
end

-- The key the Build window draws a row under ("<kind>_<id>").
function ShowMeRules.key(row: Row): string
	return `{row.kind}_{row.id}`
end

-- `rows` with the marked row first and the others in their order; `rows` itself when the marked row is not there.
function ShowMeRules.first<T>(rows: { T }, keyOf: (T) -> string, marked: string?): { T }
	if marked == nil then
		return rows
	end
	local out: { T } = {}
	local found = false
	for _, row in rows do
		if keyOf(row) == marked then
			table.insert(out, 1, row)
			found = true
		else
			table.insert(out, row)
		end
	end
	return if found then out else rows
end

return ShowMeRules
