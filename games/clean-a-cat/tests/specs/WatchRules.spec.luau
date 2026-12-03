--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WatchRules = require(Shared:WaitForChild("WatchRules"))

return function()
	describe("WatchRules", function()
		it("ships behind figureWatch, off by default, with its remote listed", function()
			expect(WatchRules.FLAG).to.equal("figureWatch")
			expect(table.find(LiveFlags.KEYS, WatchRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WatchRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, WatchRules.REMOTE)).to.be.ok()
		end)

		it("takes every pose of a whole customer as whole", function()
			expect(WatchRules.over(Vector3.new(0, 2.7, 0), "body")).to.equal(0) -- the chest
			expect(WatchRules.over(Vector3.new(0.3, 5.3, 0), "body")).to.equal(0) -- the top of the head
			expect(WatchRules.over(Vector3.new(-1.8, 3.2, 0), "body")).to.equal(0) -- an arm held straight out
			expect(WatchRules.over(Vector3.new(0.3, 0.2, 1.2), "body")).to.equal(0) -- a foot mid stride
			expect(WatchRules.over(Vector3.new(1.4, 1.6, -1.5), "carrier")).to.equal(0)
			expect(WatchRules.over(Vector3.new(0, 2.9, -4.5), "cat")).to.equal(0) -- on the counter
		end)

		it("catches a leg left one place behind, and one left on the pavement", function()
			expect(WatchRules.over(Vector3.new(3.5, 0.8, 0), "body") > 0).to.equal(true)
			local far = WatchRules.over(Vector3.new(-6, 0.8, 21), "body")
			expect(far > 18).to.equal(true)
			expect(WatchRules.over(Vector3.new(0, 0.8, 5), "carrier") > 0).to.equal(true)
			expect(WatchRules.over(Vector3.new(0, 3, -20), "cat") > 11).to.equal(true)
		end)

		it("catches a part far under or over its customer", function()
			expect(WatchRules.over(Vector3.new(0, -4, 0), "body")).to.equal(2.5)
			expect(WatchRules.over(Vector3.new(0, 12, 0), "body")).to.equal(3)
		end)

		it("takes a report only as a device of ours would send it", function()
			local ok = WatchRules.clean(120, 0, 0)
			expect(ok).to.be.ok()
			expect((ok :: WatchRules.Counts).looks).to.equal(120)
			expect((ok :: WatchRules.Counts).reports).to.equal(1)
			expect(WatchRules.clean(120, 2, 17)).to.be.ok()
			expect(WatchRules.clean(0, 0, 0)).to.equal(nil) -- nothing measured: nothing to say
			expect(WatchRules.clean(5, 6, 3)).to.equal(nil) -- more split than measured
			expect(WatchRules.clean(5, 1, 0)).to.equal(nil) -- a split with nothing out of reach
			expect(WatchRules.clean(5, 0, 4)).to.equal(nil)
			expect(WatchRules.clean(1.5, 0, 0)).to.equal(nil)
			expect(WatchRules.clean(-1, 0, 0)).to.equal(nil)
			expect(WatchRules.clean(WatchRules.MAX_LOOKS + 1, 0, 0)).to.equal(nil)
			expect(WatchRules.clean(10, WatchRules.MAX_SPLITS + 1, 3)).to.equal(nil)
			expect(WatchRules.clean("10", 0, 0)).to.equal(nil)
			expect(WatchRules.clean(0 / 0, 0, 0)).to.equal(nil)
			expect(WatchRules.clean(nil, nil, nil)).to.equal(nil)
		end)

		it("adds a server's counts to the day's entry, each kind of customer apart", function()
			local device = { reports = 2, looks = 300, splits = 0, worst = 0 }
			local server = { reports = 1, looks = 100, splits = 3, worst = 21 }
			local day = WatchRules.merge(nil, device, server, 812, 1000)
			expect(day.device.looks).to.equal(300)
			expect(day.device.splits).to.equal(0)
			expect(day.server.splits).to.equal(3)
			expect(day.server.worst).to.equal(21)
			expect(day.version).to.equal(812)
			local again = WatchRules.merge(day, device, WatchRules.empty(), 810, 2000)
			expect(again.device.looks).to.equal(600)
			expect(again.device.reports).to.equal(4)
			expect(again.server.looks).to.equal(100)
			expect(again.server.worst).to.equal(21)
			expect(again.version).to.equal(812)
			expect(again.at).to.equal(2000)
		end)

		it("starts a new entry over anything that is not one", function()
			local day = WatchRules.merge("broken", WatchRules.empty(), WatchRules.empty(), 5, 9)
			expect(day.device.looks).to.equal(0)
			local odd = WatchRules.merge(
				{ device = { looks = "many", splits = -2 }, server = 7 },
				{ reports = 1, looks = 4, splits = 0, worst = 0 },
				WatchRules.empty(),
				5,
				9
			)
			expect(odd.device.looks).to.equal(4)
			expect(odd.device.splits).to.equal(0)
			expect(odd.server.looks).to.equal(0)
		end)

		it("keys an entry by the UTC day", function()
			expect(WatchRules.dayKey(1796256000)).to.equal("2026-12-03")
		end)
	end)
end
