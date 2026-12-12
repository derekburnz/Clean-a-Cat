--!strict
return function()
	local SaveStampRules = require(game:GetService("ReplicatedStorage").Shared.SaveStampRules)
	local SaveSchema = require(game:GetService("ReplicatedStorage").Shared.SaveSchema)

	describe("SaveStampRules.createdAt (issue 2951)", function()
		it("finds the template ProfileStore copies into a new save still at 0", function()
			-- DataService creates the store with template(0): this is why a new save needs the stamp
			expect((SaveSchema.template(0) :: any).createdAt).to.equal(0)
			local save = SaveSchema.migrate(SaveSchema.template(0), 5000) :: any
			expect(save.createdAt).to.equal(0)
		end)

		it("takes the first session time for a save at 0", function()
			expect(SaveStampRules.createdAt(0, 4000, 5000)).to.equal(4000)
		end)

		it(
			"takes now when the first session time is missing, 0, broken or in the future",
			function()
				expect(SaveStampRules.createdAt(0, nil, 5000)).to.equal(5000)
				expect(SaveStampRules.createdAt(0, 0, 5000)).to.equal(5000)
				expect(SaveStampRules.createdAt(0, 0 / 0, 5000)).to.equal(5000)
				expect(SaveStampRules.createdAt(0, 9000, 5000)).to.equal(5000)
				expect(SaveStampRules.createdAt(0, "4000", 5000)).to.equal(5000)
			end
		)

		it("never moves a save that already has a time", function()
			expect(SaveStampRules.createdAt(3000, 4000, 5000)).to.equal(3000)
		end)
	end)
end
