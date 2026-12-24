--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Effects = Client:WaitForChild("Effects")
	local BuildOpen = require(Effects:WaitForChild("BuildOpen")) :: any
	local BuildScene = require(Effects:WaitForChild("BuildScene")) :: any
	local LiveFlags = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
	) :: any

	describe("a build that opens a closed off spot (doorOpens)", function()
		it("ships behind its own switch, off", function()
			expect(table.find(LiveFlags.KEYS, BuildOpen.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildOpen.FLAG]).to.equal(true)
		end)
		it("takes the whole site down before the door starts to open", function()
			for i = 1, 12 do
				expect(BuildOpen.fall(0, i, 12)).to.equal(0)
				expect(BuildOpen.fall(BuildOpen.SWING_AT, i, 12)).to.equal(1)
			end
			expect(BuildOpen.fall(BuildOpen.FALL / 2, 1, 1)).to.equal(0.5)
			expect(BuildOpen.swing(BuildOpen.DOWN)).to.equal(0)
		end)
		it("has the door open and gone before the camera leaves", function()
			local opened = BuildOpen.SWING_AT + BuildOpen.SWING
			expect(BuildOpen.swing(opened)).to.equal(BuildOpen.OPEN_DEGREES)
			expect(BuildOpen.leafFade(opened)).to.equal(0)
			expect(BuildOpen.leafFade(opened + BuildOpen.LEAF_FADE)).to.equal(1)
			expect(opened + BuildOpen.LEAF_FADE < BuildScene.WORK + BuildScene.FINISH).to.equal(
				true
			)
		end)
		it("lands a piece on the floor in front of the door, faded", function()
			local toward = Vector3.new(0, 0, -1)
			local rest = BuildOpen.fallOffset(0, 7, toward)
			expect(rest.Magnitude).to.equal(0)
			local down = BuildOpen.fallOffset(1, 7, toward)
			expect(down.Y).to.equal(-7)
			expect(down.Z).to.equal(-BuildOpen.OUT)
			expect(BuildOpen.fade(0.5)).to.equal(0)
			expect(BuildOpen.fade(1)).to.equal(1)
		end)
		it("hinges on the side away from the knob and turns to the hotel's side", function()
			local slab = Vector3.new(6, 9, 0.5)
			local x, way = BuildOpen.hinge(slab, -2.4)
			expect(x).to.equal(2.75)
			expect(way).to.equal(1)
			local other, back = BuildOpen.hinge(slab, 2.4)
			expect(other).to.equal(-2.75)
			expect(back).to.equal(-1)
		end)
	end)
end
