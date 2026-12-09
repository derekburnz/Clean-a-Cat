--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuilderPuff = require(Client:WaitForChild("Effects"):WaitForChild("BuilderPuff")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("BuilderPuff.change", function()
		it("says nothing on the first look", function()
			expect(BuilderPuff.change(nil, true)).to.equal(nil)
			expect(BuilderPuff.change(nil, false)).to.equal(nil)
		end)

		it("says arrive and leave on a change, nothing when unchanged", function()
			expect(BuilderPuff.change(false, true)).to.equal("arrive")
			expect(BuilderPuff.change(true, false)).to.equal("leave")
			expect(BuilderPuff.change(true, true)).to.equal(nil)
		end)

		it("uses the builderAway switch, which is off by default", function()
			expect(BuilderPuff.FLAG).to.equal("builderAway")
			expect((LiveFlags.OFF_BY_DEFAULT :: any).builderAway).to.equal(true)
		end)
	end)
end
