--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local Rules = require(Shared:WaitForChild("BuildWaitRules"))
	local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

	local function build(item: string, endsAt: number)
		return { item = item, endsAt = endsAt }
	end

	-- One ended wait in words: "SecondTub waited 15".
	local function words(ended: { any }): { string }
		local out = {}
		for _, one in ended do
			table.insert(out, `{one.id} {one.how} {one.seconds}`)
		end
		table.sort(out)
		return out
	end

	describe("BuildWaitRules (buildWait, issue 4590)", function()
		it("counts a build waited out, tapped or not", function()
			local waits: any = {}
			local builds = { station = build("SecondTub", 1015) }
			expect(words(Rules.follow(waits, builds, true, 0, 1000))).to.deepEqual({})
			expect(words(Rules.follow(waits, builds, true, 14, 1014))).to.deepEqual({})
			-- its time is up while it still sits in its slot
			expect(words(Rules.follow(waits, builds, true, 15, 1015))).to.deepEqual({
				"SecondTub waited 15",
			})
			expect(words(Rules.follow(waits, {}, true, 16, 1016))).to.deepEqual({})
			-- from then on nothing builds
			expect(words(Rules.leave(waits, false, 45, 1045))).to.deepEqual({ "none left 30" })
		end)

		it("tells a build finished early from one waited out", function()
			local waits: any = {}
			Rules.follow(waits, { room = build("CatHotel", 2200) }, true, 0, 1000)
			expect(words(Rules.follow(waits, {}, true, 60, 1060))).to.deepEqual({
				"CatHotel skipped 60",
			})
		end)

		it("names every build running as the player leaves, with the time left", function()
			local waits: any = {}
			local builds = { station = build("ThirdTub", 2800), room = build("Garden", 15400) }
			Rules.follow(waits, builds, true, 0, 1000)
			local ended = Rules.leave(waits, false, 100, 1100)
			expect(words(ended)).to.deepEqual({ "Garden left 100", "ThirdTub left 100" })
			for _, one in ended do
				local value, fields = Rules.event(one, one.id == "ThirdTub")
				expect(value).to.equal(100)
				expect(table.concat(fields, ",")).to.equal(
					if one.id == "ThirdTub"
						then "third_tub,left,first_5_30m"
						else "garden,left,later_2h_up"
				)
			end
		end)

		it("keeps a server that closes apart from a player who leaves", function()
			local waits: any = {}
			Rules.follow(waits, { station = build("SecondTub", 1015) }, true, 0, 1000)
			expect(words(Rules.leave(waits, true, 5, 1005))).to.deepEqual({
				"SecondTub server_close 5",
			})
		end)

		it("follows an end time that moves", function()
			local waits: any = {}
			Rules.follow(waits, { room = build("CatHotel", 2200) }, true, 0, 1000)
			Rules.follow(waits, { room = build("CatHotel", 1010) }, true, 1, 1001)
			expect(words(Rules.follow(waits, {}, true, 10, 1010))).to.deepEqual({
				"CatHotel waited 10",
			})
		end)

		it("compares with nothing building, only after the first build", function()
			local waits: any = {}
			Rules.follow(waits, {}, false, 0, 1000)
			expect(words(Rules.leave(waits, false, 50, 1050))).to.deepEqual({})
			Rules.follow(waits, {}, true, 50, 1050)
			local ended = Rules.follow(waits, { station = build("ThirdTub", 9000) }, true, 80, 1080)
			expect(words(ended)).to.deepEqual({ "none started 30" })
			local _, fields = Rules.event(ended[1], false)
			expect(table.concat(fields, ",")).to.equal("none,started,later_none")
			expect(Rules.begun({ stations = {}, builds = {} })).to.equal(false)
			expect(Rules.begun({ stations = { SecondTub = true }, builds = {} })).to.equal(true)
			expect(Rules.begun({ stations = {}, builds = {}, readyBuilds = { SecondTub = 5 } })).to.equal(
				true
			)
		end)

		it("sends a word of its own for every build", function()
			local seen: { [string]: boolean } = { [Rules.NONE] = true }
			for _, id in BuildRules.IDS do
				local word = Rules.word(id)
				expect(TelemetryRules.validName(word)).to.equal(true)
				expect(seen[word]).to.equal(nil)
				seen[word] = true
			end
			expect(Rules.word("TubLook1")).to.equal("tub_look1")
			expect(TelemetryRules.validName(Rules.EVENT)).to.equal(true)
		end)
	end)
end
