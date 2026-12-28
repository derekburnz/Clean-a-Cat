--!strict
-- The nine Winter Bells pets in the Bubble Crate and Gold Bubble Crate (issue 4743, switch cosmeticCrates).
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))

	local NEW =
		{ "Flurry", "Mitten", "Pom", "Tassel", "Frost", "Sleet", "Icicle", "Jingle", "Snowball" }

	local function chances(kind: string, mixed: boolean): ({ [string]: number }, number)
		local out: { [string]: number } = {}
		local total = 0
		for _, row in CrateRules.odds(kind, true, true, nil, mixed) do
			expect(out[row.pet]).to.equal(nil)
			expect(row.rarity).to.equal(CrateRules.rarityOf(row.pet))
			out[row.pet] = row.percent
			total += row.percent
		end
		return out, total
	end

	describe("CrateRules.MIXED_PETS (cosmeticCrates, issue 4743)", function()
		it("lists all 19 pets with the design's chances, adding to 100", function()
			local list, total = chances("normal", true)
			expect(total).to.be.near(100, 1e-6)
			local want: { [string]: number } = {
				Clover = 10.5,
				Flurry = 10.5,
				Mitten = 10.5,
				Ooze = 7,
				Pom = 7,
				Tassel = 7,
				Nebula = 4.5,
				Frost = 4.5,
				Sleet = 4.5,
				Pearl = 2.25,
				Icicle = 2.25,
				Jingle = 2.25,
				Halo = 1,
				Snowball = 1,
			}
			for pet, percent in want do
				expect(list[pet]).to.be.near(percent, 1e-6)
			end
			local n = 0
			for _ in list do
				n += 1
			end
			expect(n).to.equal(19)
		end)

		it("writes the chances so that they add to 100 as they read", function()
			local total = 0
			for _, row in CrateRules.odds("normal", true, true, nil, true) do
				local text = CrateViewRules.percentText(row.percent)
				total += tonumber((string.gsub(text, "%%", ""))) :: number
			end
			expect(total).to.be.near(100, 1e-6)
			expect(CrateViewRules.percentText(2.25)).to.equal("2.25%")
			expect(CrateViewRules.percentText(25 / 3)).to.equal("8.3%")
			expect(CrateViewRules.percentText(10.5)).to.equal("10.5%")
		end)

		it("gives the gold crate the new Epics and Legendary at its own chances", function()
			local list, total = chances("goldBubble", true)
			expect(total).to.be.near(100, 1e-6)
			expect(list.Icicle).to.be.near(18.75, 1e-6)
			expect(list.Jingle).to.be.near(18.75, 1e-6)
			expect(list.Snowball).to.be.near(25 / 3, 1e-6)
			expect(list.Flurry).to.equal(nil)
		end)

		it("rolls every pet it lists, the luck counter's crate too", function()
			local got: { [string]: boolean } = {}
			for step = 0, 399 do
				got[CrateRules.roll("normal", function(): number
					return (step + 0.5) / 400
				end, false, true, true, true)] =
					true
			end
			for _, pet in NEW do
				expect(got[pet]).to.equal(true)
			end
			local sure: { [string]: boolean } = {}
			for _, first in { 0.1, 0.9 } do
				for step = 0, 11 do
					local calls = 0
					sure[CrateRules.roll("normal", function(): number
						calls += 1
						return if calls == 1 then first else (step + 0.5) / 12
					end, true, true, true, true)] =
						true
				end
			end
			for _, pet in { "Dragon", "Pearl", "Icicle", "Jingle", "Blaze", "Halo", "Snowball" } do
				expect(sure[pet]).to.equal(true)
			end
		end)

		it("changes nothing with the switch off, nor in any other crate", function()
			local off = chances("normal", false)
			for _, pet in NEW do
				expect(off[pet]).to.equal(nil)
			end
			for _, kind in { "garden", "good", "star", "gift", "snow", "goldGarden", "goldRoyal" } do
				local before = chances(kind, false)
				for pet, percent in chances(kind, true) do
					expect(before[pet]).to.equal(percent)
				end
			end
		end)
	end)
end
