--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardReadViewRules = require(Shared:WaitForChild("BoardReadViewRules"))
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	local NOW = (BoardRules.dayOf("2026-12-16") :: number) + 3600
	local function known(icon: string): boolean
		return icon ~= "Mystery"
	end
	local function board(news: { any }, ideas: { any }?): BoardRules.Board
		return BoardRules.clean({ news = news, ideas = ideas })
	end

	describe("BoardReadViewRules (issue 3315, switch boardRead)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BoardReadViewRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BoardReadViewRules.FLAG) ~= nil).to.equal(true)
		end)

		it("writes a date in words", function()
			expect(BoardReadViewRules.dateWords("2026-12-15")).to.equal("Dec 15")
			expect(BoardReadViewRules.dateWords("2027-01-04")).to.equal("Jan 4")
			expect(BoardReadViewRules.dateWords("soon")).to.equal("")
		end)

		it("keeps the extra fields through clean and drops a bad one, not the entry", function()
			local cleaned = board({
				{
					icon = "Paw",
					name = "A",
					date = "2026-12-15",
					line = "One sentence.",
					more = string.rep("x", BoardRules.MORE_MAX + 1),
					pics = { "Star", "rbxassetid://1", "Heart", "Gift", "Paw", "Bell" },
					small = true,
					last = "not a day",
				},
			})
			local news = cleaned.news[1]
			expect(news.line).to.equal("One sentence.")
			expect(news.more).to.equal(nil)
			expect(#(news.pics :: { string })).to.equal(BoardRules.PICS_MAX)
			expect(news.small).to.equal(true)
			expect(news.last).to.equal(nil)
		end)

		it("shows three rows: no small fix while a bigger update can fill the row", function()
			local face = BoardReadViewRules.face(
				board({
					{ icon = "Paw", name = "Fix 1", date = "2026-12-15", small = true },
					{ icon = "Paw", name = "Fix 2", date = "2026-12-15", small = true },
					{ icon = "Paw", name = "Old fix", date = "2026-12-01", small = true },
					{ icon = "Star", name = "Big 1", date = "2026-12-15", line = "It does this." },
					{ icon = "Star", name = "Big 2", date = "2026-12-14" },
					{ icon = "Mystery", name = "Unknown", date = "2026-12-14" },
					{ icon = "Star", name = "Big 3", date = "2026-12-13" },
					{ icon = "Star", name = "Big 4", date = "2026-12-12" },
				}),
				NOW,
				known,
				nil
			)
			expect(#face.rows).to.equal(3)
			expect(face.rows[1].name).to.equal("Big 1")
			expect(face.rows[1].line).to.equal("It does this.")
			expect(face.rows[1].date).to.equal("Dec 15")
			expect(face.rows[1].fresh).to.equal(true)
			expect(face.rows[2].fresh).to.equal(false)
			expect(face.rows[3].name).to.equal("Big 3")
			-- the old fix is over a week old and is not counted
			expect(face.foot).to.equal("Plus 2 small fixes this week. Look to read them.")
		end)

		it(
			"keeps a running event in its place by date with its known pictures, until its last day",
			function()
				local news = {
					{
						icon = "Calendar",
						name = "Event",
						date = "2026-12-14",
						last = "2026-12-16",
						pics = { "Gift", "Mystery", "Bell" },
					},
					{ icon = "Star", name = "Big 1", date = "2026-12-15" },
					{ icon = "Star", name = "Big 2", date = "2026-12-13" },
					{ icon = "Star", name = "Big 3", date = "2026-12-12" },
				}
				local face = BoardReadViewRules.face(board(news), NOW, known, nil)
				expect(#face.rows).to.equal(3)
				expect(face.rows[1].name).to.equal("Big 1")
				expect(face.rows[1].fresh).to.equal(true)
				expect(face.rows[2].name).to.equal("Event")
				expect(face.rows[2].event).to.equal(true)
				expect(face.rows[2].fresh).to.equal(false)
				expect(#face.rows[2].pics).to.equal(2)
				expect(face.rows[3].name).to.equal("Big 2")
				expect(face.foot).to.equal("Look to read the older news.")
				local later = BoardReadViewRules.face(board(news), NOW + 24 * 3600, known, nil)
				expect(later.rows[2].name).to.equal("Event")
				expect(later.rows[2].event).to.equal(false)
			end
		)

		it("leaves an old running event off the face when three updates are newer", function()
			local face = BoardReadViewRules.face(
				board({
					{ icon = "Calendar", name = "Event", date = "2026-12-08", last = "2026-12-24" },
					{ icon = "Star", name = "Big 1", date = "2026-12-15" },
					{ icon = "Star", name = "Big 2", date = "2026-12-14" },
					{ icon = "Star", name = "Big 3", date = "2026-12-13" },
				}),
				NOW,
				known,
				nil
			)
			for index, name in { "Big 1", "Big 2", "Big 3" } do
				expect(face.rows[index].name).to.equal(name)
			end
		end)

		it("keeps an event past the newest WINDOW_MAX", function()
			local news: { any } =
				{ { icon = "Calendar", name = "Event", date = "2026-12-01", last = "2026-12-24" } }
			for index = 1, BoardRules.WINDOW_MAX + 2 do
				table.insert(news, { icon = "Star", name = `Update {index}`, date = "2026-12-10" })
			end
			local cleaned = board(news)
			expect(#cleaned.news).to.equal(BoardRules.WINDOW_MAX)
			local main = BoardReadViewRules.window(cleaned, NOW, known).main
			expect(main[#main].name).to.equal("Event")
		end)

		it("fills empty rows with small fixes and words the foot", function()
			local face = BoardReadViewRules.face(
				board({
					{ icon = "Paw", name = "Fix 1", date = "2026-12-15", small = true },
					{ icon = "Paw", name = "Fix 2", date = "2026-12-15", small = true },
					{ icon = "Star", name = "Big 1", date = "2026-12-10" },
				}, { { icon = "Paw", name = "Pet hotel" } }),
				NOW,
				known,
				nil
			)
			expect(#face.rows).to.equal(3)
			expect(face.rows[1].name).to.equal("Fix 1")
			expect(face.rows[1].fresh).to.equal(true)
			expect(face.rows[2].name).to.equal("Fix 2")
			expect(face.rows[3].name).to.equal("Big 1")
			expect(face.foot).to.equal("Thank you for your ideas! Look to see them.")
			local one = BoardReadViewRules.face(
				board({
					{ icon = "Star", name = "Big 1", date = "2026-12-15" },
					{ icon = "Star", name = "Big 2", date = "2026-12-15" },
					{ icon = "Star", name = "Big 3", date = "2026-12-15" },
					{ icon = "Paw", name = "Fix 1", date = "2026-12-15", small = true },
				}),
				NOW,
				known,
				nil
			)
			expect(one.foot).to.equal("Plus 1 small fix this week. Look to read it.")
			expect(BoardReadViewRules.face(board({}), NOW, known, "New on Sat").foot).to.equal(
				"New on Sat."
			)
			expect(BoardReadViewRules.face(board({}), NOW, known, nil).foot).to.equal(nil)
		end)

		it(
			"lists everything in the window, the longer words falling back to the sentence",
			function()
				local window = BoardReadViewRules.window(
					board({
						{
							icon = "Paw",
							name = "Fix 1",
							date = "2026-12-15",
							small = true,
							line = "Short.",
						},
						{
							icon = "Star",
							name = "Big 1",
							date = "2026-12-15",
							line = "Short.",
							more = "Longer words.",
						},
						{
							icon = "Calendar",
							name = "Event",
							date = "2026-12-08",
							last = "2026-12-24",
						},
					}),
					NOW,
					known
				)
				expect(#window.main).to.equal(2)
				expect(window.main[1].more).to.equal("Longer words.")
				expect(window.main[1].fresh).to.equal(true)
				expect(window.main[2].name).to.equal("Event")
				expect(window.main[2].fresh).to.equal(false)
				expect(#window.small).to.equal(1)
				expect(window.small[1].more).to.equal("Short.")
			end
		)

		it(
			"every BoardUpdates file keeps the sentence and pictures it gives through clean",
			function()
				local folder = Shared:FindFirstChild(BoardRules.UPDATES_FOLDER) :: Instance
				for _, file in folder:GetChildren() do
					local update: any = (require :: any)(file)
					local news = BoardRules.clean({ news = { update } }).news[1]
					expect(news.line ~= nil).to.equal(update.line ~= nil)
					expect(news.more ~= nil).to.equal(update.more ~= nil)
					expect(news.last ~= nil).to.equal(update.last ~= nil)
					expect(#(news.pics or {})).to.equal(#(update.pics or {}))
				end
			end
		)
	end)
end
