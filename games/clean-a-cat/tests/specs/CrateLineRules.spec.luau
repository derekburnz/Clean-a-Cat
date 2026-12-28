--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateLineRules = require(Shared:WaitForChild("CrateLineRules")) :: any
	local CrateRules = require(Shared:WaitForChild("CrateRules")) :: any

	local function title(kind: string): string
		return CrateRules.TYPE_NAMES[kind]
	end

	describe("CrateLineRules (crateLineRight, issue 4947)", function()
		it("counts only the kinds that rose", function()
			local came = CrateLineRules.risen(
				{ gift = 1, good = 2 },
				{ gift = 1, good = 1, normal = 3 }
			)
			expect(came.normal).to.equal(3)
			expect(came.gift).to.equal(nil)
			expect(came.good).to.equal(nil)
		end)

		it("adds what comes while it waits, and leaves the first list as it was", function()
			local first = { normal = 3 }
			local both = CrateLineRules.add(first, { normal = 1, good = 1 })
			expect(both.normal).to.equal(4)
			expect(both.good).to.equal(1)
			expect(first.normal).to.equal(3)
		end)

		it("names the crate that came and how many, not the best one held", function()
			local three = CrateLineRules.line({ normal = 3 }, { normal = 3, gift = 1 }, title)
			local one = CrateLineRules.line({ good = 1 }, { good = 1 }, title)
			expect(three.text).to.equal("You got 3 Bubble Crates! Open them in Pets")
			expect(three.kind).to.equal("normal")
			expect(one.text).to.equal("You got a Royal Crate! Open it in Pets")
			expect(one.kind).to.equal("good")
		end)

		it("tells several kinds as one number with the best one's picture", function()
			local line = CrateLineRules.line({ normal = 3, good = 1 }, { normal = 3, good = 1 })
			expect(line.text).to.equal("You got 4 crates! Open them in Pets")
			expect(line.kind).to.equal("good")
		end)

		it("never tells more than are still held, and nothing when none is", function()
			local line = CrateLineRules.line({ gift = 2 }, { gift = 1 })
			expect(string.match(line.text, "^You got a ") ~= nil).to.equal(true)
			expect(CrateLineRules.line({ gift = 2 }, { normal = 1 })).to.equal(nil)
			expect(CrateLineRules.line({}, { normal = 1 })).to.equal(nil)
		end)

		it("knows its own line, and no pet's or giver's", function()
			local ToastRules = require(Shared:WaitForChild("ToastRules")) :: any
			for _, text in
				{
					ToastRules.FIRST_CRATE,
					"You got 3 Bubble Crates! Open them in Pets",
					"You got a Royal Crate! Open it in Pets",
				}
			do
				expect(CrateLineRules.isLine(text)).to.equal(true)
			end
			for _, text in
				{ "You got Clover! Common, +5% on your tips", "Ginger left you a crate!" }
			do
				expect(CrateLineRules.isLine(text)).to.equal(false)
			end
		end)
	end)
end
