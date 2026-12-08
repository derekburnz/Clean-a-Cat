--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlotSlotRules = require(Shared:WaitForChild("PlotSlotRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

return function()
	local COUNT = SpaLayout.PLOT_COUNT

	local function everyoneHere(_: string): boolean
		return true
	end

	-- true when no player appears in two slots and no slot holds two (a table can't, but a player can repeat)
	local function noShared(owners: { [number]: string? }): boolean
		local seen: { [string]: boolean } = {}
		for _, owner in owners do
			if seen[owner] then
				return false
			end
			seen[owner] = true
		end
		return true
	end

	describe("PlotSlotRules (issue 2300)", function()
		it("matches the six plots the server size is set to", function()
			expect(COUNT).to.equal(6)
		end)

		it("gives each joiner their own lowest free slot", function()
			local owners: { [number]: string? } = {}
			for i = 1, COUNT do
				expect(PlotSlotRules.claim(owners, `p{i}`, COUNT, everyoneHere)).to.equal(i)
			end
			expect(noShared(owners)).to.equal(true)
		end)

		it("never hands out a taken slot on a full street", function()
			local owners: { [number]: string? } = {}
			for i = 1, COUNT do
				PlotSlotRules.claim(owners, `p{i}`, COUNT, everyoneHere)
			end
			expect(PlotSlotRules.claim(owners, "seventh", COUNT, everyoneHere)).to.equal(nil)
			expect(PlotSlotRules.slotOf(owners, "seventh", COUNT)).to.equal(nil)
			for i = 1, COUNT do
				expect(owners[i]).to.equal(`p{i}`)
			end
		end)

		it("gives a leaver's slot to the next joiner", function()
			local owners: { [number]: string? } = {}
			for i = 1, COUNT do
				PlotSlotRules.claim(owners, `p{i}`, COUNT, everyoneHere)
			end
			PlotSlotRules.release(owners, "p3")
			expect(owners[3]).to.equal(nil)
			expect(PlotSlotRules.claim(owners, "new", COUNT, everyoneHere)).to.equal(3)
			expect(noShared(owners)).to.equal(true)
		end)

		it("gives a rejoin a free slot, never one already taken", function()
			local owners: { [number]: string? } = {}
			PlotSlotRules.claim(owners, "a", COUNT, everyoneHere)
			PlotSlotRules.claim(owners, "b", COUNT, everyoneHere)
			PlotSlotRules.release(owners, "a")
			PlotSlotRules.claim(owners, "c", COUNT, everyoneHere) -- takes 1 while a is away
			-- a rejoins as a new Player object
			local slot = PlotSlotRules.claim(owners, "a again", COUNT, everyoneHere)
			expect(slot).to.equal(3)
			expect(noShared(owners)).to.equal(true)
		end)

		it("keeps a player's slot when claimed twice", function()
			local owners: { [number]: string? } = {}
			PlotSlotRules.claim(owners, "a", COUNT, everyoneHere)
			PlotSlotRules.claim(owners, "b", COUNT, everyoneHere)
			expect(PlotSlotRules.claim(owners, "b", COUNT, everyoneHere)).to.equal(2)
			expect(PlotSlotRules.freeSlot(owners, COUNT, everyoneHere)).to.equal(3)
		end)

		it("reuses a slot whose owner left without a release", function()
			local owners: { [number]: string? } = { "gone", "b" }
			local function isHere(p: string): boolean
				return p ~= "gone"
			end
			expect(PlotSlotRules.claim(owners, "c", COUNT, isHere)).to.equal(1)
			expect(owners[1]).to.equal("c")
		end)

		it("stays unique through many joins and leaves", function()
			local owners: { [number]: string? } = {}
			local here: { string } = {}
			local rng = Random.new(2300)
			for step = 1, 500 do
				if #here > 0 and (rng:NextNumber() < 0.45 or #here == COUNT) then
					local who = table.remove(here, rng:NextInteger(1, #here)) :: string
					PlotSlotRules.release(owners, who)
				else
					local who = `j{step}`
					local slot = PlotSlotRules.claim(owners, who, COUNT, everyoneHere)
					expect(slot ~= nil).to.equal(true)
					table.insert(here, who)
				end
				expect(noShared(owners)).to.equal(true)
				local held = 0
				for _ in owners do
					held += 1
				end
				expect(held).to.equal(#here)
			end
		end)
	end)
end
