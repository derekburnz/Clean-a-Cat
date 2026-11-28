--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("IdleRules", function()
		it("knows the four places a cat waits, and nothing else", function()
			for _, place in { "carrier", "table", "stand", "room" } do
				expect(IdleRules.valid(place)).to.equal(true)
			end
			expect(IdleRules.valid("tub")).to.equal(false)
			expect(IdleRules.valid(nil)).to.equal(false)
			expect(IdleRules.valid(1)).to.equal(false)
		end)

		it("marks a cat only with the switch on and a known place", function()
			expect(IdleRules.markFor("carrier", true)).to.equal("carrier")
			expect(IdleRules.markFor("room", true)).to.equal("room")
			expect(IdleRules.markFor("carrier", false)).to.equal(nil)
			expect(IdleRules.markFor("washing", true)).to.equal(nil)
		end)

		it("ships behind catIdles, off by default", function()
			expect(IdleRules.FLAG).to.equal("catIdles")
			expect(table.find(LiveFlags.KEYS, IdleRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[IdleRules.FLAG]).to.equal(true)
		end)
	end)
end
