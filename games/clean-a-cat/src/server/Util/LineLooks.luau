--!strict
-- LineLooks: which look (hat, scarf, tote) each customer waiting at the door wears, so a look stays with its
-- customer as the line moves (#206). Pure, so tests/specs/LineLooks.spec.luau covers it; FigureService keeps one Line
-- per player. A look number n is drawn as FigureService's LOOKS[n % #LOOKS + 1].
--
-- The serve and the pick are told explicitly (SpaService calls FigureService.served and .picked), never guessed from
-- the kinds: when every waiting cat is the same kind, a pick and a serve both look like "nothing changed".
--
-- (switch lineVariety, issue 3036; Derek 2026-12-13: "can see like 4 of the same customer in the shot fix that") With
-- `count` (how many townsfolk there are) a new customer takes the next look number whose townsfolk (n % count) nobody
-- in the line wears, nor the last RECENT customers who were served or taken (they still wait in the spa as owners).
-- When every townsfolk is in use it settles for one nobody in the line wears, and only then for the next number.
local LineLooks = {}

LineLooks.FLAG = "lineVariety"
LineLooks.RECENT = 4 -- the looks of the last customers served or taken, who may still be waiting as owners

export type Line = {
	kinds: { string }, -- the waiting cats, front first, as last seen
	looks: { number }, -- each customer's look number, parallel to kinds
	nextLook: number, -- the look number the next new customer gets
	recent: { number }?, -- (lineVariety) the looks of the last customers served or taken, oldest first
}

-- `recent` with `look` added at the end, the oldest dropped past RECENT. A new table.
local function pushed(recent: { number }?, look: number?): { number }
	local out = if recent then table.clone(recent) else {}
	if look ~= nil then
		table.insert(out, look)
	end
	while #out > LineLooks.RECENT do
		table.remove(out, 1)
	end
	return out
end

-- The first look number from `from` whose townsfolk (n % count) is not in `avoid`, or nil.
local function freeFrom(from: number, count: number, avoid: { [number]: boolean }): number?
	for step = 0, count - 1 do
		if not avoid[(from + step) % count] then
			return from + step
		end
	end
	return nil
end

-- (lineVariety) The look for a new customer from look number `from`, with `count` townsfolk, the looks the line keeps
-- (`kept`) and the recent ones. Pure.
function LineLooks.pick(from: number, count: number, kept: { number }, recent: { number }?): number
	if count < 1 then
		return from
	end
	local inLine: { [number]: boolean } = {}
	for _, look in kept do
		inLine[look % count] = true
	end
	local inSpa: { [number]: boolean } = table.clone(inLine)
	if recent then
		for _, look in recent do
			inSpa[look % count] = true
		end
	end
	return freeFrom(from, count, inSpa) or freeFrom(from, count, inLine) or from
end

-- The line for the newly sent `kinds`: customers already known keep their looks, matched from the front. Everyone
-- past the first difference is new and takes the next look numbers; with `count` (lineVariety) the next ones nobody in
-- the spa wears (LineLooks.pick). Always returns new tables.
function LineLooks.show(line: Line?, kinds: { string }, count: number?): Line
	local looks: { number } = {}
	local nextLook = if line then line.nextLook else 0
	if line then
		for index, kind in kinds do
			local look = line.looks[index]
			if line.kinds[index] ~= kind or look == nil then
				break
			end
			looks[index] = look
		end
	end
	local recent = if line then line.recent else nil
	for index = #looks + 1, #kinds do
		local look = if count then LineLooks.pick(nextLook, count, looks, recent) else nextLook
		looks[index] = look
		nextLook = look + 1
	end
	return { kinds = table.clone(kinds), looks = looks, nextLook = nextLook, recent = recent }
end

-- The front customer handed over their cat of `kind`: they and their look leave. Nil when the line as last seen
-- does not start with that cat (then the next `show` treats the line as new from the first difference).
function LineLooks.served(line: Line?, kind: string): Line?
	if line == nil or line.kinds[1] ~= kind then
		return nil
	end
	return {
		kinds = table.move(line.kinds, 2, #line.kinds, 1, {}),
		looks = table.move(line.looks, 2, #line.looks, 1, {}),
		nextLook = line.nextLook,
		recent = pushed(line.recent, line.looks[1]), -- they wait in the spa while their cat is washed
	}
end

-- (switch catBack) A customer who was served comes back with their cat of `kind` and their own `look`, at place
-- `index` of the line as shown (1 is the front; past the end is the end). Nil without a line.
function LineLooks.back(line: Line?, kind: string, look: number, index: number): Line?
	if line == nil or index ~= index then
		return nil
	end
	local kinds, looks = table.clone(line.kinds), table.clone(line.looks)
	local at = math.clamp(math.floor(index), 1, #kinds + 1)
	if #looks < at - 1 then
		return nil -- the looks are out of step with the cats: the next show starts them afresh
	end
	table.insert(kinds, at, kind)
	table.insert(looks, at, look)
	local recent = pushed(line.recent, nil)
	local was = table.find(recent, look)
	if was then
		table.remove(recent, was) -- back in the line, no longer waiting aside
	end
	return { kinds = kinds, looks = looks, nextLook = line.nextLook, recent = recent }
end

-- The customer at `index` was picked to go next: they move to the front with their look, the rest keep their order.
-- Nil when the index is not a place behind the front.
function LineLooks.picked(line: Line?, index: number): Line?
	if line == nil or index < 2 or index > #line.kinds or index ~= math.floor(index) then
		return nil
	end
	local kinds, looks = table.clone(line.kinds), table.clone(line.looks)
	local kind = table.remove(kinds, index) :: string
	table.insert(kinds, 1, kind)
	local look = table.remove(looks, index)
	if look ~= nil then
		table.insert(looks, 1, look)
	end
	return { kinds = kinds, looks = looks, nextLook = line.nextLook, recent = line.recent }
end

-- The customer at `index` left the line without being served (their heart bar ran out, switch heartBar): they and
-- their look go, the rest keep their order. Nil when there is nobody at that place.
function LineLooks.left(line: Line?, index: number): Line?
	if line == nil or index < 1 or index > #line.kinds or index ~= math.floor(index) then
		return nil
	end
	local kinds, looks = table.clone(line.kinds), table.clone(line.looks)
	table.remove(kinds, index)
	local gone: number? = nil
	if looks[index] ~= nil then
		gone = table.remove(looks, index)
	end
	-- a customer a helper took waits in the spa too (helperWait); one who walked off is soon gone, but kept the same
	return {
		kinds = kinds,
		looks = looks,
		nextLook = line.nextLook,
		recent = pushed(line.recent, gone),
	}
end

-- Where each customer of `looks` stood in the line as last drawn (`shown`, look numbers front first): their old place,
-- or 0 for a customer who was not there and walks in from the street. Nil `shown` (nothing drawn yet): all 0.
function LineLooks.cameFrom(shown: { number }?, looks: { number }): { number }
	local was: { [number]: number } = {}
	if shown then
		for index, look in shown do
			was[look] = index
		end
	end
	local from: { number } = {}
	for index, look in looks do
		from[index] = was[look] or 0
	end
	return from
end

return LineLooks
