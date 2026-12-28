--!strict
-- SecondTakeRules: the big "Take the cat" arrow comes back once, for a new player's second customer (switch
-- secondTake, issue 4725; Derek 2026-12-27: make the steps new players stop at "more obvious", "cat 2 taken"). The
-- arrow over the very first cat (FirstTakeRules) is gone for good once that cat is taken, and the finger and the small
-- pointer with it, so nothing showed that the next cat is taken the same way.
-- It shows while a cat is the way on: the quest is done with a cat (QuestArrowRules.wantsCat), or the quest cannot be
-- done yet (coins short, no gift ready), and a wash is what a player does meanwhile. It stays away while the quest can
-- be done without a cat (Derek 2026-12-25, issue 4584: no arrow at a cat when the quest is a play gift).
-- The save remembers the second cat among the steps it has met (ShowHowRules.MET_REMOTE), so no save field is new.
-- Pure, so tests/specs/SecondTakeRules.spec.luau covers it; Controllers/FirstTakeController draws the arrow.
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local SecondTakeRules = {}

SecondTakeRules.FLAG = "secondTake"
SecondTakeRules.TASK = "takeTwo" -- the met step: the second customer's cat was taken
SecondTakeRules.FIRST = "takeCat" -- ShowHowRules.TASK_SAY's ids: the first cat was taken
SecondTakeRules.TUB = "tubCat" -- and put in the tub, so a cat put back and taken again is still the first
-- The quests a new player has until a second cat is washed (GuideRules.EARLY_LIST). An older save is past them.
SecondTakeRules.QUESTS = table.freeze({
	wash1 = true,
	hireJo = true,
	playGift = true,
	[ShampooGoalRules.BUY_STEP] = true,
	[ShampooGoalRules.STEP] = true,
	[ShampooGoalRules.USE_STEP] = true, -- (questTen)
}) :: { [string]: boolean }

type Met = { [string]: boolean }

-- Whether the save's next cat is its second. `saved`: the steps it has met, nil until it is read.
function SecondTakeRules.next(on: boolean, saved: Met?): boolean
	return on
		and saved ~= nil
		and saved[SecondTakeRules.FIRST] == true
		and saved[SecondTakeRules.TUB] == true
		and saved[SecondTakeRules.TASK] ~= true
end

-- Whether the arrow may come in the quest `id` at all.
function SecondTakeRules.early(id: string?): boolean
	return id ~= nil and SecondTakeRules.QUESTS[id] == true
end

-- Whether a cat is the way on in the quest `id`. `claim`: it is done and waits for Claim; `wants`: it is done with a
-- cat; `waits`: it cannot be done yet.
function SecondTakeRules.due(id: string?, claim: boolean, wants: boolean, waits: boolean): boolean
	return SecondTakeRules.early(id) and not claim and (wants or waits)
end

return table.freeze(SecondTakeRules)
