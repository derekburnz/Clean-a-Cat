--!strict
return function()
	local Badges = require(game:GetService("ReplicatedStorage").Shared.Badges)

	local function facts(over: { [string]: any }?): Badges.Facts
		local f: { [string]: any } = {
			washes = 0,
			openingWashed = false,
			customers = 0,
			tier = 1,
			builds = 0,
			helpers = 0,
			pets = 0,
			tutorialDone = false,
			indexWashed = 0,
			indexTotal = 40,
			legendaryWashed = false,
			fiveStar = false,
			catPassLevel = 0,
		}
		for key, value in over or {} do
			f[key] = value
		end
		return (f :: any) :: Badges.Facts
	end

	describe("Badges.LIST", function()
		it("holds 15 badges, each with a picture name and an id slot in both experiences", function()
			expect(#Badges.LIST).to.equal(15)
			local seen = {}
			for _, badge in Badges.LIST do
				expect(seen[badge.key]).to.equal(nil)
				seen[badge.key] = true
				expect(Badges.IDS_BY_GAME[Badges.DEV_GAME_ID][badge.key]).to.be.a("number")
				expect(Badges.IDS_BY_GAME[Badges.LIVE_GAME_ID][badge.key]).to.be.a("number")
			end
		end)
	end)

	describe("Badges.due", function()
		it("gives nothing to a new save", function()
			expect(#Badges.due(facts(), {})).to.equal(0)
		end)

		it("gives First Wash for the opening kitten or a hand wash", function()
			expect(Badges.due(facts({ openingWashed = true }), {})[1]).to.equal("FirstWash")
			expect(Badges.due(facts({ washes = 1 }), {})[1]).to.equal("FirstWash")
		end)

		it("never gives a badge already got", function()
			local due = Badges.due(facts({ washes = 1 }), { FirstWash = true })
			expect(table.find(due, "FirstWash")).to.equal(nil)
		end)

		it("gives the milestones at their numbers", function()
			local function has(over: { [string]: any }, key: string): boolean
				return table.find(Badges.due(facts(over), {}), key) ~= nil
			end
			expect(has({ washes = 99 }, "Washed100")).to.equal(false)
			expect(has({ washes = 100 }, "Washed100")).to.equal(true)
			expect(has({ washes = 1000 }, "Washed1000")).to.equal(true)
			expect(has({ tier = 2 }, "SpaTier2")).to.equal(true)
			expect(has({ tier = 2 }, "SpaTier3")).to.equal(false)
			expect(has({ indexWashed = 19 }, "IndexHalf")).to.equal(false)
			expect(has({ indexWashed = 20 }, "IndexHalf")).to.equal(true)
			expect(has({ indexWashed = 39 }, "IndexFull")).to.equal(false)
			expect(has({ indexWashed = 40 }, "IndexFull")).to.equal(true)
			expect(has({ indexTotal = 0 }, "IndexFull")).to.equal(false)
			expect(has({ catPassLevel = 29 }, "CatPass30")).to.equal(false)
			expect(has({ catPassLevel = 30 }, "CatPass30")).to.equal(true)
			expect(has({ customers = 1 }, "FirstCustomer")).to.equal(true)
			expect(has({ helpers = 1 }, "FirstHelper")).to.equal(true)
			expect(has({ pets = 1 }, "FirstPet")).to.equal(true)
			expect(has({ builds = 1 }, "FirstBuild")).to.equal(true)
			expect(has({ tutorialDone = true }, "TutorialDone")).to.equal(true)
			expect(has({ fiveStar = true }, "FiveStarWash")).to.equal(true)
			expect(has({ legendaryWashed = true }, "FirstLegendary")).to.equal(true)
		end)
	end)

	describe("Badges.id", function()
		it("is nil while the id is 0 or unknown", function()
			expect(Badges.id("FirstWash", { FirstWash = 0 })).to.equal(nil)
			expect(Badges.id("Nope", {})).to.equal(nil)
			expect(Badges.id("FirstWash", { FirstWash = 123 })).to.equal(123)
		end)

		it("gives every id 0 in an experience not listed", function()
			expect(Badges.idsFor(1).FirstWash).to.equal(0)
		end)
	end)

	describe("Badges.clean", function()
		it("keeps only real badges and a safe wash count", function()
			local record = Badges.clean({ got = { FirstWash = true, Fake = true }, washes = 5000.5, fiveStar = 1 })
			expect(record.got.FirstWash).to.equal(true)
			expect(record.got.Fake).to.equal(nil)
			expect(record.washes).to.equal(Badges.WASHES_MAX)
			expect(record.fiveStar).to.equal(false)
			expect(Badges.clean(nil).washes).to.equal(0)
			expect(Badges.clean({ washes = 0 / 0 }).washes).to.equal(0)
		end)
	end)
end
