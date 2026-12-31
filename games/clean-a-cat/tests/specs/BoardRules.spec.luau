--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadingTipRules = require(Shared:WaitForChild("LoadingTipRules"))

return function()
	local DAY = 24 * 3600
	local function known(icon: string): boolean
		return icon ~= "Mystery"
	end

	describe("BoardRules (issue 1767, switch streetBoard)", function()
		it("is off by default, and the next line too", function()
			for _, flag in { BoardRules.FLAG, BoardRules.NEXT_FLAG } do
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(table.find(LiveFlags.KEYS, flag) ~= nil).to.equal(true)
			end
		end)

		it("reads dates as days", function()
			expect(BoardRules.dayOf("1970-01-01")).to.equal(0)
			expect(BoardRules.dayOf("2026-01-01")).to.equal(1767225600)
			expect(BoardRules.dayOf("2026-12-08")).to.equal(1767225600 + 341 * DAY)
			expect(BoardRules.dayOf("2026-13-01")).to.equal(nil)
			expect(BoardRules.dayOf("soon")).to.equal(nil)
			expect(BoardRules.dateText("2026-12-08")).to.equal("12/8")
		end)

		it("keeps only good entries, newest news first, and never a name or id", function()
			local board = BoardRules.clean({
				news = {
					{ icon = "Star", name = "Older one", date = "2026-11-01" },
					{ icon = "Build", name = "Speedy Build Day", date = "2026-12-08" },
					{ icon = "rbxassetid://1", name = "Raw id", date = "2026-12-01" },
					{ icon = "Star", name = string.rep("x", 30), date = "2026-12-01" },
					{ icon = "Star", name = "No date" },
				},
				ideas = { { icon = "Paw", name = "Pet hotel", userId = 123, player = "someone" } },
			})
			expect(#board.news).to.equal(2)
			expect(board.news[1].name).to.equal("Speedy Build Day")
			expect(#board.ideas).to.equal(1)
			expect((board.ideas[1] :: any).userId).to.equal(nil)
			expect((board.ideas[1] :: any).player).to.equal(nil)
			expect(#BoardRules.clean("nope").news).to.equal(0)
		end)

		it(
			"shows the newest three on the board and WINDOW_MAX in the window, skipping unknown pictures",
			function()
				local news = {}
				for index = 1, BoardRules.WINDOW_MAX + 3 do
					table.insert(news, {
						icon = if index == 2 then "Mystery" else "Star",
						name = `U{index}`,
						date = string.format("2026-%02d-%02d", 1 + index // 28, 1 + index % 28),
					})
				end
				local board = BoardRules.clean({ news = news })
				expect(#board.news).to.equal(BoardRules.WINDOW_MAX)
				local shown = BoardRules.shown(board.news, BoardRules.SHOWN_NEWS, known)
				expect(#shown).to.equal(3)
				expect(shown[1].name).to.equal(`U{BoardRules.WINDOW_MAX + 3}`)
			end
		)

		it(
			"tags news new for seven days and says the next update's weekday until its day passes",
			function()
				local day = BoardRules.dayOf("2026-12-08") :: number
				expect(BoardRules.isNew("2026-12-08", day + 3600)).to.equal(true)
				expect(BoardRules.isNew("2026-12-08", day + 7 * DAY)).to.equal(false)
				local nextUp: BoardRules.Next = { date = "2026-12-12", icon = "Star" }
				expect(BoardRules.nextLine(nextUp, day)).to.equal("New on Sat")
				expect(BoardRules.nextLine(nextUp, day + 5 * DAY)).to.equal(nil)
				expect(BoardRules.nextLine(nil, day)).to.equal(nil)
			end
		)
	end)
	describe("BoardRules.withUpdates (issue 2605, switch boardUpdates)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BoardRules.UPDATES_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BoardRules.UPDATES_FLAG) ~= nil).to.equal(true)
		end)

		it(
			"adds the repo's updates whose switch is on, the DataStore's own entry winning a name",
			function()
				local raw = {
					news = { { icon = "Star", name = "Same name", date = "2026-12-01" } },
					ideas = { { icon = "Paw", name = "Pet hotel" } },
				}
				local updates: { unknown } = {
					{ icon = "Gift", name = "Shown", date = "2026-12-09" },
					{ icon = "Gift", name = "Switch off", date = "2026-12-09", flag = "offOne" },
					{ icon = "Gift", name = "Switch on", date = "2026-12-09", flag = "onOne" },
					{ icon = "Build", name = "Same name", date = "2026-12-09" },
					"not a table",
				}
				local board = BoardRules.clean(
					BoardRules.withUpdates(raw, updates, function(flag: string): boolean
						return flag == "onOne"
					end)
				)
				expect(#board.news).to.equal(3)
				expect(board.news[1].name).to.equal("Shown")
				expect(board.news[2].name).to.equal("Switch on")
				expect(board.news[3].icon).to.equal("Star")
				expect(#board.ideas).to.equal(1)
				expect(#BoardRules.clean(BoardRules.withUpdates(nil, updates, function()
					return false
				end)).news).to.equal(2)
			end
		)

		it("shows a timed update from its start until its end, never early (issue 4928)", function()
			local update = {
				icon = "Star",
				name = "Timed",
				date = "2027-01-06",
				startsAt = 1000,
				endsAt = 2000,
			}
			local function shows(now: number?): boolean
				local value = BoardRules.withUpdates(nil, { update }, function()
					return true
				end, now)
				return #BoardRules.clean(value).news == 1
			end
			expect(shows(999)).to.equal(false)
			expect(shows(1000)).to.equal(true)
			expect(shows(1999)).to.equal(true)
			expect(shows(2000)).to.equal(false)
			expect(shows(nil)).to.equal(false) -- no clock: hidden, never early
			expect(BoardRules.inTime({ startsAt = "soon" }, 5000)).to.equal(false)
			expect(BoardRules.inTime({}, nil)).to.equal(true)
			expect(BoardRules.nextChange({ update, "junk" }, 0)).to.equal(1000)
			expect(BoardRules.nextChange({ update }, 1000)).to.equal(2000)
			expect(BoardRules.nextChange({ update }, 2000)).to.equal(nil)
		end)

		it("says CatPass season 2 started from its first second, and nothing before", function()
			local season = CatPassRules.season(2) :: CatPassRules.Season
			local folder = Shared:FindFirstChild(BoardRules.UPDATES_FOLDER) :: Instance
			local all: { unknown } = {}
			for _, file in folder:GetChildren() do
				local update: unknown = (require :: any)(file)
				table.insert(all, update)
			end
			local function on(): boolean
				return true
			end
			local function told(now: number): (boolean, boolean)
				local board, loading = false, false
				for _, news in BoardRules.withUpdates(nil, all, on, now).news do
					local words = `{news.name} {news.line} {news.more}`
					if string.find(words, "season 2") or string.find(words, "Starry") then
						board = true
					end
				end
				for _, item in LoadingTipRules.items(all, on, on, now) do
					loading = loading or string.find(item.say, "season 2") ~= nil
				end
				return board, loading
			end
			for _, case in
				{
					{ at = season.startsAt - 1, told = false },
					{ at = season.startsAt, told = true },
					{ at = season.endsAt - 1, told = true },
					{ at = season.endsAt, told = false },
				}
			do
				local board, loading = told(case.at)
				expect(board).to.equal(case.told)
				-- the loading screen names only the newest updates, so later news may push it out: never early is the rule
				if not case.told or case.at == season.startsAt then
					expect(loading).to.equal(case.told)
				end
			end
		end)

		it(
			"every BoardUpdates file is a good update with a real switch and its date in its name",
			function()
				local folder = Shared:FindFirstChild(BoardRules.UPDATES_FOLDER)
				expect(folder ~= nil).to.equal(true)
				local files = (folder :: Instance):GetChildren()
				expect(#files > 0).to.equal(true)
				for _, file in files do
					local update: any = (require :: any)(file)
					local board = BoardRules.clean({ news = { update } })
					expect(#board.news).to.equal(1)
					expect(string.sub(file.Name, 1, 11)).to.equal(update.date .. "-")
					if update.flag ~= nil then
						expect(table.find(LiveFlags.KEYS, update.flag) ~= nil).to.equal(true)
					end
				end
			end
		)

		-- 2026-12-28 had fifteen updates; with twelve kept, "Winter event is over" was never shown
		it("a day of fifteen updates pushes none of its own off the window (issue 5191)", function()
			local news = {}
			for index = 1, 15 do
				table.insert(news, { icon = "Star", name = `U{index}`, date = "2026-12-28" })
			end
			local board = BoardRules.clean({ news = news })
			expect(#board.news).to.equal(15)
			expect(board.news[15].name).to.equal("U15")
		end)

		it("an event stands over the other news of its day (issue 5382)", function()
			local board = BoardRules.clean({
				news = {
					{ icon = "Gift", name = "Fix", date = "2026-12-30" },
					{ icon = "Paw", name = "Event", date = "2026-12-30", last = "2027-01-05" },
					{ icon = "Star", name = "Later", date = "2026-12-31" },
				},
			})
			expect(board.news[1].name).to.equal("Later")
			expect(board.news[2].name).to.equal("Event")
			expect(board.news[3].name).to.equal("Fix")
		end)

		it(
			"small fixes past SMALL_MAX go, the oldest first, and push no headline off (issue 5191)",
			function()
				local news: { any } = { { icon = "Star", name = "Headline", date = "2026-12-27" } }
				for index = 1, BoardRules.WINDOW_MAX + 4 do
					table.insert(
						news,
						{ icon = "Paw", name = `Fix {index}`, date = "2026-12-28", small = true }
					)
				end
				local board = BoardRules.clean({ news = news })
				expect(#board.news).to.equal(BoardRules.SMALL_MAX + 1)
				expect(board.news[1].name).to.equal("Fix 1")
				expect(board.news[#board.news].name).to.equal("Headline")
			end
		)

		it(
			"walkedAway closes a Look window only past LEAVE_REACH (boardLeave, issue 3569)",
			function()
				expect(BoardRules.LEAVE_REACH > BoardRules.PROMPT_REACH).to.equal(true)
				expect(BoardRules.walkedAway(nil)).to.equal(false)
				expect(BoardRules.walkedAway(BoardRules.PROMPT_REACH)).to.equal(false)
				expect(BoardRules.walkedAway(BoardRules.LEAVE_REACH)).to.equal(false)
				expect(BoardRules.walkedAway(BoardRules.LEAVE_REACH + 0.1)).to.equal(true)
			end
		)
	end)
end
