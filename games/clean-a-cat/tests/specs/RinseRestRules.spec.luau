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
