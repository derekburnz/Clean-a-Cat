--!strict
return function()
	local DecorCrateRules = require(game:GetService("ReplicatedStorage").Shared.DecorCrateRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	describe("DecorCrateRules (decorCrates, issue 3582)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(table.find(LiveFlags.KEYS, DecorCrateRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[DecorCrateRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, DecorCrateRules.REMOTE)).to.be.ok()
		end)

		it("reads the held count safely", function()
			expect(DecorCrateRules.clean(nil)).to.equal(0)
			expect(DecorCrateRules.clean("3")).to.equal(0)
			expect(DecorCrateRules.clean(0 / 0)).to.equal(0)
			expect(DecorCrateRules.clean(-2)).to.equal(0)
			expect(DecorCrateRules.clean(2.7)).to.equal(2)
			expect(DecorCrateRules.clean(1e9)).to.equal(DecorCrateRules.MAX)
		end)

		it("gives each open piece the same chance", function()
			expect(DecorCrateRules.chanceText(4)).to.equal("25%")
			expect(DecorCrateRules.chanceText(3)).to.equal("33%")
			expect(DecorCrateRules.chanceText(0)).to.equal("")
		end)

		it("reads the pool attribute, known pieces once each", function()
			local pool = DecorCrateRules.readPool("FishTank,Nope,FishTank,RugSet")
			expect(#pool).to.equal(2)
			expect(pool[1]).to.equal("FishTank")
			expect(pool[2]).to.equal("RugSet")
			expect(#DecorCrateRules.readPool(7)).to.equal(0)
		end)

		it("marks the pieces still to get", function()
			local pieces = DecorCrateRules.pieces(
				{ "FishTank", "RugSet" },
				function(id: string): boolean
					return id == "RugSet"
				end
			)
			expect(pieces[1].open).to.equal(false)
			expect(pieces[2].open).to.equal(true)
			expect(pieces[2].icon).to.equal("ShopBuildRugSet")
		end)
	end)
end
