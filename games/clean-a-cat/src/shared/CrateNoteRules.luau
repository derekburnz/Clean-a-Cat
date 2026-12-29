--!strict
-- CrateNoteRules (switch crateNotes, issue 5137): a crate the player gets is a small side note, not a big pop up.
-- CrateNoteController sees it by the held count going up, so every giver is covered (Main Quests, the Daily card, play
-- gifts, visitors, codes, the final scene, a buy) and none has to be named here. UI/CrateNote draws the notes.
-- The server's notice for the same crate then has nothing left to say (`sortOf`): one that only tells of the crate stays
-- away, and one that gives more with it (coins, a title) is the small card at the top, which stops nothing either.
-- Pure, so tests/specs/CrateNoteRules.spec.luau covers it.
local RareShoutRules = require(script.Parent:WaitForChild("RareShoutRules"))
local ToastRules = require(script.Parent:WaitForChild("ToastRules"))

local CrateNoteRules = {}

CrateNoteRules.FLAG = "crateNotes"
CrateNoteRules.BEAT = 0.6 -- seconds the screen is free first: crates of one step gather, and a gift's roll can claim its own
CrateNoteRules.HOLD = 3 -- seconds a note stays
CrateNoteRules.HOLD_SHORT = 1.8 -- while another waits for its place
CrateNoteRules.TOLD = 4 -- seconds after a note in which a notice of the same crate still counts as told
CrateNoteRules.MOST = 3 -- notes at once, fewer where the screen is short; the rest follow

export type Note = { kind: string, count: number }

-- `list` with `count` more of `kind`: one note a kind, in the order they came.
function CrateNoteRules.join(list: { Note }, kind: string, count: number)
	for _, note in list do
		if note.kind == kind then
			note.count += count
			return
		end
	end
	table.insert(list, { kind = kind, count = count })
end

-- `list` with up to `count` of `kind` taken out again (a gift's roll shows that crate itself); false when it has none.
function CrateNoteRules.take(list: { Note }, kind: string, count: number): boolean
	for index, note in list do
		if note.kind == kind then
			note.count -= count
			if note.count <= 0 then
				table.remove(list, index)
			end
			return true
		end
	end
	return false
end

-- "+1 Royal Crate", "+3 Bubble Crates".
function CrateNoteRules.text(count: number, name: string): string
	return `+{count} {name}{if count == 1 then "" else "s"}`
end

-- How many more crates a held count going from `before` to `now` is. The first count of a visit (`before` nil) is what
-- the save held.
function CrateNoteRules.more(before: unknown, now: unknown): number
	if type(before) ~= "number" or type(now) ~= "number" then
		return 0
	end
	return math.max(0, now - before)
end

-- words that give something besides the crate, so the notice still has something to say
local MORE = { "coins", "title", "minute", "welcome", ", ", " and ", " + " }
-- a prize out of a crate, or the bought pack with its whole list: not a crate that came
local NOT_GIVEN = { "from the ", "starter pack" }

-- What a notice says of a crate that came: "only" that, "more" than that, or nil for any other notice, which shows as
-- it always did.
function CrateNoteRules.sortOf(text: string, kind: ("info" | "warning")?): ("only" | "more")?
	local lower = string.lower(text)
	if
		string.find(lower, "crate", 1, true) == nil
		or RareShoutRules.isShout(text)
		or ToastRules.popOf(text, kind) == nil
	then
		return nil
	end
	for _, words in NOT_GIVEN do
		if string.find(lower, words, 1, true) ~= nil then
			return nil
		end
	end
	for _, words in MORE do
		if string.find(lower, words, 1, true) ~= nil then
			return "more"
		end
	end
	return "only"
end

export type Box = { left: number, top: number, right: number, bottom: number }

-- The top of a note column from `left` to `right`: `gap` under every box that shares it, from `top` down.
function CrateNoteRules.topUnder(
	boxes: { Box },
	left: number,
	right: number,
	top: number,
	gap: number
): number
	for _, box in boxes do
		if box.left < right and box.right > left then
			top = math.max(top, box.bottom + gap)
		end
	end
	return top
end

-- Where a column of notes `wide` px wide stands: its right edge and top. `from` is the free spot at the screen's edge. It
-- goes under what stands there; with no room for a note of `high` px above `foot` it goes left of all of that instead.
function CrateNoteRules.spot(
	boxes: { Box },
	from: { right: number, top: number },
	wide: number,
	high: number,
	foot: number,
	gap: number
): (number, number)
	local top = CrateNoteRules.topUnder(boxes, from.right - wide, from.right, from.top, gap)
	if top + high <= foot then
		return from.right, top
	end
	local right = from.right
	for _, box in boxes do
		right = math.min(right, box.left - gap)
	end
	return right, math.min(from.top, foot - high)
end

-- How many notes of `high` px fit between `top` and `bottom`: one at least, MOST at most.
function CrateNoteRules.rows(top: number, bottom: number, high: number): number
	return math.clamp(math.floor((bottom - top) / math.max(high, 1)), 1, CrateNoteRules.MOST)
end

return table.freeze(CrateNoteRules)
