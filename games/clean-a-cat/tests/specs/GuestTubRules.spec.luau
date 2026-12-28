--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuestTubRules = require(Shared:WaitForChild("GuestTubRules"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))

return function()
	local function all(_name: string): boolean
		return true
	end
	local function none(_name: string): boolean
		return false
	end

	describe("GuestTubRules (switch guestTubs, issue 4913)", function()
		it("takes the owner's look, and waits while it has not arrived", function()
			expect(GuestTubRules.asset("Gold", true, all)).to.equal("CleanACat_Station_Tub_Gold")
			expect(GuestTubRules.asset("Tin", true, all)).to.equal("CleanACat_Station_Tub_Tin")
			expect(GuestTubRules.asset(nil, true, all)).to.equal(nil)
			expect(GuestTubRules.asset("Gold", true, none)).to.equal(TubLookRules.BASE_ASSET)
			expect(GuestTubRules.asset(nil, false, all)).to.equal(TubLookRules.BASE_ASSET)
		end)

		it("draws a tub near the camera and keeps it a little further out", function()
			expect(GuestTubRules.stands(20, false)).to.equal(true)
			expect(GuestTubRules.stands(100, false)).to.equal(false)
			expect(GuestTubRules.stands(100, true)).to.equal(true)
			expect(GuestTubRules.stands(150, true)).to.equal(false)
		end)

		it("is never named as the player's own tub, which effects find by name", function()
			expect(GuestTubRules.NAME == TubLookRules.BASE_ASSET).to.equal(false)
		end)
	end)
end
