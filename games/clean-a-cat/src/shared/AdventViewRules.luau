--!strict
-- AdventViewRules: what the advent card and its ways in show (UI/AdventCard, AdventController; issue 2337, after
-- Catch a Cat Cafe's advent card). Pure, so tests/specs/AdventViewRules.spec.luau covers it.
--
-- Offered: the calendar has a way in (the Daily window's tab, the Event Booth's button, the board on the square)
-- whenever both switches are on and the event has not ended, also before it starts. Before issue 2337 the ways in
-- waited for the start (AdventRules.running), so nobody could see the calendar until Saturday. Before the start
-- the card shows every door closed and says when it opens; no door can open (AdventRules.canOpen and the server
-- still need the event to be running).
--
-- The top line, one picture and a few words: when it opens, today's door ready, the next door's clock time, or all
-- done.
local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))

local AdventViewRules = {}

export type Kind = "soon" | "ready" | "next" | "done"
export type Line = { kind: Kind, icon: string, text: string }

-- Whether the calendar has a way in at `now`: both switches on and the event not over.
function AdventViewRules.offered(on: boolean, eventOn: boolean, now: number): boolean
	return on and eventOn and not ChristmasRules.ended(now)
end

-- Whether `now` is before the event's start (the card then says when it opens).
function AdventViewRules.early(now: number): boolean
	return now < ChristmasRules.START
end

-- The top line. `startText` is the start's day and clock time in the player's own clock ("Sat 10:00 AM") while the
-- event has not started; `today` the door to tap now; `nextText` the next door's clock time ("7:00 PM").
function AdventViewRules.headline(startText: string?, today: number?, nextText: string?): Line
	if startText then
		return { kind = "soon", icon = "Calendar", text = `Opens {startText}` }
	elseif today then
		return { kind = "ready", icon = "Gift", text = `Door {today} is ready!` }
	elseif nextText then
		return { kind = "next", icon = "Calendar", text = `Next door {nextText}` }
	end
	return { kind = "done", icon = "Star", text = "See you next Christmas!" }
end

-- The doors whose state changed from today to open between `before` and `after` (the card pops their tick).
function AdventViewRules.newlyOpened(
	before: { AdventRules.Door },
	after: { AdventRules.Door }
): { number }
	local was: { [number]: AdventRules.State } = {}
	for _, d in before do
		was[d.door] = d.state
	end
	local out: { number } = {}
	for _, d in after do
		local old = was[d.door]
		if d.state == "open" and old ~= nil and old ~= "open" then
			table.insert(out, d.door)
		end
	end
	return out
end

return table.freeze(AdventViewRules)
