--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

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
			"shows the newest three on the board and twelve in the window, skipping unknown pictures",
			function()
				local news = {}
				for index = 1, 15 do
					table.insert(
						news,
						{
							icon = if index == 2 then "Mystery" else "Star",
							name = `U{index}`,
							date = string.format("2026-11-%02d", index),
						}
					)
				end
				local board = BoardRules.clean({ news = news })
				expect(#board.news).to.equal(BoardRules.WINDOW_MAX)
				local shown = BoardRules.shown(board.news, BoardRules.SHOWN_NEWS, known)
				expect(#shown).to.equal(3)
				expect(shown[1].name).to.equal("U15")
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
end
