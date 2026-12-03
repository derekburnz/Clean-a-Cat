--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))

return function()
	describe("BuildTrackRules.pills", function()
		it("lists running builds soonest first with the time left", function()
			local pills = BuildTrackRules.pills({
				room = { item = "VipRoom", endsAt = 1000 + 3600 },
				station = { item = "ThirdTub", endsAt = 1000 + 130 },
			}, 1000)
			expect(#pills).to.equal(2)
			expect(pills[1].slot).to.equal("station")
			expect(pills[1].name).to.equal("Third Tub")
			expect(pills[1].say).to.equal("2m 10s")
			expect(pills[1].ready).to.equal(false)
			expect(pills[2].say).to.equal("1h")
		end)

		it("turns a build whose time is up ready, saying tap to finish", function()
			local pills =
				BuildTrackRules.pills({ station = { item = "ThirdTub", endsAt = 1000 } }, 1000)
			expect(pills[1].ready).to.equal(true)
			expect(pills[1].say).to.equal(BuildTrackRules.READY_SAY)
		end)

		it("puts the builds waiting for a tap first, named by item id", function()
			local pills = BuildTrackRules.pills(
				{ room = { item = "VipRoom", endsAt = 1000 + 3600 } },
				1000,
				nil,
				{ "ThirdTub" }
			)
			expect(#pills).to.equal(2)
			expect(pills[1].ready).to.equal(true)
			expect(pills[1].key).to.equal("ThirdTub")
			expect(pills[1].slot).to.equal("station")
			expect(pills[2].key).to.equal("room")
			expect(pills[2].ready).to.equal(false)
		end)

		it("skips an item it does not know", function()
			expect(#BuildTrackRules.pills({ station = { item = "Nope", endsAt = 5 } }, 1)).to.equal(
				0
			)
		end)
	end)

	describe("BuildTrackRules.fold", function()
		it("keeps pills that fit and folds them into one when they do not", function()
			local pills = BuildTrackRules.pills({
				room = { item = "VipRoom", endsAt = 1000 + 3600 },
				station = { item = "ThirdTub", endsAt = 1000 + 45 },
			}, 1000)
			expect(#BuildTrackRules.fold(pills, 2)).to.equal(2)
			local one = BuildTrackRules.fold(pills, 1)
			expect(#one).to.equal(1)
			expect(one[1].name).to.equal("2 builds")
			expect(one[1].say).to.equal("45s")
			expect(one[1].count).to.equal(2)
			expect(one[1].slot).to.equal("station")
		end)
	end)

	describe("BuildTrackRules words", function()
		it("shortens long names at a word break", function()
			expect(BuildTrackRules.shortName("Second Tub")).to.equal("Second Tub")
			expect(BuildTrackRules.shortName("Grand Fountain Garden")).to.equal("Grand Fountain…")
		end)

		it("shows seconds only under ten minutes", function()
			expect(BuildTrackRules.left(59)).to.equal("59s")
			expect(BuildTrackRules.left(120)).to.equal("2m")
			expect(BuildTrackRules.left(599)).to.equal("9m 59s")
			expect(BuildTrackRules.left(5400)).to.equal("1h 30m")
		end)
	end)
end
