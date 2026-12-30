--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local OpenAllRules = require(Shared:WaitForChild("OpenAllRules")) :: any

	local function haul(over: { [string]: any }?): any
		local out: { [string]: any } = { opened = 5, left = 0, pets = {}, decor = {}, coins = 0 }
		for key, value in over or {} do
			out[key] = value
		end
		return out
	end

	describe("OpenAllRules (crateOpenAll, issue 4589)", function()
		it(
			"shows from two crates, or one with claimAllOne on, never for the first crate ever",
			function()
				local one, two =
					function(_: string): boolean
						return true
					end, function(_: string): boolean
						return false
					end
				expect(OpenAllRules.shows(2, true, two)).to.equal(true)
				expect(OpenAllRules.shows(1, true, two)).to.equal(false)
				expect(OpenAllRules.shows(1, true, one)).to.equal(true)
				expect(OpenAllRules.shows(0, true, one)).to.equal(false)
				expect(OpenAllRules.shows(9, false, one)).to.equal(false)
			end
		)

		it("groups the pets by kind and marks the ones not owned before", function()
			local pets = OpenAllRules.group({ "Clover", "Blaze", "Clover" }, { Clover = true })
			expect(#pets).to.equal(2)
			expect(pets[1].kind).to.equal("Clover")
			expect(pets[1].count).to.equal(2)
			expect(pets[1].fresh).to.equal(false)
			expect(pets[2].count).to.equal(1)
			expect(pets[2].fresh).to.equal(true)
		end)

		it("reads the answer and drops what it does not know", function()
			local read = OpenAllRules.read(haul({
				pets = {
					{ kind = "Clover", count = 2, fresh = true },
					{ kind = "Nobody", count = 1 },
					{ kind = "Ghost", count = 0 },
				},
				decor = { "FishTank", "coins", "Nothing" },
			}))
			expect(#read.pets).to.equal(1)
			expect(#read.decor).to.equal(1)
			expect(OpenAllRules.read(nil)).to.equal(nil)
			expect(OpenAllRules.read(haul())).to.equal(nil)
		end)

		it("lists decor, then pets rarest first with new ones ahead, then coins", function()
			local tiles = OpenAllRules.tiles(haul({
				pets = {
					{ kind = "Clover", count = 3, fresh = false },
					{ kind = "Ghost", count = 1, fresh = true },
					{ kind = "Blaze", count = 1, fresh = false },
				},
				decor = { "FishTank" },
				coins = 12500,
			}))
			local ids = {}
			for _, tile in tiles do
				table.insert(ids, tile.id)
			end
			expect(table.concat(ids, " ")).to.equal("FishTank Blaze Ghost Clover coins")
			expect(tiles[5].name).to.equal("12,500")
		end)

		it("lists the looks from Cosmetic Crates, rarest first (issue 4743)", function()
			local won = haul({
				pets = { { kind = "Clover", count = 3, fresh = false } },
				looks = { "SnowflakeCollar", "AdventStar", "nothing" },
				decor = { "FishTank" },
			})
			local read = OpenAllRules.read(won)
			expect(#read.looks).to.equal(2)
			local ids = {}
			for _, tile in OpenAllRules.tiles(read) do
				table.insert(ids, tile.id)
			end
			expect(table.concat(ids, " ")).to.equal("FishTank AdventStar SnowflakeCollar Clover")
			expect(OpenAllRules.title(read)).to.equal("You got 3 pets, 2 looks and 1 decor!")
			expect(OpenAllRules.read(haul({ looks = { "AdventStar" } }))).never.to.equal(nil)
		end)

		it("says what came out", function()
			local pets = { { kind = "Clover", count = 3, fresh = false } }
			expect(OpenAllRules.title(haul({ pets = pets }))).to.equal("You got 3 pets!")
			expect(OpenAllRules.title(haul({ pets = pets, decor = { "FishTank" } }))).to.equal(
				"You got 3 pets and 1 decor!"
			)
			expect(OpenAllRules.title(haul({ coins = 1250 }))).to.equal("You got 1,250 coins!")
			expect(OpenAllRules.number(100)).to.equal("100")
			expect(OpenAllRules.number(1234567)).to.equal("1,234,567")
		end)

		it("draws the biggest tiles that all fit, and scrolls only when none do", function()
			local few = OpenAllRules.fit(1100, 400, 4)
			local many = OpenAllRules.fit(1100, 400, 20)
			expect(few.scrolls).to.equal(false)
			expect(many.scrolls).to.equal(false)
			expect(few.tier.pic > many.tier.pic).to.equal(true)
			local tight = OpenAllRules.fit(700, 130, 30)
			expect(tight.scrolls).to.equal(true)
			expect(tight.cols * tight.tier.wide <= 700).to.equal(true)
		end)

		it("makes the tiles taller for a line of tags over the picture (issue 4652)", function()
			local plain = OpenAllRules.fit(1100, 400, 4)
			local tagged = OpenAllRules.fit(1100, 400, 4, 33)
			expect(tagged.tier.pic).to.equal(plain.tier.pic)
			expect(tagged.tier.tall).to.equal(plain.tier.tall + 33 - OpenAllRules.SPARE)
			expect(OpenAllRules.fit(1100, 400, 4).tier.tall).to.equal(plain.tier.tall)
			local clover = { { kind = "Clover", count = 1, fresh = false } }
			expect(OpenAllRules.tagged(OpenAllRules.tiles(haul({ pets = clover })))).to.equal(false)
			clover[1].count = 2
			expect(OpenAllRules.tagged(OpenAllRules.tiles(haul({ pets = clover })))).to.equal(true)
			clover[1].count, clover[1].fresh = 1, true
			expect(OpenAllRules.tagged(OpenAllRules.tiles(haul({ pets = clover })))).to.equal(true)
		end)
	end)
end
