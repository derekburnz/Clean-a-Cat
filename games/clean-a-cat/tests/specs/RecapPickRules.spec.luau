--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))

local function card(place: number, cat: string, dirt: number?, isNew: boolean?): RecapPickRules.Card
	return { place = place, cat = cat, rarity = "Common", dirt = dirt, isNew = isNew == true }
end

local function always(_place: number): boolean
	return true
end

return function()
	describe("RecapPickRules", function()
		it("is off by default (issue 3195)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapPickRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapPickRules.FLAG) ~= nil).to.equal(true)
		end)

		it("needs its own switch and every switch it stands on", function()
			local on: { [string]: boolean } = { [RecapPickRules.FLAG] = true }
			for _, name in RecapPickRules.NEEDS do
				on[name] = true
				expect(table.find(LiveFlags.KEYS, name) ~= nil).to.equal(true)
			end
			local function isOn(name: string): boolean
				return on[name] == true
			end
			expect(RecapPickRules.on(isOn)).to.equal(true)
			on.nextCatCarry = false
			expect(RecapPickRules.on(isOn)).to.equal(false)
			on.nextCatCarry = true
			on[RecapPickRules.FLAG] = false
			expect(RecapPickRules.on(isOn)).to.equal(false)
		end)

		it("shows the cats behind the front one, front first, three at most", function()
			local cards = {
				card(4, "Patches"),
				card(1, "Muffin"),
				card(2, "Tux", 4, true),
				card(3, "Cotton", 2),
				card(5, "Toffee"),
			}
			local pickable = { [2] = true, [3] = true, [4] = true, [5] = true }
			local faces = RecapPickRules.faces(cards, pickable, always)
			expect(#faces).to.equal(3)
			expect(faces[1].cat).to.equal("Tux")
			expect(faces[1].dirt).to.equal(4) -- its level 4 picture
			expect(faces[1].isNew).to.equal(true)
			expect(faces[2].cat).to.equal("Cotton")
			expect(faces[3].cat).to.equal("Patches")
		end)

		it("shows nothing with one cat waiting or before a customer was served", function()
			expect(#RecapPickRules.faces({ card(1, "Muffin") }, { [1] = true }, always)).to.equal(0)
			expect(#RecapPickRules.faces({}, {}, always)).to.equal(0)
			-- no place pickable yet (QueueViewRules.canPick: nobody served)
			expect(#RecapPickRules.faces({ card(1, "Muffin"), card(2, "Tux") }, {}, always)).to.equal(
				0
			)
		end)

		it(
			"leaves out a cat still in its crate, and every cat when the counter is unknown",
			function()
				local cards = { card(1, "Muffin"), card(2, "Tux"), card(3, "Cotton") }
				local pickable = { [2] = true, [3] = true }
				local faces = RecapPickRules.faces(cards, pickable, function(place: number): boolean
					return place ~= 2
				end)
				expect(#faces).to.equal(1)
				expect(faces[1].cat).to.equal("Cotton")
				expect(#RecapPickRules.faces(cards, pickable, nil)).to.equal(0)
			end
		)

		it("keeps every face a real tap size at the smallest screen scale", function()
			expect(RecapPickRules.FACE * 0.75 >= 44).to.equal(true)
		end)

		it(
			"draws a row where it fits, a column where the room is narrow, fewer faces last",
			function()
				local function tall(_width: number): number
					return 1000
				end
				local row = RecapPickRules.pill(3, false)
				local column = RecapPickRules.pill(3, true)
				local out = RecapPickRules.GEM_OUT.X
				local wide = RecapPickRules.layout(3, row.X + out, tall)
				expect(wide.count).to.equal(3)
				expect(wide.upright).to.equal(false)
				local narrow = RecapPickRules.layout(3, row.X + out - 1, tall)
				expect(narrow.count).to.equal(3)
				expect(narrow.upright).to.equal(true)
				-- a column of three is too tall: two in a column
				local short = RecapPickRules.layout(
					3,
					column.X + out,
					function(_width: number): number
						return column.Y + RecapPickRules.SAY_ROOM - 1
					end
				)
				expect(short.count).to.equal(2)
				expect(short.upright).to.equal(true)
				-- no room at all: no pill
				expect(RecapPickRules.layout(3, 20, tall).count).to.equal(0)
				expect(RecapPickRules.layout(0, 1000, tall).count).to.equal(0)
			end
		)

		it("has a tight look for the small phones that is still a tap size (issue 3202)", function()
			local tight = RecapPickRules.TIGHT
			expect(tight.face * 0.75 >= RecapPickRules.TAP).to.equal(true)
			expect(RecapPickRules.tightFits(0.75)).to.equal(true)
			expect(RecapPickRules.tightFits(0.7)).to.equal(false)
			expect(RecapPickRules.look(true)).to.equal(tight)
			expect(RecapPickRules.look(nil)).to.equal(RecapPickRules.FULL)
			expect(RecapPickRules.FULL.face).to.equal(RecapPickRules.FACE)
			-- the gem under one face and the star over the next never meet, in a row or a column
			expect(tight.gemOut.Y + tight.gemEdge + tight.newOut < tight.gap).to.equal(true)
			-- 667 x 375: 82 design px beside the card and 211 under its X held no full face; two tight ones fit
			local function under(_width: number): number
				return 211
			end
			expect(RecapPickRules.layout(3, 82, under).count).to.equal(0)
			local small = RecapPickRules.layout(3, 82, under, true)
			expect(small.count).to.equal(2)
			expect(small.upright).to.equal(true)
			expect(small.tight).to.equal(true)
			local column = RecapPickRules.pill(2, true, true)
			expect(column.X + tight.gemOut.X <= 82).to.equal(true)
			expect(column.Y + tight.sayRoom <= 211).to.equal(true)
			expect(RecapPickRules.faceAt(2, true, true).Y).to.equal(
				tight.pad.Y + tight.face + tight.gap
			)
			local faces: { RecapPickRules.Face } = {
				{ place = 2, cat = "Toffee", rarity = "Common", dirt = 2, isNew = false },
			}
			expect(
				RecapPickRules.key(faces, { count = 1, upright = true, tight = true })
					~= RecapPickRules.key(faces, { count = 1, upright = true })
			).to.equal(true)
		end)

		it("places the faces inside the pill with the gap between them", function()
			local step = RecapPickRules.FACE + RecapPickRules.GAP
			expect(RecapPickRules.faceAt(1, false).X).to.equal(RecapPickRules.PAD.X)
			expect(RecapPickRules.faceAt(3, false).X).to.equal(RecapPickRules.PAD.X + 2 * step)
			expect(RecapPickRules.faceAt(3, true).Y).to.equal(RecapPickRules.PAD.Y + 2 * step)
			local row = RecapPickRules.pill(3, false)
			expect(RecapPickRules.faceAt(3, false).X + RecapPickRules.FACE + RecapPickRules.PAD.X).to.equal(
				row.X
			)
		end)

		it("walks to the cat tapped, also after the line moved up", function()
			local pick = { place = 3, cat = "Tux" }
			local line: { RecapPickRules.Seen } = {
				{ place = 1, kind = "Muffin" },
				{ place = 2, kind = "Cotton" },
				{ place = 3, kind = "Tux" },
			}
			expect(RecapPickRules.resolve(pick, line)).to.equal(3)
			-- the cat ahead left: Tux stepped up to place 2
			local moved: { RecapPickRules.Seen } =
				{ { place = 1, kind = "Muffin" }, { place = 2, kind = "Tux" } }
			expect(RecapPickRules.resolve(pick, moved)).to.equal(2)
			-- two of a kind: the one at the place tapped, else the nearest
			local twins: { RecapPickRules.Seen } =
				{ { place = 2, kind = "Tux" }, { place = 4, kind = "Tux" } }
			expect(RecapPickRules.resolve({ place = 4, cat = "Tux" }, twins)).to.equal(4)
			expect(RecapPickRules.resolve({ place = 5, cat = "Tux" }, twins)).to.equal(4)
			-- the cat left: nil, so the walk takes the front cat
			local gone: { RecapPickRules.Seen } = { { place = 1, kind = "Muffin" } }
			expect(RecapPickRules.resolve(pick, gone)).to.equal(nil)
		end)

		it("names a drawn pill by its faces and shape", function()
			local faces = RecapPickRules.faces(
				{ card(1, "Muffin"), card(2, "Tux", 4), card(3, "Cotton") },
				{ [2] = true, [3] = true },
				always
			)
			local row = RecapPickRules.key(faces, { count = 2, upright = false })
			expect(row).to.equal(RecapPickRules.key(faces, { count = 2, upright = false }))
			expect(row ~= RecapPickRules.key(faces, { count = 2, upright = true })).to.equal(true)
			expect(row ~= RecapPickRules.key(faces, { count = 1, upright = false })).to.equal(true)
			faces[1].dirt = 3
			expect(row ~= RecapPickRules.key(faces, { count = 2, upright = false })).to.equal(true)
		end)
	end)
end
