--!strict
return function()
	local LeaderboardRules = require(game:GetService("ReplicatedStorage").Shared.LeaderboardRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("LeaderboardRules (townBoards, issue 2049)", function()
		it("sits behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, LeaderboardRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[LeaderboardRules.FLAG]).to.equal(true)
		end)

		it("keeps the rate limits the issue asks for", function()
			expect(LeaderboardRules.WRITE_SECONDS >= 60).to.equal(true)
			expect(LeaderboardRules.READ_SECONDS >= 120).to.equal(true)
			expect(LeaderboardRules.SHOWN).to.equal(10)
		end)

		it("starts the week on Monday 00:00 UTC", function()
			local monday = 1796601600 -- 2026-12-07 00:00 UTC, a Monday
			local week = LeaderboardRules.week(monday)
			expect(LeaderboardRules.week(monday - 1)).to.equal(week - 1)
			expect(LeaderboardRules.week(monday + 6 * 86400 + 86399)).to.equal(week)
			expect(LeaderboardRules.week(monday + 7 * 86400)).to.equal(week + 1)
		end)

		it("names a store per board, all time apart from each week", function()
			expect(LeaderboardRules.storeName("Washers", "all", 5)).to.equal(
				"CleanACat_Board_v1_Washers_all"
			)
			expect(LeaderboardRules.storeName("Washers", "week", 5)).to.equal(
				"CleanACat_Board_v1_Washers_w5"
			)
			expect(LeaderboardRules.storeName("Washers", "week", 6)).never.to.equal(
				LeaderboardRules.storeName("Washers", "week", 5)
			)
		end)

		it("writes at most once a minute, and only what changed", function()
			expect(LeaderboardRules.writeDue(100, 120, true)).to.equal(false)
			expect(LeaderboardRules.writeDue(100, 160, true)).to.equal(true)
			expect(LeaderboardRules.writeDue(100, 500, false)).to.equal(false)
			expect(LeaderboardRules.writeDue(100, 101, true, true)).to.equal(true)
			expect(LeaderboardRules.writeDue(100, 101, false, true)).to.equal(false)
		end)

		it("counts Cat Index entries with any stamp", function()
			local index = {
				A = { washed = true, resident = false },
				B = { washed = false, resident = true },
				C = { washed = false, resident = false },
			}
			expect(LeaderboardRules.found(index)).to.equal(2)
		end)

		it("reads coins a minute only over a full window, spends not counted", function()
			local rises: { number } = {}
			local need = LeaderboardRules.RATE_WINDOW // LeaderboardRules.RATE_SAMPLE
			for _ = 1, need - 1 do
				LeaderboardRules.pushRise(rises, 50)
			end
			expect(LeaderboardRules.rate(rises)).to.equal(0)
			LeaderboardRules.pushRise(rises, -1000) -- never below 0
			expect(#rises).to.equal(need)
			local minutes = LeaderboardRules.RATE_WINDOW / 60
			expect(LeaderboardRules.rate(rises)).to.equal(math.floor(50 * (need - 1) / minutes))
			for _ = 1, need * 2 do
				LeaderboardRules.pushRise(rises, 10)
			end
			expect(#rises).to.equal(need)
			expect(LeaderboardRules.rate(rises)).to.equal(math.floor(10 * need / minutes))
		end)

		it("counts only spa earnings for the best spa", function()
			expect(LeaderboardRules.isEarning("coins", "source", "wash_pay")).to.equal(true)
			expect(LeaderboardRules.isEarning("coins", "source", "WorkerJo")).to.equal(true)
			for _, sku in
				{
					"tip_jar",
					"tip_jar_full",
					"hotel_stay",
					"code",
					"quest_reward",
					"catpass",
					"checkin",
					"Worker",
				}
			do
				expect(LeaderboardRules.isEarning("coins", "source", sku)).to.equal(false)
			end
			expect(LeaderboardRules.isEarning("coins", "sink", "WorkerJo")).to.equal(false)
			expect(LeaderboardRules.isEarning("bells", "source", "wash_pay")).to.equal(false)
		end)

		it("cleans scores to whole numbers from 0", function()
			expect(LeaderboardRules.clean(12.7)).to.equal(12)
			expect(LeaderboardRules.clean(-3)).to.equal(0)
			expect(LeaderboardRules.clean(0 / 0)).to.equal(0)
			expect(LeaderboardRules.clean(math.huge)).to.equal(0)
			expect(LeaderboardRules.clean("9")).to.equal(0)
			expect(LeaderboardRules.clean(nil)).to.equal(0)
		end)

		it("finds the own place in a page and words the foot", function()
			local page = { { key = "11", value = 9 }, { key = "22", value = 5 } }
			expect(LeaderboardRules.placeIn(page, 22)).to.equal(2)
			expect(LeaderboardRules.placeIn(page, 33)).to.equal(nil)
			expect(LeaderboardRules.footText({ place = 48, score = 3 })).to.equal("You: 48th")
			expect(LeaderboardRules.footText({ place = nil, score = 3 })).to.equal("You: 100+")
			expect(LeaderboardRules.footText({ place = nil, score = 0 })).to.equal("You")
			expect(LeaderboardRules.footText(nil)).to.equal("You")
			expect(LeaderboardRules.ordinal(1)).to.equal("1st")
			expect(LeaderboardRules.ordinal(2)).to.equal("2nd")
			expect(LeaderboardRules.ordinal(3)).to.equal("3rd")
			expect(LeaderboardRules.ordinal(11)).to.equal("11th")
			expect(LeaderboardRules.ordinal(12)).to.equal("12th")
			expect(LeaderboardRules.ordinal(22)).to.equal("22nd")
			expect(LeaderboardRules.ordinal(113)).to.equal("113th")
		end)

		it("crowns each all time leader once", function()
			local leaders =
				LeaderboardRules.leaders({ Washers = "11", Collectors = "11", BestSpa = "22" })
			expect(leaders["11"]).to.equal(true)
			expect(leaders["22"]).to.equal(true)
			expect(leaders["33"]).to.equal(nil)
		end)

		it("says what each board ranks in words and pictures (issue 2322)", function()
			local tops = LeaderboardRules.decodeTops({
				Washers = {
					all = {
						{ name = "Ada", score = 1240 },
						{ name = "Bo", score = 900 },
						{ name = "Cy", score = 800 },
						{ name = "Di", score = 10 },
					},
					week = {},
				},
			})
			local places =
				LeaderboardRules.decodePlaces({ Washers = { all = { place = 48, score = 3 } } })
			for _, board in LeaderboardRules.BOARDS do
				local words = LeaderboardRules.WORDS[board.key]
				expect(words).to.be.ok()
				expect(#words.title > 0 and #words.all > 0 and #words.week > 0).to.equal(true)
			end
			local washers = LeaderboardRules.BOARDS[1]
			local screen = LeaderboardRules.screen(washers, "all", tops, places)
			expect(screen.title).to.equal("Top Washers")
			expect(screen.line).to.equal("Most cats washed")
			expect(screen.picture).to.equal("Sponge")
			expect(#screen.rows).to.equal(4)
			expect(screen.rows[1].score).to.equal("1,240")
			expect(screen.rows[3].crown).to.equal(true)
			expect(screen.rows[4].crown).to.equal(false)
			expect(screen.foot).to.equal("You: 48th")
			expect(screen.footScore).to.equal("3")
			expect(screen.tabs[1].on).to.equal(true)
			expect(screen.tabs[2].word).to.equal("This week")
			local week = LeaderboardRules.screen(washers, "week", tops, places)
			expect(week.line).to.equal("Most cats washed this week")
			expect(week.empty).to.equal(true)
			expect(week.foot).to.equal("You")
			expect(week.footScore).to.equal("")
			expect(week.tabs[2].on).to.equal(true)
			-- an unknown tab is all time
			expect(LeaderboardRules.screen(washers, "nope", tops, places).line).to.equal(
				"Most cats washed"
			)
		end)

		it("finds the player's own row and words the clean foot (issue 2883)", function()
			local tops = LeaderboardRules.decodeTops({
				Washers = {
					all = {
						{ name = "Ada", score = 1240, id = 11 },
						{ name = "Bo", score = 900, id = 22 },
						{ name = "Cy", score = 800, id = 1.5 },
						{ name = "Di", score = 10, id = "33" },
					},
					week = {
						{ name = "Ada", score = 40 },
						{ name = "Bo", score = 30 },
					},
				},
			})
			local all = tops.Washers.all
			expect(all[1].id).to.equal(11)
			expect(all[3].id).to.equal(nil) -- not a whole number
			expect(all[4].id).to.equal(nil) -- not a number
			local places = LeaderboardRules.decodePlaces({
				Washers = { all = { place = 2, score = 900 }, week = { place = 2, score = 30 } },
			})
			local washers = LeaderboardRules.BOARDS[1]
			-- by user id when the rows carry ids
			local screen = LeaderboardRules.screen(washers, "all", tops, places, 11)
			expect(screen.rows[1].mine).to.equal(true)
			expect(screen.rows[2].mine).to.equal(false)
			expect(screen.rows[1].id).to.equal(11)
			expect(screen.footShort).to.equal("You: #2")
			-- by place when they do not
			local week = LeaderboardRules.screen(washers, "week", tops, places, 11)
			expect(week.rows[1].mine).to.equal(false)
			expect(week.rows[2].mine).to.equal(true)
			-- nobody else's row is marked for a player not on the board
			local off = LeaderboardRules.screen(washers, "all", tops, {}, 99)
			for _, row in off.rows do
				expect(row.mine).to.equal(false)
			end
			expect(LeaderboardRules.footShort({ place = nil, score = 3 })).to.equal("You: #100+")
			expect(LeaderboardRules.footShort({ place = 7, score = 0 })).to.equal("You")
			expect(LeaderboardRules.footShort(nil)).to.equal("You")
		end)

		it("draws empty boards from a bad attribute and keeps only names and scores", function()
			local empty = LeaderboardRules.decodeTops("nope")
			for _, board in LeaderboardRules.BOARDS do
				expect(#empty[board.key].all).to.equal(0)
				expect(#empty[board.key].week).to.equal(0)
			end
			local rows = {}
			for i = 1, 14 do
				rows[i] = { name = `N{i}`, score = 20 - i, userId = 123 }
			end
			local tops = LeaderboardRules.decodeTops({
				Washers = { all = rows, week = { { name = 5, score = 1 } } },
			})
			expect(#tops.Washers.all).to.equal(LeaderboardRules.SHOWN)
			expect(tops.Washers.all[1].name).to.equal("N1")
			expect((tops.Washers.all[1] :: any).userId).to.equal(nil)
			expect(#tops.Washers.week).to.equal(0)
			local places =
				LeaderboardRules.decodePlaces({ Washers = { all = { place = 0, score = 4 } } })
			expect(places.Washers.all.place).to.equal(nil)
			expect(places.Washers.all.score).to.equal(4)
		end)
		-- issue 3319, switch playBoard
		it(
			"keeps the Playtime board only while its switch is on and puts it on the Washers screen",
			function()
				local keys = {}
				for _, board in LeaderboardRules.tracked(false) do
					table.insert(keys, board.key)
				end
				expect(table.concat(keys, ",")).to.equal("Washers,Collectors,BestSpa")
				expect(#LeaderboardRules.tracked(true)).to.equal(4)
				local washers = LeaderboardRules.BOARDS[1]
				local play = LeaderboardRules.BOARDS[4]
				expect(play.key).to.equal("Playtime")
				expect(LeaderboardRules.shownOn(washers, false)).to.equal(washers)
				expect(LeaderboardRules.shownOn(washers, true)).to.equal(play)
				expect(LeaderboardRules.shownOn(play, true)).to.equal(nil)
				expect(LeaderboardRules.shownOn(LeaderboardRules.BOARDS[2], true)).to.equal(
					LeaderboardRules.BOARDS[2]
				)
				-- a crown only for a board on a screen
				expect(LeaderboardRules.onScreen(washers, false)).to.equal(true)
				expect(LeaderboardRules.onScreen(washers, true)).to.equal(false)
				expect(LeaderboardRules.onScreen(play, false)).to.equal(false)
				expect(LeaderboardRules.onScreen(play, true)).to.equal(true)
				expect(LeaderboardRules.onScreen(LeaderboardRules.BOARDS[3], true)).to.equal(true)
			end
		)

		it("counts whole minutes and writes the Playtime board slowly", function()
			expect(LeaderboardRules.minutes(59)).to.equal(0)
			expect(LeaderboardRules.minutes(3725)).to.equal(62)
			expect(LeaderboardRules.minutes(-5)).to.equal(0)
			expect(LeaderboardRules.minutes(0 / 0)).to.equal(0)
			expect(LeaderboardRules.minutes("600")).to.equal(0)
			local whole, left = LeaderboardRules.takeMinutes(130)
			expect(whole).to.equal(2)
			expect(left).to.equal(10)
			whole, left = LeaderboardRules.takeMinutes(45)
			expect(whole).to.equal(0)
			expect(left).to.equal(45)
			local play = LeaderboardRules.BOARDS[4]
			expect(LeaderboardRules.boardDue(play, 1000, 1060)).to.equal(false)
			expect(LeaderboardRules.boardDue(play, 1000, 1300)).to.equal(true)
			expect(LeaderboardRules.boardDue(play, 1000, 1060, true)).to.equal(true)
			expect(LeaderboardRules.boardDue(LeaderboardRules.BOARDS[1], 1000, 1001)).to.equal(true)
		end)

		it("shows minutes played as a time on the Top Players screen", function()
			expect(LeaderboardRules.playText(0)).to.equal("0m")
			expect(LeaderboardRules.playText(45)).to.equal("45m")
			expect(LeaderboardRules.playText(60)).to.equal("1h")
			expect(LeaderboardRules.playText(750)).to.equal("12h 30m")
			expect(LeaderboardRules.playText(99 * 60 + 59)).to.equal("99h 59m")
			expect(LeaderboardRules.playText(1234 * 60 + 5)).to.equal("1,234h")
			local tops = LeaderboardRules.decodeTops({
				Playtime = { all = { { name = "Ada", score = 750, id = 7 } }, week = {} },
			})
			local places =
				LeaderboardRules.decodePlaces({ Playtime = { all = { place = 1, score = 750 } } })
			local screen =
				LeaderboardRules.screen(LeaderboardRules.BOARDS[4], "all", tops, places, 7)
			expect(screen.title).to.equal("Top Players")
			expect(screen.line).to.equal("Most time played")
			expect(screen.unit).to.equal("Clock")
			expect(screen.rows[1].score).to.equal("12h 30m")
			expect(screen.rows[1].mine).to.equal(true)
			expect(screen.footScore).to.equal("12h 30m")
		end)

		-- issue 3343
		it("stands the Top Players layer so its board lands on the row's board", function()
			local at = Vector3.new(9.36, 0.5, 0)
			-- the three board row at the origin: the layer keeps the row's frame
			local same = LeaderboardRules.layerPivot(CFrame.new(at), at)
			expect((same.Position - Vector3.zero).Magnitude < 1e-4).to.equal(true)
			-- a row placed elsewhere and turned: the layer's board point lands on the board's pivot
			local board = CFrame.new(40, 3, -12) * CFrame.Angles(0, math.rad(150), 0)
			local pivot = LeaderboardRules.layerPivot(board, at)
			expect(((pivot * at) - board.Position).Magnitude < 1e-3).to.equal(true)
			expect(LeaderboardRules.boardIn(nil, "Washers")).to.equal(nil)
		end)
	end)
end
