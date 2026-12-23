--!strict
-- JoinTimeRules (switch joinFast, issue 3997; Derek 2026-12-22: "gotta make the loading screen faster somehow it takes
-- forever", "ui menus take like 20 seconds to start popping up on load"): the words of the one output line that says
-- how long each step of a join took on this device, so a slow join is read off the console (F9) and not guessed at.
-- UI/JoinTimes takes the times; every one is seconds from the client's start, which is after Roblox's own loading
-- screen has fetched the game. Nothing is sent or saved. Pure, so tests/specs/JoinTimeRules.spec.luau covers it.
local JoinTimeRules = {}

JoinTimeRules.FLAG = "joinFast"
-- The steps, in the order a join passes them.
JoinTimeRules.STEPS =
	table.freeze({ "switches", "save", "pictures", "screen", "buttons" }) :: { string }
JoinTimeRules.SAY = table.freeze({
	switches = "switches read",
	save = "save in",
	pictures = "HUD pictures in",
	screen = "loading screen gone",
	buttons = "menu buttons shown",
}) :: { [string]: string }
JoinTimeRules.GIVE_UP = 60 -- seconds from the client's start: the line is written then, naming what is still missing
JoinTimeRules.POLL = 0.1 -- seconds between two looks

-- Whether every step has its time.
function JoinTimeRules.complete(marks: { [string]: number }): boolean
	for _, step in JoinTimeRules.STEPS do
		if marks[step] == nil then
			return false
		end
	end
	return true
end

-- Whether the line is written now: every step is in, or GIVE_UP seconds have passed.
function JoinTimeRules.finished(marks: { [string]: number }, elapsed: number): boolean
	return JoinTimeRules.complete(marks) or elapsed >= JoinTimeRules.GIVE_UP
end

-- The line: each step with its seconds to one decimal, a missing one as "not yet".
function JoinTimeRules.line(marks: { [string]: number }): string
	local parts: { string } = {}
	for _, step in JoinTimeRules.STEPS do
		local at = marks[step]
		if at ~= nil and at == at then
			table.insert(
				parts,
				string.format("%s %.1f s", JoinTimeRules.SAY[step], math.max(at, 0))
			)
		else
			table.insert(parts, `{JoinTimeRules.SAY[step]} not yet`)
		end
	end
	return "JoinTimes: " .. table.concat(parts, ", ") .. " (from the client's start)"
end

return table.freeze(JoinTimeRules)
