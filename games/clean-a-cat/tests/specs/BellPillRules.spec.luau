--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellPillRules = require(Shared:WaitForChild("BellPillRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

local ALL = only("pillBell", "longBuildOffer", "buildPin")
local NOW = 1000000

return function()
	describe("BellPillRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BellPillRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BellPillRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BellPillRules.OFFER_FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BellPillRules.PIN_FLAG) ~= nil).to.equal(true)
		end)

		it("is active only with the notification and the pinned pills on as well", function()
			expect(BellPillRules.active(only())).to.equal(false)
			expect(BellPillRules.active(only("pillBell"))).to.equal(false)
			expect(BellPillRules.active(only("pillBell", "longBuildOffer"))).to.equal(false)
			expect(BellPillRules.active(only("pillBell", "buildPin"))).to.equal(false)
			expect(BellPillRules.active(only("longBuildOffer", "buildPin"))).to.equal(false)
			expect(BellPillRules.active(ALL)).to.equal(true)
		end)

		it("picks the long build that finishes last, and no short or finished one", function()
			expect(BuildRules.ITEMS.VipRoom.seconds >= BuildRules.LONG_SECONDS).to.equal(true)
			expect(BuildRules.ITEMS.FourthTub.seconds >= BuildRules.LONG_SECONDS).to.equal(true)
			expect(BuildRules.ITEMS.ThirdTub.seconds < BuildRules.LONG_SECONDS).to.equal(true)
			expect(BellPillRules.pick({}, NOW)).to.equal(nil)
			expect(BellPillRules.pick({ station = { item = "ThirdTub", endsAt = NOW + 900 } }, NOW)).to.equal(
				nil
			)
			expect(BellPillRules.pick({ room = { item = "VipRoom", endsAt = NOW + 900 } }, NOW)).to.equal(
				"room"
			)
			expect(BellPillRules.pick({ room = { item = "VipRoom", endsAt = NOW } }, NOW)).to.equal(
				nil
			)
			local two = {
				room = { item = "VipRoom", endsAt = NOW + 900 },
				station = { item = "FourthTub", endsAt = NOW + 5000 },
			}
			expect(BellPillRules.pick(two, NOW)).to.equal("station")
			expect(BellPillRules.pick(two, NOW + 4000)).to.equal("station")
			local tie = {
				station = { item = "FourthTub", endsAt = NOW + 900 },
				room = { item = "VipRoom", endsAt = NOW + 900 },
			}
			expect(BellPillRules.pick(tie, NOW)).to.equal("room")
		end)

		it("shows the bell only to a player Roblox would ask", function()
			local builds = { room = { item = "VipRoom", endsAt = NOW + 900 } }
			expect(BellPillRules.slot(builds, NOW, true, {}, ALL)).to.equal("room")
			expect(BellPillRules.slot(builds, NOW, false, {}, ALL)).to.equal(nil)
			expect(BellPillRules.slot(builds, NOW, nil, {}, ALL)).to.equal(nil)
			expect(BellPillRules.slot(builds, NOW, true, {}, only("longBuildOffer", "buildPin"))).to.equal(
				nil
			)
		end)

		it("asks once a build, and afresh for the next build in that slot", function()
			local first = { item = "VipRoom", endsAt = NOW + 900 }
			local asked: { [string]: boolean } = {}
			asked[BellPillRules.key("room", first)] = true
			expect(BellPillRules.slot({ room = first }, NOW, true, asked, ALL)).to.equal(nil)
			local later = { room = { item = "Garden", endsAt = NOW + 86400 } }
			expect(BellPillRules.slot(later, NOW, true, asked, ALL)).to.equal("room")
			-- the build that finishes last is the one asked for: its bell pressed, no other pill takes the bell
			local two = {
				room = first,
				station = { item = "FourthTub", endsAt = NOW + 300 },
			}
			expect(BellPillRules.slot(two, NOW, true, asked, ALL)).to.equal(nil)
		end)
	end)
end
