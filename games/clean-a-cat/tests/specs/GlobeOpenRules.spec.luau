--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local ChristmasRules = require(Shared.ChristmasRules)
	local EventGachaRules = require(Shared.EventGachaRules)
	local GlobeOpenRules = require(Shared.GlobeOpenRules)
	local LiveFlags = require(Shared.LiveFlags)

	local function item(id: string, rarity: string, new: boolean, shards: number)
		return { id = id, icon = `Bells{id}`, say = id, rarity = rarity, new = new, shards = shards }
	end

	describe("GlobeOpenRules (globeOpen, issue 3588)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, GlobeOpenRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[GlobeOpenRules.FLAG]).to.equal(true)
		end)

		it("says what kind of thing every snow globe item is", function()
			for id in EventGachaRules.POOL do
				local kind = GlobeOpenRules.kind(id)
				expect(kind).to.be.ok()
				expect(#(kind :: any).text > 0).to.equal(true)
			end
			for _, entry in ChristmasRules.ITEMS do
				expect(GlobeOpenRules.KINDS[entry.kind]).to.be.ok()
			end
			expect(GlobeOpenRules.kind("Nope")).to.equal(nil)
		end)

		it("names new items New! and duplicates by their shards", function()
			expect(GlobeOpenRules.status(item("Wreath", "Rare", true, 0))).to.equal("New!")
			expect(GlobeOpenRules.status(item("Wreath", "Rare", false, 10))).to.equal("+10 shards")
			local roll = {
				item("Wreath", "Rare", true, 0),
				item("ElfHat", "Epic", false, 25),
				item("SantaHat", "Rare", false, 10),
			}
			expect(GlobeOpenRules.shards(roll)).to.equal(35)
			expect(GlobeOpenRules.newCount(roll)).to.equal(1)
		end)

		it("glows in the best rarity of the roll", function()
			expect(GlobeOpenRules.best({})).to.equal("Rare")
			expect(GlobeOpenRules.best({ item("Wreath", "Rare", true, 0) })).to.equal("Rare")
			expect(GlobeOpenRules.best({
				item("Wreath", "Rare", true, 0),
				item("GingerbreadCounter", "Legendary", true, 0),
				item("ElfHat", "Epic", true, 0),
			})).to.equal("Legendary")
		end)

		it("lights more stars for a rarer item", function()
			expect(GlobeOpenRules.stars("Rare") < GlobeOpenRules.stars("Epic")).to.equal(true)
			expect(GlobeOpenRules.stars("Epic") < GlobeOpenRules.stars("Legendary")).to.equal(true)
		end)

		it("counts items only on rolls of more than one, which end on a summary", function()
			expect(GlobeOpenRules.counter(1, 1)).to.equal("")
			expect(GlobeOpenRules.counter(3, 10)).to.equal("3 of 10")
			expect(GlobeOpenRules.hasSummary(1)).to.equal(false)
			expect(GlobeOpenRules.hasSummary(5)).to.equal(true)
		end)

		it("lays every roll size out in at most two rows", function()
			for _, size in EventGachaRules.SIZES do
				local columns, rows = GlobeOpenRules.grid(size)
				expect(columns * rows >= size).to.equal(true)
				expect(rows <= 2).to.equal(true)
			end
		end)

		it("shakes wider towards the burst and starts with a soft glow", function()
			local early, late = 0, 0
			for step = 0, 100 do
				local t = step / 100 * GlobeOpenRules.SHAKE
				local tilt = math.abs(GlobeOpenRules.tilt(t))
				expect(tilt <= GlobeOpenRules.SHAKE_MAX + 1e-6).to.equal(true)
				if step < 30 then
					early = math.max(early, tilt)
				elseif step > 70 then
					late = math.max(late, tilt)
				end
			end
			expect(late > early).to.equal(true)
			expect(GlobeOpenRules.glow(0)).to.equal(0)
			expect(GlobeOpenRules.glow(GlobeOpenRules.SHAKE)).to.equal(1)
		end)

		it("gives a rarer item a longer look and keeps at most ten", function()
			expect(
				GlobeOpenRules.look(item("ElfHat", "Epic", true, 0))
					> GlobeOpenRules.look(item("Wreath", "Rare", true, 0))
			).to.equal(true)
			local many = {}
			for _ = 1, 14 do
				table.insert(many, item("Wreath", "Rare", false, 10))
			end
			expect(#GlobeOpenRules.clean(many)).to.equal(GlobeOpenRules.MAX)
		end)

		it(
			"plays only cues the game has, behind its own switch (globeChime, issue 3630)",
			function()
				expect(table.find(LiveFlags.KEYS, GlobeOpenRules.CHIME_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[GlobeOpenRules.CHIME_FLAG]).to.equal(true)
				local Client = game:GetService("StarterPlayer")
					:WaitForChild("StarterPlayerScripts")
					:WaitForChild("Client")
				local Cues = require(Client:WaitForChild("Audio"):WaitForChild("Cues")) :: any
				for _, cue in GlobeOpenRules.SOUNDS do
					expect(Cues[cue]).to.be.ok()
				end
				for _, rarity in EventGachaRules.RARITIES do
					local cue, pitch = GlobeOpenRules.itemSound(rarity)
					expect(Cues[cue]).to.be.ok()
					expect(pitch >= 1).to.equal(true)
				end
				local _, legendary = GlobeOpenRules.itemSound("Legendary")
				local _, rare = GlobeOpenRules.itemSound("Rare")
				expect(legendary > rare).to.equal(true)
			end
		)
	end)
end
