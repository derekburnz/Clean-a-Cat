--!strict
-- GoalCardRules (switch goalCardFill, issue 3335; Derek 2026-12-16: "make the goal card better its a little ugly right
-- now and certain goals don't take up enough of the box and hard to tell what to do also make sure whatever you do
-- for this it works across all devices well"). The Next goal card (UI/HUD/QuestTracker, drawn by UI/HUD/GoalCard)
-- gets a big picture of the goal in a tile, the goal's words large beside it, and a foot that is always full: a
-- progress bar on every goal (empty for a goal done in one go, so the card never has a bare corner), the count, and a
-- small Go at its end. A finished goal's bar is full and green. Mockup: assets/clean-a-cat/ui/screens/goal-card.html.
--
-- The whole card is the tap (goalTapAll), so the small Go needs no 44 px of its own: the look stands on that switch.
-- Pure, so tests/specs/GoalCardRules.spec.luau covers it.
local GoalCardRules = {}

GoalCardRules.FLAG = "goalCardFill"
GoalCardRules.NEEDS = "goalTapAll" -- QuestTracker.TAP_ALL_FLAG

-- Design px (the card is QuestTracker's 256 wide with 10 at each side).
GoalCardRules.TILE = 52 -- the picture's tile
GoalCardRules.PICTURE = 46 -- the picture inside it
GoalCardRules.GAP = 8 -- tile to words
GoalCardRules.WORDS = 22 -- the goal's words
GoalCardRules.FOOT = 28 -- the bar, count and button line
GoalCardRules.BAR = 14 -- the bar's height
GoalCardRules.BAR_LEAST = 24 -- a bar narrower than this is left out (a long count keeps its room)
GoalCardRules.GO = 64 -- the Go pill's width
GoalCardRules.CLAIM = 88 -- the Claim pill's width
GoalCardRules.CLAIM_PICTURE = 20 -- (questTapClaim, issue 4297) the coin on the Claim pill
GoalCardRules.CLAIM_PICTURED = 108 -- the Claim pill's width with that coin
GoalCardRules.CLAIM_LEFT, GoalCardRules.CLAIM_RIGHT = 10, 14 -- the coin's and the word's room at the pill's round ends
GoalCardRules.PAD_KEY = 24 -- (padClaim, issue 4379) the controller button's picture on the Claim pill, in the coin's place
GoalCardRules.PIECE_GAP = 6 -- between the foot's pieces

function GoalCardRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(GoalCardRules.FLAG) and isOn(GoalCardRules.NEEDS)
end

-- How full the bar is, 0 to 1: a goal's `progress` words ("2 / 5", nil for a goal done in one go) and whether it is
-- done and waiting (`ready`).
function GoalCardRules.fill(progress: string?, ready: boolean?): number
	if ready == true then
		return 1
	end
	if progress == nil then
		return 0
	end
	local done, goal = string.match(progress, "^(%d+) / (%d+)$")
	local d, g = tonumber(done), tonumber(goal)
	if d == nil or g == nil or g <= 0 then
		return 0
	end
	return math.clamp(d / g, 0, 1)
end

-- The foot's button: "go", "claim", or nil for none (a goal the server pays by itself, or no Go switch).
-- Its width in design px, 0 for none; `pictured` (questTapClaim) is a Claim with a coin on it.
function GoalCardRules.button(kind: string?, pictured: boolean?): number
	if kind == "claim" then
		return if pictured then GoalCardRules.CLAIM_PICTURED else GoalCardRules.CLAIM
	elseif kind == "go" then
		return GoalCardRules.GO
	end
	return 0
end

-- The width a Claim pill with its coin needs for a word `word` design px wide; `picture` is the width of another
-- picture in the coin's place (padClaim).
function GoalCardRules.claimWide(word: number, picture: number?): number
	return GoalCardRules.CLAIM_LEFT
		+ (picture or GoalCardRules.CLAIM_PICTURE)
		+ GoalCardRules.PIECE_GAP
		+ word
		+ GoalCardRules.CLAIM_RIGHT
end

-- (switch questBar, issue 4760; Derek 2026-12-27: "with a progress bar and consistent sizing (so remove some text if
-- needed pre step)") The Main Quest card has one size at every step: the words get a box two rows high whatever they
-- say, and under the picture and words runs one bar with a part for each quest on the list, full for the ones that are
-- done. The step's own count ("1/2") stands beside its words. Only for a list short enough to count at a look: the
-- old lists of 24 to 28 keep the card they had.
GoalCardRules.BAR_FLAG = "questBar"
GoalCardRules.GREEN_FLAG = "questBarGreen" -- (issue 5044) done parts green, the one in progress yellow
GoalCardRules.MOST_PARTS = 12
GoalCardRules.STEPS_BAR = 16 -- design px: the bar's height with its ink rim
GoalCardRules.STEPS_RIM = 2 -- the rim, and the line between two parts
GoalCardRules.STEPS_GAP = 4 -- between the words and the bar's line
GoalCardRules.STEPS_CLAIM = 126 -- the Claim pill's room: its word is a fifth wider on a phone and in Roblox's own letters
GoalCardRules.STEPS_SIDE = 11 -- between the bar and the pill's outline beside it
local LINE = 1.22 -- a row of words over its text size

-- `now` is the quest still to do on the card, nil once it is done.
export type Steps = { done: number, total: number, now: number? }

-- How many of the list's quests are done on the card of quest `place` of `total` (`ready`: that one is done too), or
-- nil when the card has no such bar.
function GoalCardRules.steps(
	place: number?,
	total: number?,
	ready: boolean?,
	isOn: (flag: string) -> boolean
): Steps?
	if place == nil or total == nil or total < 1 or total > GoalCardRules.MOST_PARTS then
		return nil
	end
	if not (GoalCardRules.on(isOn) and isOn(GoalCardRules.BAR_FLAG)) then
		return nil
	end
	return {
		done = math.clamp(if ready then place else place - 1, 0, total),
		total = total,
		now = if ready then nil else place,
	}
end

-- What part `index` of the bar shows: "done", "now" for the quest on the card, or "left".
function GoalCardRules.part(steps: Steps, index: number): string
	if index <= steps.done then
		return "done"
	end
	return if index == steps.now then "now" else "left"
end

-- The height of the picture and words, in design px: two rows of words as they draw on this screen (`floor` is the text
-- floor in screen px, `scale` the card's drawn scale), never under the tile. The step's words are not asked.
function GoalCardRules.stepsBody(floor: number, scale: number): number
	local drawn = math.max(GoalCardRules.WORDS, floor / math.max(scale, 0.01))
	return math.max(GoalCardRules.TILE, math.ceil(2 * LINE * drawn))
end

-- The room at the right end of the bar's line: the same at every step, so the bar keeps its length. `pays` is whether
-- a done quest pays by itself; without that a Claim comes up there.
function GoalCardRules.stepsButton(pays: boolean): number
	return if pays then GoalCardRules.GO else GoalCardRules.STEPS_CLAIM
end

-- "1 / 2" as it stands beside the words: "1/2".
function GoalCardRules.count(progress: string?): string
	return if progress then (string.gsub(progress, " ", "")) else ""
end

-- The bar's width in design px in a foot `room` wide beside a count `count` wide (0 for none) and a button `button`
-- wide (0 for none); 0 when what is left is under BAR_LEAST.
function GoalCardRules.bar(room: number, count: number, button: number): number
	local left = room
	if count > 0 then
		left -= count + GoalCardRules.PIECE_GAP
	end
	if button > 0 then
		left -= button + GoalCardRules.PIECE_GAP
	end
	return if left >= GoalCardRules.BAR_LEAST then math.floor(left) else 0
end

return table.freeze(GoalCardRules)
