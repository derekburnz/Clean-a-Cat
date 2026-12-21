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

		it("names a spa tier up with the Level word with levelEvery on (issue 3706)", function()
			local function isOn(on: boolean): (string) -> boolean
				return function(flag: string): boolean
					return flag == "spaTiers"
						or flag == "buildLines"
						or (on and flag == "levelEvery")
				end
			end
			local builds = { station = { item = "SpaTier2", endsAt = 1000 + 60 } }
			local on = BuildTrackRules.pills(builds, 1000, isOn(true))
			expect(#on).to.equal(1)
			expect(on[1].name).to.equal("Spa Level 2")
			local off = BuildTrackRules.pills(builds, 1000, isOn(false))
			expect(off[1].name).to.equal("Spa Tier 2")
			expect(BuildTrackRules.pills({}, 1000, isOn(true), { "SpaTier2" })[1].name).to.equal(
				"Spa Level 2"
			)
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

	describe("BuildTrackRules.done (buildProgress, issue 2609)", function()
		it("gives the share built, held between 0 and 1", function()
			expect(BuildTrackRules.done(10, 10)).to.equal(0)
			expect(BuildTrackRules.done(5, 10)).to.equal(0.5)
			expect(BuildTrackRules.done(0, 10)).to.equal(1)
			expect(BuildTrackRules.done(-3, 10)).to.equal(1)
			expect(BuildTrackRules.done(60, 10)).to.equal(0) -- started under a longer time
			expect(BuildTrackRules.done(5, 0)).to.equal(1)
			expect(BuildTrackRules.done(0 / 0, 10)).to.equal(1)
		end)

		it("puts the share and the whole time on a running pill, 1 on a ready one", function()
			local pills = BuildTrackRules.pills({
				station = { item = "ThirdTub", endsAt = 1000 + 30 },
			}, 1000, nil, { "SecondTub" })
			expect(#pills).to.equal(2)
			expect(pills[1].ready).to.equal(true)
			expect(pills[1].done).to.equal(1)
			expect(pills[1].total).to.equal(nil)
			local running = pills[2]
			expect(running.total).to.be.ok()
			local total = running.total :: number
			expect(running.done).to.equal(BuildTrackRules.done(30, total))
			expect(BuildTrackRules.fold(pills, 1)[1].done).to.equal(1)
		end)
	end)
end
