--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RinseRestRules"))

return function()
	describe("RinseRestRules", function()
		local eye, ahead = Vector3.new(0, 0, 10), Vector3.new(0, 0, -1)
		local middle, size = Vector3.zero, Vector3.new(2, 2, 4)
		local left, right = Vector3.new(-1, 0, 0), Vector3.new(1, 0, 1)

		it("sprays the foam nearest to where the finger points", function()
			local beside = eye + Vector3.new(1.6, 0, 0)
			expect(Rules.aim(beside, ahead, middle, size, { left, right })).to.equal(right)
			expect(Rules.aim(beside, ahead, middle, size, { left })).to.equal(left)
			expect(Rules.aim(beside, ahead * 50, middle, size, { left, right })).to.equal(right)
		end)
		it("counts a finger that was on him before a turn, whichever way he lay", function()
			local corner = eye + Vector3.new(2, 1, 0) -- on him while his long side faced the camera
			expect(Rules.aim(corner, ahead, middle, size, { left })).to.equal(left)
		end)
		it("finds where the finger passes him closest", function()
			local beside = eye + Vector3.new(1.6, 0, 0)
			expect(Rules.beside(beside, ahead * 5, middle, size)).to.equal(Vector3.new(1.6, 0, 0))
			expect(Rules.beside(eye + Vector3.new(4, 0, 0), ahead, middle, size)).to.equal(nil)
		end)
		it(
			"holds the shower in front of him, whichever way he lies, and never past halfway to the camera",
			function()
				local x, y, z = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
				local lengthways = Rules.front(eye, ahead, middle, { x * 2, y * 2, z * 4 })
				expect(lengthways.Z).to.be.near(2 + Rules.CLEAR, 1e-3)
				local across = Rules.front(eye, ahead, middle, { z * 2, y * 2, x * 4 })
				expect(across.Z).to.be.near(1 + Rules.CLEAR, 1e-3)
				expect(Rules.front(eye, ahead, middle, { x, y, z * 40 }).Z).to.be.near(5, 1e-3)
			end
		)
		it("sprays nothing from far off, behind the eye or with no foam left", function()
			expect(Rules.aim(eye + Vector3.new(4, 0, 0), ahead, middle, size, { left })).to.equal(
				nil
			)
			expect(Rules.aim(eye, -ahead, middle, size, { left })).to.equal(nil)
			expect(Rules.aim(eye, ahead, middle, size, {})).to.equal(nil)
			expect(Rules.aim(eye, Vector3.zero, middle, size, { left })).to.equal(nil)
		end)
	end)
end
