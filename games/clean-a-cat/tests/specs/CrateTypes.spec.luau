--!strict
-- crateTypes (issue 1892): the Bubble Crate's odds, its pets and the luck counter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

type Save = {
	crates: { [string]: number },
	pets: { CrateRules.Pet },
	nextPetId: number,
	workers: { [string]: any },
	crateLuck: { [string]: number }?,
}

local function newSave(crates: number): Save
	return { crates = { normal = crates, good = crates }, pets = {}, nextPetId = 1, workers = {} }
end

local function always(value: number): () -> number
	return function()
		return value
	end
end

local function sumOf(kind: string, types: boolean): { [string]: number }
	local out: { [string]: number } = {}
	for _, entry in CrateRules.odds(kind, types) do
		out[entry.rarity] = (out[entry.rarity] or 0) + entry.percent
	end
	return out
end

return function()
	describe("crateTypes", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, CrateRules.TYPES_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.TYPES_FLAG]).to.equal(true)
		end)

		it(
			"gives the Bubble Crate Design's odds, adding up to 100, and keeps the old list with the switch off",
			function()
				local on = sumOf("normal", true)
				expect(on.Common).to.equal(42)
				expect(on.Uncommon).to.equal(28)
				expect(on.Rare).to.equal(18)
				expect(on.Epic).to.equal(9)
				expect(on.Legendary).to.equal(3)
				local off = sumOf("normal", false)
				expect(off.Common).to.equal(50)
				expect(off.Legendary).to.equal(2)
				local total = 0
				for _, entry in CrateRules.odds("normal", true) do
					total += entry.percent
				end
				expect(math.abs(total - 100) < 1e-9).to.equal(true)
			end
		)

		it("puts Pearl and Halo in the Bubble Crate only", function()
			local function has(kind: string, types: boolean, pet: string): boolean
				for _, entry in CrateRules.odds(kind, types) do
					if entry.pet == pet then
						return true
					end
				end
				return false
			end
			expect(has("normal", true, "Pearl")).to.equal(true)
			expect(has("normal", true, "Halo")).to.equal(true)
			expect(has("normal", false, "Pearl")).to.equal(false)
			for _, kind in { "good", "gift", "star" } do
				expect(has(kind, true, "Pearl")).to.equal(false)
				expect(has(kind, true, "Halo")).to.equal(false)
			end
			expect(CrateRules.rarityOf("Pearl")).to.equal("Epic")
			expect(CrateRules.rarityOf("Halo")).to.equal("Legendary")
		end)

		it("keeps every other crate's chances as they were", function()
			for _, kind in { "good", "gift", "star" } do
				local on, off = CrateRules.odds(kind, true), CrateRules.odds(kind, false)
				expect(#on).to.equal(#off)
				for index, entry in on do
					expect(entry.pet).to.equal(off[index].pet)
					expect(entry.percent).to.equal(off[index].percent)
				end
			end
		end)

		it("counts crates since the last Epic or better, and the 10th is sure", function()
			local save = newSave(20)
			-- 0 rolls the first entry: a Common, every time
			for opened = 1, 9 do
				local pet = CrateRules.open(save, "normal", always(0), true) :: CrateRules.Pet
				expect(CrateRules.rarityOf(pet.kind)).to.equal("Common")
				expect((save.crateLuck :: any).normal).to.equal(opened)
				expect(CrateRules.luckLeft((save.crateLuck :: any).normal)).to.equal(10 - opened)
			end
			local sure = CrateRules.open(save, "normal", always(0), true) :: CrateRules.Pet
			expect(CrateRules.rarityOf(sure.kind)).to.equal("Epic") -- 0 is under 75: an Epic
			expect((save.crateLuck :: any).normal).to.equal(0)
		end)

		it("gives a Legendary on the sure crate a quarter of the time", function()
			local save = newSave(1)
			save.crateLuck = { normal = 9 }
			local pet = CrateRules.open(save, "normal", always(0.8), true) :: CrateRules.Pet
			expect(CrateRules.rarityOf(pet.kind)).to.equal("Legendary")
		end)

		it("starts the count again after an Epic or better from the odds", function()
			local save = newSave(1)
			save.crateLuck = { normal = 5 }
			CrateRules.open(save, "normal", always(0.99), true) -- the last entry: a Legendary
			expect((save.crateLuck :: any).normal).to.equal(0)
		end)

		it("counts nothing with the switch off, or on a crate with no counter", function()
			local save = newSave(2)
			CrateRules.open(save, "normal", always(0), false)
			CrateRules.open(save, "good", always(0), true)
			expect(save.crateLuck).to.equal(nil)
		end)

		it("reads a damaged count as safe", function()
			expect(CrateRules.luckLeft(nil)).to.equal(10)
			expect(CrateRules.luckLeft(-3)).to.equal(10)
			expect(CrateRules.luckLeft(99)).to.equal(1)
			expect(CrateRules.luckLeft(4.7)).to.equal(6)
		end)

		it("says the counter's rule on the chance list, and nothing for other crates", function()
			local line = CrateRules.luckLine("normal", true) :: string
			expect(string.find(line, "10th", 1, true)).to.be.ok()
			expect(string.find(line, "75%", 1, true)).to.be.ok()
			expect(string.find(line, "25%", 1, true)).to.be.ok()
			expect(CrateRules.luckLine("normal", false)).to.equal(nil)
			expect(CrateRules.luckLine("good", true)).to.equal(nil)
		end)

		it("says the count under the crate in plain words", function()
			-- the switch is off in tests, so the view has no line
			expect(CrateViewRules.luckText("normal", 4)).to.equal(nil)
			expect(CrateViewRules.sumLine("normal")).to.equal(CrateViewRules.SUM_LINE)
			expect(CrateViewRules.title("normal")).to.equal("Crate")
		end)
	end)
end
