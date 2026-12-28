--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PerkRules = require(Shared:WaitForChild("PerkRules"))

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local function pet(id: number, kind: string, star: number, slot: string?): CrateRules.Pet
		return { id = id, kind = kind, star = star, slot = slot }
	end

	-- issue 1503's roster at one star: { tips, rarer, patience, speed, helperSpeed }
	local ROSTER: { [string]: { number } } = {
		Clover = { 0.05, 0, 0, 0, 0 },
		Ghost = { 0.05, 0, 0.05, 0, 0 },
		Ooze = { 0.08, 0, 0, 0.05, 0 },
		Glitch = { 0.08, 0.03, 0, 0, 0 },
		Starcoat = { 0.08, 0, 0.05, 0, 0 },
		Angler = { 0.12, 0.05, 0, 0, 0 },
		Nebula = { 0.12, 0, 0.1, 0, 0 },
		Dragon = { 0.16, 0.05, 0, 0, 0.05 },
		Midas = { 0.16, 0.05, 0, 0, 0 },
		Pompom = { 0.16, 0, 0, 0.05, 0 },
		Snooze = { 0.16, 0, 0.05, 0, 0 },
		Jingle = { 0.16, 0, 0, 0, 0 },
		Blaze = { 0.2, 0.1, 0, 0, 0.1 },
	}

	describe("PerkRules.ofPet", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, PerkRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[PerkRules.FLAG]).to.equal(true)
		end)

		it("gives every pet of the game its roster line at each star", function()
			local count = 0
			for kind, want in ROSTER do
				count += 1
				expect(CrateRules.rarityOf(kind)).to.be.ok()
				for star = 1, CrateRules.MAX_STAR do
					local times = CrateRules.STAR_TIMES[star]
					local perks = PerkRules.ofPet(kind, star)
					expect(near(perks.tips, want[1] * times)).to.equal(true)
					expect(near(perks.rarer, want[2] * times)).to.equal(true)
					expect(near(perks.patience, want[3] * times)).to.equal(true)
					expect(near(perks.speed, want[4] * times)).to.equal(true)
					expect(near(perks.helperSpeed, want[5] * times)).to.equal(true)
				end
			end
			-- and no pet of the game is left out of the table
			for _, pets in CrateRules.PETS do
				for _, kind in pets do
					expect(PerkRules.PETS[kind]).to.be.ok()
					expect(ROSTER[kind]).to.be.ok()
				end
			end
			for kind in CrateRules.GIFT_PETS do
				expect(PerkRules.PETS[kind]).to.be.ok()
			end
			expect(count).to.equal(13)
		end)

		it("keeps every pet's tips exactly as before, so no pet gives less", function()
			for kind in ROSTER do
				for star = 1, CrateRules.MAX_STAR do
					expect(PerkRules.ofPet(kind, star).tips).to.equal(CrateRules.boost(kind, star))
				end
			end
		end)

		it("gives nothing for a pet it does not know", function()
			local perks = PerkRules.ofPet("Rocket", 3)
			expect(perks.tips).to.equal(0)
			expect(perks.rarer).to.equal(0)
		end)
	end)

	describe("PerkRules.total", function()
		it("counts only the pets in the given slots", function()
			local pets = {
				pet(1, "Blaze", 1, "player"),
				pet(2, "Nebula", 1, "Jo1"), -- beside a helper: pay only, as before
				pet(3, "Ooze", 1, nil), -- in the pen
			}
			local perks = PerkRules.total(pets, CrateRules.playerSlots(false))
			expect(near(perks.rarer, 0.1)).to.equal(true)
			expect(near(perks.helperSpeed, 0.1)).to.equal(true)
			expect(perks.patience).to.equal(0)
			expect(perks.speed).to.equal(0)
		end)

		it("adds the second slot's pet with the pass", function()
			local pets = { pet(1, "Glitch", 1, "player"), pet(2, "Angler", 1, "player2") }
			expect(near(PerkRules.total(pets, CrateRules.playerSlots(false)).rarer, 0.03)).to.equal(
				true
			)
			expect(near(PerkRules.total(pets, CrateRules.playerSlots(true)).rarer, 0.08)).to.equal(
				true
			)
		end)

		it("caps every kind, with the Cat Index's bonuses under the same cap", function()
			-- two three star Blazes: 0.2 + 0.2 rarer and helper speed, both capped at 0.2
			local pets = { pet(1, "Blaze", 3, "player"), pet(2, "Blaze", 3, "player2") }
			local perks = PerkRules.total(pets, CrateRules.playerSlots(true))
			expect(perks.rarer).to.equal(PerkRules.CAPS.rarer)
			expect(perks.helperSpeed).to.equal(PerkRules.CAPS.helperSpeed)
			-- patience and speed: pets plus more, capped together
			local calm = { pet(1, "Nebula", 3, "player"), pet(2, "Ooze", 3, "player2") }
			local more = PerkRules.none()
			more.patience = 0.2
			more.speed = 0.2
			local both = PerkRules.total(calm, CrateRules.playerSlots(true), more)
			expect(both.patience).to.equal(PerkRules.CAPS.patience) -- 0.2 + 0.2 is over 0.25
			expect(both.speed).to.equal(PerkRules.CAPS.speed) -- 0.1 + 0.2 is over 0.2
			-- under the cap the two just add
			local small = PerkRules.none()
			small.rarer = 0.03
			expect(
				near(
					PerkRules.total({ pet(1, "Glitch", 1, "player") }, { "player" }, small).rarer,
					0.06
				)
			).to.equal(true)
		end)

		it("has the caps Design set", function()
			expect(PerkRules.CAPS.rarer).to.equal(0.2)
			expect(PerkRules.CAPS.patience).to.equal(0.25)
			expect(PerkRules.CAPS.speed).to.equal(0.2)
			expect(PerkRules.CAPS.helperSpeed).to.equal(0.2)
		end)

		it("is all zero with no pet", function()
			local perks = PerkRules.total({}, { "player" })
			expect(perks.tips + perks.rarer + perks.patience + perks.speed + perks.helperSpeed).to.equal(
				0
			)
		end)
	end)

	describe("PerkRules words and uses", function()
		it("writes one short line a perk, tips first", function()
			local dragon = PerkRules.lines("Dragon", 1)
			expect(#dragon).to.equal(3)
			expect(dragon[1]).to.equal("+16% tips")
			expect(dragon[2]).to.equal("+5% rare cats")
			expect(dragon[3]).to.equal("+5% faster helpers")
			expect(PerkRules.lines("Ooze", 1)[2]).to.equal("+5% faster wash")
			expect(PerkRules.lines("Ghost", 2)[1]).to.equal("+7.5% tips")
			expect(PerkRules.lines("Ghost", 2)[2]).to.equal("+7.5% patience")
			expect(PerkRules.lines("Glitch", 3)[2]).to.equal("+6% rare cats")
			expect(#PerkRules.lines("Clover", 1)).to.equal(1)
		end)

		it("shows only the tips line while the switch is off", function()
			local off = CrateViewRules.perkLines("Dragon", 1, function(_flag: string): boolean
				return false
			end)
			expect(#off).to.equal(1)
			expect(off[1]).to.equal("+16% tips")
			local on = CrateViewRules.perkLines("Dragon", 1, function(_flag: string): boolean
				return true
			end)
			expect(#on).to.equal(3)
		end)

		it("turns the hand speed attribute into a pace, trusting no more than the cap", function()
			expect(PerkRules.hand(nil)).to.equal(1)
			expect(PerkRules.hand("fast")).to.equal(1)
			expect(PerkRules.hand(-1)).to.equal(1)
			expect(PerkRules.hand(0 / 0)).to.equal(1)
			expect(near(PerkRules.hand(0.05), 1.05)).to.equal(true)
			expect(near(PerkRules.hand(9), 1 + PerkRules.CAPS.speed)).to.equal(true)
		end)

		it("shortens a helper's wash by the share, never by more than the cap", function()
			expect(PerkRules.helperSeconds(22, 0)).to.equal(22)
			expect(near(PerkRules.helperSeconds(22, 0.1), 20)).to.equal(true)
			expect(near(PerkRules.helperSeconds(24, 5), 20)).to.equal(true)
			expect(PerkRules.helperSeconds(22, 0 / 0)).to.equal(22)
		end)
	end)
end
