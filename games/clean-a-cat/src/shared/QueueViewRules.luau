--!strict
-- QueueViewRules: the waiting customers' cats as the recap card shows them (RecapPickRules, UI/Recap). Pure functions
-- over what the client already has: the line the server sends (CustomerQueue, front first) and the player's Cat Index
-- stamps. The server owns the line and the picks (SpaService, SpaRules.pickNext); nothing here decides anything.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local DirtRules = require(script.Parent:WaitForChild("DirtRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))

local QueueViewRules = {}

export type Card = {
	place: number, -- 1 is the front of the line (next out); the server's RequestPickCustomer takes 2..QUEUE_SIZE
	cat: string,
	rarity: string,
	isNew: boolean, -- never washed: not in the Cat Index yet
	dirt: number?, -- 1 to 4 while the dirt levels are on (DirtRules); nil while they are off
}

-- The line as the server sent it, kept only if it is a list of real cats no longer than the line can be.
function QueueViewRules.clean(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "table" then
		return out
	end
	for index = 1, SpaRules.MAX_QUEUE do -- the bench grows to MAX_QUEUE with benchGrow; the server sends its own length
		local kind = (raw :: { [number]: unknown })[index]
		if type(kind) ~= "string" or CatRules.rarityOf(kind) == nil then
			break
		end
		table.insert(out, kind)
	end
	return out
end

-- Each waiting cat's dirt level, as the server sent it beside the line (switch dirtLevels), place by place; a place
-- without a level 1 to 4 is left out.
function QueueViewRules.cleanDirt(raw: unknown): { [number]: number }
	local out: { [number]: number } = {}
	if type(raw) ~= "table" then
		return out
	end
	for place = 1, SpaRules.MAX_QUEUE do
		local level = DirtRules.clean((raw :: { [number]: unknown })[place])
		if level then
			out[place] = level
		end
	end
	return out
end

-- One card per customer in `line` (front first). `dirt` is each place's dirt level (cleanDirt) while the dirt levels
-- are on.
function QueueViewRules.cards(
	line: { string },
	entries: { [string]: IndexRules.Entry },
	dirt: { [number]: number }?
): { Card }
	local out: { Card } = {}
	for place, cat in line do
		local entry: IndexRules.Entry? = entries[cat]
		table.insert(out, {
			place = place,
			cat = cat,
			rarity = CatRules.rarityOf(cat) or "Common",
			isNew = not (entry ~= nil and entry.washed),
			dirt = if dirt then dirt[place] else nil,
		})
	end
	return out
end

-- Whether the cat at `place` can be picked: never the front (it is already next), and only while the
-- server would take the pick (the queuePick switch on and a customer already served). `size` is the bench's places
-- (SpaRules.benchSize; QUEUE_SIZE when nil).
function QueueViewRules.canPick(
	place: number,
	pickOn: boolean,
	served: boolean,
	size: number?
): boolean
	return pickOn and served and place >= 2 and place <= (size or SpaRules.QUEUE_SIZE)
end

return table.freeze(QueueViewRules)
