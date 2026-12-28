--!nocheck
-- boardtime (issue 4928): the update board says that CatPass season 2 started only once it has. The server stands
-- through the season's first second and its last one. The line must not be on the board before the first, must come
-- within seconds of it although the board is read only every ten minutes, and must go the same way at the end.
local Play = {
	issue = 4928,
	about = "the update board names CatPass season 2 from its start to its end, and never before",
	seconds = 7,
}

local NAME = "CatPass season 2"
local GRACE = 10 -- seconds the board may take after the moment: BoardService looks every 5

local function season()
	return shared("CatPassRules").season(2)
end

function Play.before()
	Server.boards() -- JSON that can be read back
end

local function named()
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
		if news.name == NAME then
			return true
		end
	end
	return false
end

-- from eleven minutes before `at`, past one plain read of the board, through `at`
local function through(at, before, after, what)
	UIShim.setDate(at - 660)
	task.wait(605) -- 55 s before the moment
	if named() ~= before then
		return fail(`the board is wrong before the {what}`)
	end
	task.wait(50) -- 5 s before it
	if named() ~= before then
		return fail(`the board changed before the {what}`)
	end
	task.wait(5 + GRACE)
	if named() ~= after then
		return fail(`the board did not follow the {what} within {GRACE} s`)
	end
	count(`board followed the {what}`)
end

function Play.run()
	through(season().startsAt, false, true, "season's start")
	through(season().endsAt, true, false, "season's end")
	atLeast("board followed the season's start", 1)
	atLeast("board followed the season's end", 1)
end

return Play
