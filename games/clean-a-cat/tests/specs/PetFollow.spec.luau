--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PetFollow = require(Client:WaitForChild("Effects"):WaitForChild("PetFollow")) :: any

	describe("PetFollow", function()
		it("stands a step behind the helper on the floor, facing their way", function()
			local pos, look = Vector3.new(10, 3, 5), Vector3.new(0, 0, -1)
			local at: Vector3, ahead: Vector3 = PetFollow.behind(pos, look, 0, false)
			expect(at.Y).to.equal(0)
			expect(at.Z > pos.Z).to.equal(true) -- behind
			expect(at.X > pos.X).to.equal(true) -- to the right
			expect(ahead:Dot(look) > 0.99).to.equal(true)
			local other: Vector3 = PetFollow.behind(pos, look, 0, true)
			expect(other.X < pos.X).to.equal(true) -- a second pet on the left
		end)
		it("follows only once the helper is off their stand", function()
			expect(PetFollow.away(Vector3.new(1, 0, 0), Vector3.zero)).to.equal(false)
			expect(PetFollow.away(Vector3.new(0, 9, 0), Vector3.zero)).to.equal(false) -- height does not count
			expect(PetFollow.away(Vector3.new(6, 0, 0), Vector3.zero)).to.equal(true)
		end)
	end)
end
