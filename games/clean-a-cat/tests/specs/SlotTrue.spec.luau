--!strict
-- slotTrue (issue 4429): what a Pets window row shows against what the server gives, for every pet at every star,
-- beside the player and beside a helper, one pet and two.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules")) :: any
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local PerkRules = require(Shared:WaitForChild("PerkRules")) :: any

	local PERK = {
		Sparkle = "rarer",
		Heart = "patience",
		ShopGoldenSponge = "speed",
		Helper = "helperSpeed",
	}
	local FLAGS =
		{ "crateKinds", "crateTypes", "bigSteps", "rarityLadder", "petTrim", "petPerks", "pets" }

	local real = LiveFlags.isOn
	local now: { [string]: boolean } = {}
	local function set(flag: string, on: boolean)
		now[flag] = on
	end
	local function start()
		LiveFlags.isOn = function(flag: string): boolean
			return now[flag] == true
		end
		for _, flag in FLAGS do
			set(flag, true)
		end
	end

	local function kinds(): { string }
		local out: { string } = {}
		local seen: { [string]: boolean } = {}
		for _, crate in CrateRules.KINDS do
			for _, row in CrateRules.odds(crate) do
				if not seen[row.pet] then
					seen[row.pet] = true
					table.insert(out, row.pet)
				end
			end
		end
		return out
	end

	-- the perks that count for `slot`'s row: PetService.perks beside the player; beside Jo the rarer cats and Jo's
	-- own faster washes (PetService.workerSpeed, capped in PerkRules.helperSeconds)
	local function given(pets: { any }, mine: boolean): { [string]: number }
		local every = { "player", "player2", "Jo1", "Jo2" }
		local total = PerkRules.total(pets, { "player", "player2" }, nil, nil, every)
		if mine then
			return total
		end
		local fast = PerkRules.workerSpeed(pets, { "Jo1", "Jo2" })
		return { rarer = total.rarer, speed = math.min(fast, PerkRules.cap("helperSpeed")) }
	end

	local function misses(): { string }
		local out: { string } = {}
		for _, kind in kinds() do
			for star = 1, CrateRules.MAX_STAR do
				for _, slot in { "player", "Jo1" } do
					for count = 1, 2 do
						local mine = slot == "player"
						local first = { id = 1, kind = kind, star = star, slot = slot }
						local twin: any = nil
						if count == 2 then
							twin = {
								id = 2,
								kind = kind,
								star = star,
								slot = if mine then "player2" else "Jo2",
							}
						end
						local gives = given({ first, twin }, mine)
						local shown: { [string]: string } = {}
						for _, bit in CrateViewRules.slotBits(slot, first, twin, LiveFlags.isOn) do
							local perk = PERK[bit.icon]
							if perk then
								shown[perk] = string.match(bit.text, "%+([%d%.]+)%%") or "?"
							end
						end
						for _, perk in PerkRules.EXTRA do
							local want = math.floor((gives[perk] or 0) * 1000 + 0.5) / 10
							if (tonumber(shown[perk] or "0") or -1) ~= want then
								table.insert(
									out,
									`{slot} {kind} {star} {perk}: {shown[perk]}, not {want}`
								)
							end
						end
					end
				end
			end
		end
		return out
	end

	describe("slotTrue (issue 4429)", function()
		it("shows in every row just what the server gives", function()
			start()
			set("slotTrue", false)
			local before = #misses()
			set("slotTrue", true)
			local after = misses()
			LiveFlags.isOn = real
			expect(before > 50).to.equal(true) -- the bug
			expect(table.concat(after, "; ")).to.equal("")
		end)

		it("stops at the most that counts, and only with the switch on", function()
			expect(PerkRules.shown("rarer", 0.9, true)).to.equal(PerkRules.cap("rarer"))
			expect(PerkRules.shown("rarer", 0.1, true)).to.equal(0.1)
			expect(PerkRules.shown("rarer", 0.9, false)).to.equal(0.9)
		end)
	end)
end
