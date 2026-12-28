--!nocheck
-- boardtime (issue 4928): the update board says that CatPass season 2 started only once it has. The server stands
-- through the season's first second and its last one. The line must not be on the board before the first, must come
-- within seconds of it although the board is read only every ten minutes, and must go the same way at the end. The
-- board's store fails over both moments: the line keeps its time, the team's own news stays, and once the store answers
-- again the board has what it holds within a minute.
local Play = {
	issue = 4928,
	about = "the update board names CatPass season 2 from its start to its end, and never before",
	seconds = 7,
}

local NAME = "CatPass season 2"
local OWN = "News from the store"
local LATER = "Newer from the store"
local GRACE = 10 -- seconds the board may take after the moment: BoardService looks every 5
local broken = false -- the board's store refuses every read

local function season()
	return shared("CatPassRules").season(2)
end

-- the team's own entry, dated so that it is the newest at any time
local function tell(name)
	Server.store("Board_v1").board = { news = { { icon = "Star", name = name, date = "2027-12-31" } } }
end

function Play.before()
	Server.boards() -- JSON that can be read back
	local methods = UIShim.world.internals.methods
	local getDataStore = methods.GetDataStore
	methods.GetDataStore = function(self, name, ...)
		local store = getDataStore(self, name, ...)
		if name ~= "Board_v1" then
			return store
		end
		local get = store.GetAsync
		store.GetAsync = function(...)
			if broken then
				error("502: the store is away")
			end
			return get(...)
		end
		return store
	end
	tell(OWN)
end

local function named(name)
	local BoardRules = shared("BoardRules")
	local text = game:GetService("ReplicatedStorage"):GetAttribute(BoardRules.ATTRIBUTE)
	if text == nil then
		return fail("the server put no board out")
	end
	local board = Server.decoded(text)
	if #board.news == 0 then
		return fail("the board is empty, so this play proves nothing")
	end
	for _, news in board.news do
		if news.name == name then
			return true
		end
	end
	return false
end

-- from eleven minutes before `at`, past one plain read of the board, through `at`
local function through(at, before, after, what)
	UIShim.setDate(at - 660)
	task.wait(605) -- 55 s before the moment
	if named(NAME) ~= before then
		return fail(`the board is wrong before the {what}`)
	end
	task.wait(50) -- 5 s before it
	if named(NAME) ~= before then
		return fail(`the board changed before the {what}`)
	end
	broken = true
	task.wait(5 + GRACE)
	if named(NAME) ~= after then
		return fail(`the board did not follow the {what} within {GRACE} s`)
	end
	if not named(OWN) then
		return fail("the store's own news went with a failed read")
	end
	-- the store answers again, with something new in it
	tell(LATER)
	broken = false
	task.wait(60)
	if not named(LATER) or named(NAME) ~= after then
		return fail("the board was not read again within a minute of a failed read")
	end
	tell(OWN)
	count(`board followed the {what}`)
end

function Play.run()
	through(season().startsAt, false, true, "season's start")
	through(season().endsAt, true, false, "season's end")
	atLeast("board followed the season's start", 1)
	atLeast("board followed the season's end", 1)
end

return Play
