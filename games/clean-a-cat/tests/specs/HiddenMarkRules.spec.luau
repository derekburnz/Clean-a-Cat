--!strict
return function()
	local HiddenMarkRules = require(game:GetService("ReplicatedStorage").Shared.HiddenMarkRules)

	local CATS = { "Smudge", "Tux", "Sherbet" }
	local function isCat(name: string): boolean
		return table.find(CATS, name) ~= nil
	end
	local function isSpecial(name: string): boolean
		return name == "Sherbet"
	end
	local function always(): number
		return 0
	end
	local function never(): number
		return 0.999
	end

	describe("HiddenMarkRules.markOf", function()
		it("gives each roster cat one mark that never changes", function()
			local mark = HiddenMarkRules.markOf("Smudge", isSpecial)
			expect(mark).to.be.ok()
			expect(table.find(HiddenMarkRules.MARKS, mark :: string)).to.be.ok()
			expect(HiddenMarkRules.markOf("Smudge", isSpecial)).to.equal(mark)
			expect(HiddenMarkRules.words(mark)).never.to.equal("")
		end)

		it("gives a special visitor's cat and junk no mark", function()
			expect(HiddenMarkRules.markOf("Sherbet", isSpecial)).to.equal(nil)
			expect(HiddenMarkRules.markOf(nil, isSpecial)).to.equal(nil)
			expect(HiddenMarkRules.markOf(5, isSpecial)).to.equal(nil)
			expect(HiddenMarkRules.markOf("", isSpecial)).to.equal(nil)
		end)
	end)

	describe("HiddenMarkRules.roll", function()
		it("hides the mark only on a roll under 1 in CHANCE_IN", function()
			expect(HiddenMarkRules.roll("Tux", always, isSpecial)).to.equal(
				HiddenMarkRules.markOf("Tux", isSpecial)
			)
			expect(HiddenMarkRules.roll("Tux", never, isSpecial)).to.equal(nil)
			local edge = 1 / HiddenMarkRules.CHANCE_IN
			expect(HiddenMarkRules.roll("Tux", function()
				return edge
			end, isSpecial)).to.equal(nil)
			expect(HiddenMarkRules.roll("Tux", function()
				return edge - 0.001
			end, isSpecial)).to.be.ok()
		end)

		it("never hides one on a special visitor's cat", function()
			expect(HiddenMarkRules.roll("Sherbet", always, isSpecial)).to.equal(nil)
		end)

		it("hides one in about CHANCE_IN washes", function()
			local rng = Random.new(3094)
			local function draw(): number
				return rng:NextNumber()
			end
			local hits = 0
			for _ = 1, 5000 do
				if HiddenMarkRules.roll("Smudge", draw, isSpecial) ~= nil then
					hits += 1
				end
			end
			local share = hits / 5000
			expect(math.abs(share - 1 / HiddenMarkRules.CHANCE_IN) < 0.03).to.equal(true)
		end)

		it("says the chance in words", function()
			expect(HiddenMarkRules.chanceText()).to.equal(`1 in {HiddenMarkRules.CHANCE_IN} washes`)
		end)
	end)

	describe("HiddenMarkRules.stamp and clean", function()
		it("stamps each cat's mark once", function()
			local found = {}
			expect(HiddenMarkRules.stamp(found, "Smudge")).to.equal(true)
			expect(HiddenMarkRules.stamp(found, "Smudge")).to.equal(false)
			expect(found.Smudge).to.equal(true)
		end)

		it("keeps only true marks of known cats, and an old save with none loads empty", function()
			local found = HiddenMarkRules.clean(
				{ Smudge = true, Tux = "yes", Nobody = true, [3] = true },
				isCat
			)
			expect(found.Smudge).to.equal(true)
			expect(found.Tux).to.equal(nil)
			expect(found.Nobody).to.equal(nil)
			expect(next(HiddenMarkRules.clean(nil, isCat))).to.equal(nil)
			expect(next(HiddenMarkRules.clean(7, isCat))).to.equal(nil)
		end)

		it("marks a newer server's cat as a stranger to keep", function()
			expect(HiddenMarkRules.isStranger("Nobody", true, isCat)).to.equal(true)
			expect(HiddenMarkRules.isStranger("Smudge", true, isCat)).to.equal(false)
			expect(HiddenMarkRules.isStranger("Nobody", "x", isCat)).to.equal(false)
		end)
	end)
	describe("HiddenMarkRules markPop", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		local Client = game:GetService("StarterPlayer")
			:WaitForChild("StarterPlayerScripts")
			:WaitForChild("Client")
		local WashPops = require(Client:WaitForChild("Effects"):WaitForChild("WashPops")) :: any

		it("is a switch that is off by default, and off keeps the words on the cat", function()
			expect(LiveFlags.OFF_BY_DEFAULT[HiddenMarkRules.SAY_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, HiddenMarkRules.SAY_FLAG) ~= nil).to.equal(true)
			expect(HiddenMarkRules.worldWords(false)).to.equal(true)
			expect(HiddenMarkRules.popDue(false, "Star", "Star")).to.equal(false)
		end)

		it("on, no words hang in the world and the pop waits for the step's own word", function()
			expect(HiddenMarkRules.worldWords(true)).to.equal(false)
			-- the step's done word lasts WORD_SECONDS * 1.2 (WashPops.cheer): the pop comes after it has gone
			expect(HiddenMarkRules.SAY_DELAY >= WashPops.WORD_SECONDS * 1.2).to.equal(true)
			expect(HiddenMarkRules.SAY_DELAY <= 2).to.equal(true)
			expect(HiddenMarkRules.SAY).to.equal("Hidden mark!")
		end)

		it("pops only while the same cat's mark is still up", function()
			expect(HiddenMarkRules.popDue(true, "Star", "Star")).to.equal(true)
			expect(HiddenMarkRules.popDue(true, "Star", nil)).to.equal(false) -- the next cat cleared it
			expect(HiddenMarkRules.popDue(true, "Star", "Paw")).to.equal(false)
			expect(HiddenMarkRules.popDue(true, "Star", 5)).to.equal(false)
		end)
	end)
end
