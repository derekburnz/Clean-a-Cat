--!strict
-- rarityLadder (issue 3761): each pet rarity at least as good as the best of the rarity below on every line, better
-- on tips and in total, and Legendaries far ahead; off, nothing changes.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PerkRules = require(Shared:WaitForChild("PerkRules"))

	local ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

	-- every pet of the game, by rarity
	local function byRarity(): { [string]: { string } }
		local seen: { [string]: boolean } = {}
		local out: { [string]: { string } } = {}
		local function add(kind: string)
			local rarity = CrateRules.rarityOf(kind)
			if rarity == nil or seen[kind] then
				return
			end
			seen[kind] = true
			out[rarity] = out[rarity] or {}
			table.insert(out[rarity], kind)
		end
		for kind in PerkRules.PETS do
			add(kind)
		end
		for kind in CrateRules.TYPE_ONLY_PETS do
			add(kind)
		end
		return out
	end

	local function score(perks: PerkRules.Perks): number
		return perks.tips + perks.rarer + perks.patience + perks.speed + perks.helperSpeed
	end

	describe("rarityLadder", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, CrateRules.LADDER_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.LADDER_FLAG]).to.equal(true)
		end)

		it("leaves every pet as it was while off", function()
			for _, kinds in byRarity() do
				for _, kind in kinds do
					for star = 1, CrateRules.MAX_STAR do
						local off = PerkRules.ofPet(kind, star, true, false) :: any
						local plain = PerkRules.ofPet(kind, star, true) :: any
						for _, key in { "tips", "rarer", "patience", "speed", "helperSpeed" } do
							expect(off[key]).to.equal(plain[key])
						end
					end
				end
			end
		end)

		it(
			"makes each rarity at least the best of the one below on every line, and better in tips and total",
			function()
				local pets = byRarity()
				for index = 2, #ORDER do
					local below, here = pets[ORDER[index - 1]], pets[ORDER[index]]
					expect(below).to.be.ok()
					expect(here).to.be.ok()
					local best: { [string]: number } = {}
					local bestScore = 0
					for _, kind in below do
						local perks = PerkRules.ofPet(kind, 1, true, true) :: any
						for key, share in perks do
							best[key] = math.max(best[key] or 0, share)
						end
						bestScore = math.max(bestScore, score(perks))
					end
					for _, kind in here do
						local perks = PerkRules.ofPet(kind, 1, true, true) :: any
						for _, key in PerkRules.EXTRA do
							expect(perks[key] >= (best[key] or 0) - 1e-9).to.equal(true)
						end
						expect(perks.tips > best.tips).to.equal(true)
						expect(score(perks) > bestScore).to.equal(true)
					end
				end
			end
		)

		it(
			"ranks every pet above every pet of a lower rarity at the same stars, for Equip best",
			function()
				-- Derek 2026-12-21: a Rare Knight (+4% rare only) ranked below an Uncommon Glitch and a Common Clover
				local pets = byRarity()
				for star = 1, CrateRules.MAX_STAR do
					for low = 1, #ORDER - 1 do
						for high = low + 1, #ORDER do
							for _, a in pets[ORDER[high]] do
								for _, b in pets[ORDER[low]] do
									local up = score(PerkRules.ofPet(a, star, true, true))
									local down = score(PerkRules.ofPet(b, star, true, true))
									expect(up > down).to.equal(true)
								end
							end
						end
					end
				end
				local knight = PerkRules.ofPet("Knight", 1, true, true)
				expect(knight.tips).to.be.near(0.2, 1e-9)
				expect(knight.rarer).to.be.near(0.12, 1e-9)
			end
		)

		it("gives the King tips and all four perks, rare cats the biggest", function()
			local king = PerkRules.ofPet("King", 1, true, true)
			expect(king.tips).to.be.near(0.6, 1e-9)
			expect(king.rarer).to.be.near(0.45, 1e-9)
			expect(king.patience).to.be.near(0.3, 1e-9)
			expect(king.speed).to.be.near(0.3, 1e-9)
			expect(king.helperSpeed).to.be.near(0.3, 1e-9)
			-- off, the King's one power only, as before
			local before = PerkRules.ofPet("King", 1, true, false)
			expect(before.tips).to.equal(0)
			expect(before.rarer).to.be.near(0.1, 1e-9)
		end)

		it("puts a one star Legendary ahead of a two star Epic", function()
			local king = score(PerkRules.ofPet("King", 1, true, true))
			local dragon = score(PerkRules.ofPet("Dragon", 2, true, true))
			expect(king > dragon).to.equal(true)
		end)

		it("raises the caps and a helper's pet cap", function()
			expect(PerkRules.cap("rarer", true, true, true)).to.be.near(0.6, 1e-9)
			expect(PerkRules.cap("speed", true, true, true)).to.be.near(0.4, 1e-9)
			expect(CrateRules.petCap(true, true)).to.equal(1)
			expect(CrateRules.petCap(true, false)).to.equal(CrateRules.BIG_PET_CAP)
		end)
	end)
end
