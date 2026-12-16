--!strict
return function()
	local PetBesideRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetBesideRules")
	) :: any

	describe("PetBesideRules", function()
		it(
			"puts the pet at the helper's side on the floor, a little behind, facing their way",
			function()
				local pos, look = Vector3.new(10, 3, 5), Vector3.new(0, 0, -1) -- the helper faces the tub at -Z
				local at: Vector3, ahead: Vector3 = PetBesideRules.beside(pos, look, 0.5, false)
				expect(at.Y).to.equal(0.5)
				expect(at.X > pos.X + 2).to.equal(true) -- to the right, clear of the helper
				expect(at.Z >= pos.Z).to.equal(true) -- never toward the tub
				expect(ahead:Dot(look) > 0.99).to.equal(true)
				local other: Vector3 = PetBesideRules.beside(pos, look, 0.5, true)
				expect(other.X < pos.X - 2).to.equal(true) -- a second pet on the left
			end
		)
		it("keeps a sane way to face when the helper looks straight down", function()
			local _at: Vector3, ahead: Vector3 =
				PetBesideRules.beside(Vector3.zero, Vector3.new(0, -1, 0), 0, false)
			expect(ahead.Magnitude > 0.99).to.equal(true)
		end)
	end)
end
