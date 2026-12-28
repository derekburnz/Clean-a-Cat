--!strict
return function()
	local SupporterRules = require(game:GetService("ReplicatedStorage").Shared.SupporterRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	local function never(_key: string): boolean
		return false
	end

	local function named(key: string): string?
		return `Name{key}`
	end

	describe("SupporterRules (topSupporters, issue 2351)", function()
		it("sits behind a switch that starts off, with its hide remote listed", function()
			expect(table.find(LiveFlags.KEYS, SupporterRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SupporterRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, "RequestSupporterHide")).to.be.ok()
		end)

		it("keeps the board small and the store calls slow", function()
			expect(SupporterRules.SHOWN).to.equal(10)
			expect(SupporterRules.WRITE_SECONDS >= 60).to.equal(true)
			expect(SupporterRules.READ_SECONDS >= 120).to.equal(true)
			expect(SupporterRules.URGENT_SECONDS >= 1 / SupporterRules.HIDE_PER_SECOND).to.equal(
				true
			)
		end)

		it("reads a missing or broken save field as nothing spent, shown", function()
			local raws: { any } =
				{ 5, "x", { spent = -3 }, { spent = 0 / 0 }, { spent = math.huge } }
			expect(SupporterRules.clean(nil).spent).to.equal(0)
			for _, raw in raws do
				local record = SupporterRules.clean(raw)
				expect(record.spent).to.equal(0)
				expect(record.hidden).to.equal(false)
			end
			local kept = SupporterRules.clean({ spent = 49.7, hidden = true })
			expect(kept.spent).to.equal(49)
			expect(kept.hidden).to.equal(true)
		end)

		it("adds only a sane Robux amount Roblox reported", function()
			expect(SupporterRules.add(nil, 25).spent).to.equal(25)
			expect(SupporterRules.add({ spent = 25 }, 199).spent).to.equal(224)
			expect(SupporterRules.add({ spent = 25 }, -10).spent).to.equal(25)
			expect(SupporterRules.add({ spent = 25 }, "99").spent).to.equal(25)
			expect(SupporterRules.add({ spent = 25 }, 0 / 0).spent).to.equal(25)
			expect(SupporterRules.add({ spent = 25 }, SupporterRules.MAX_SPEND + 1).spent).to.equal(
				25
			)
			-- a purchase keeps the player's hide choice
			expect(SupporterRules.add({ spent = 25, hidden = true }, 5).hidden).to.equal(true)
		end)

		it(
			"lets a player hide and come back, taking the entry out of the store while hidden",
			function()
				local hidden = SupporterRules.withHidden({ spent = 80 }, true)
				expect(hidden.spent).to.equal(80)
				expect(SupporterRules.stored(hidden)).to.equal(nil)
				local shown = SupporterRules.withHidden(hidden, false)
				expect(SupporterRules.stored(shown)).to.equal(80)
				expect(SupporterRules.stored(SupporterRules.clean(nil))).to.equal(nil)
			end
		)

		it("takes only a boolean to hide", function()
			expect(SupporterRules.parseHide(true)).to.equal(true)
			expect(SupporterRules.parseHide(false)).to.equal(false)
			expect(SupporterRules.parseHide(nil)).to.equal(nil)
			expect(SupporterRules.parseHide(1)).to.equal(nil)
			expect(SupporterRules.parseHide("true")).to.equal(nil)
		end)

		it("gives tied totals the same place", function()
			expect(SupporterRules.places({ 50, 20, 20, 5 })).to.deepEqual({ 1, 2, 2, 4 })
			expect(SupporterRules.places({ 9, 9, 9 })).to.deepEqual({ 1, 1, 1 })
			expect(SupporterRules.places({})).to.deepEqual({})
		end)

		it(
			"shows names and places only, at most ten, skipping hidden, nameless and empty entries",
			function()
				local page: { SupporterRules.Entry } = {}
				for i = 1, 14 do
					table.insert(page, { key = tostring(i), value = 200 - i })
				end
				page[2].value = page[1].value -- a tie at the top
				table.insert(page, 4, { key = "zero", value = 0 })
				local function hidden(key: string): boolean
					return key == "3"
				end
				local function nameOf(key: string): string?
					if key == "5" then
						return nil -- Roblox could not name them
					end
					return `Name{key}`
				end
				local rows, byKey = SupporterRules.board(page, nameOf, hidden)
				expect(#rows).to.equal(SupporterRules.SHOWN)
				expect(rows[1].place).to.equal(1)
				expect(rows[2].place).to.equal(1)
				expect(rows[3].name).to.equal("Name4")
				expect(rows[3].place).to.equal(3)
				for _, row in rows do
					local fields = 0
					for _ in row :: any do
						fields += 1
					end
					expect(fields).to.equal(2) -- name and place: never a Robux amount
				end
				expect(byKey["3"]).to.equal(nil)
				expect(byKey["5"]).to.equal(nil)
				expect(byKey["zero"]).to.equal(nil)
				expect(byKey["4"]).to.equal(3)
				expect(byKey["12"]).to.equal(10)
				expect(byKey["13"]).to.equal(nil) -- below the board: no place is sent
				local empty = SupporterRules.board({}, named, never)
				expect(#empty).to.equal(0)
			end
		)

		it("never shows a place below the board at the foot", function()
			expect(SupporterRules.footText(3, true, false)).to.equal("You: 3rd")
			expect(SupporterRules.footText(nil, true, false)).to.equal("Thank you!")
			expect(SupporterRules.footText(nil, false, false)).to.equal("You")
			expect(SupporterRules.footText(2, true, true)).to.equal("Hidden")
			expect(SupporterRules.ordinal(11)).to.equal("11th")
			expect(SupporterRules.ordinal(22)).to.equal("22nd")
		end)

		it("words the clean foot and finds the own row (issue 2885)", function()
			expect(SupporterRules.footShort(3, true, false)).to.equal("You: #3")
			expect(SupporterRules.footShort(3, true, true)).to.equal("Hidden")
			expect(SupporterRules.footShort(nil, true, false)).to.equal("Thank you!")
			expect(SupporterRules.footShort(nil, false, false)).to.equal("You")
			local rows: { SupporterRules.Row } = {
				{ name = "Ada", place = 1 },
				{ name = "Bo", place = 2 },
				{ name = "Cy", place = 2 },
				{ name = "Di", place = 4 },
			}
			expect(SupporterRules.mineIndex(rows, 2, "Cy", false)).to.equal(3)
			expect(SupporterRules.mineIndex(rows, 4, "Renamed", false)).to.equal(4)
			expect(SupporterRules.mineIndex(rows, 2, "Renamed", false)).to.equal(nil) -- a tie: unsure
			expect(SupporterRules.mineIndex(rows, 1, "Ada", true)).to.equal(nil)
			expect(SupporterRules.mineIndex(rows, nil, "Ada", false)).to.equal(nil)
		end)

		it("decodes only clean rows from the attribute", function()
			expect(#SupporterRules.decode(nil)).to.equal(0)
			expect(#SupporterRules.decode("x")).to.equal(0)
			local rows = SupporterRules.decode({
				{ name = "Ann", place = 1 },
				{ name = 5, place = 2 },
				{ name = "Bo", place = 0 },
				{ name = string.rep("a", 60), place = 2.5 },
			})
			expect(#rows).to.equal(2)
			expect(rows[1].name).to.equal("Ann")
			expect(#rows[2].name).to.equal(40)
			expect(rows[2].place).to.equal(2)
		end)

		it(
			"names board 4 of the leaderboards' row by a Ranks no leaderboard uses (issue 2415)",
			function()
				local LeaderboardRules =
					require(game:GetService("ReplicatedStorage").Shared.LeaderboardRules)
				expect(SupporterRules.RANKS).to.equal("Supporters")
				for _, board in LeaderboardRules.BOARDS do
					expect(board.key ~= SupporterRules.RANKS).to.equal(true)
				end
				expect(LeaderboardRules.screenIn(nil, SupporterRules.RANKS)).to.equal(nil)
			end
		)

		it(
			"turns the way CFrame.Angles does, toward the Stall, at the same distance and height",
			function()
				local v =
					SupporterRules.turn(Vector3.new(1, 2, 0), Vector3.new(0, 0, 0), math.pi / 2)
				expect((v - Vector3.new(0, 2, -1)).Magnitude < 1e-6).to.equal(true)
				local centre = Vector3.new(10, 0, -4)
				local lead = centre + Vector3.new(0, 1, 52)
				local stall = centre + Vector3.new(52, 1, 0)
				local angle = SupporterRules.turnAngle(lead, centre, stall)
				local at = SupporterRules.turn(lead, centre, angle)
				expect((at - centre - Vector3.new(0, 1, 0)).Magnitude).to.be.near(52, 0.01)
				expect(at.Y).to.equal(1)
				expect(at.X > centre.X).to.equal(true) -- the Stall's side
				local otherSide = centre + Vector3.new(-52, 1, 0)
				expect(SupporterRules.turnAngle(lead, centre, otherSide)).to.equal(-angle)
				expect(SupporterRules.turnAngle(lead, centre, nil)).to.equal(SupporterRules.TURN)
			end
		)
	end)
end
