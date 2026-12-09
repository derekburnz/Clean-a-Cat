--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

return function()
	describe("BubbleRules list", function()
		it("has one entry per id, each with words that fit a short card", function()
			local ids: { [string]: boolean } = {}
			for _, b in BubbleRules.BUBBLES do
				expect(ids[b.id]).to.equal(nil)
				ids[b.id] = true
				expect(#b.title > 0 and #b.title <= 24).to.equal(true)
				expect(#b.line > 0 and #b.line <= 40).to.equal(true)
				expect(BubbleRules.get(b.id)).to.equal(b)
			end
			expect(#BubbleRules.IDS).to.equal(#BubbleRules.BUBBLES + #BubbleRules.MARKS)
			for id, words in BubbleRules.WORDS do
				expect(BubbleRules.get(id) ~= nil).to.equal(true)
				expect(#words[1] > 0 and #words[1] <= 24).to.equal(true)
				expect(#words[2] > 0 and #words[2] <= 40).to.equal(true)
			end
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BubbleRules.FLAG]).to.equal(true)
		end)

		it(
			"fits a title on one line, steps down a little, then wraps at full size (issue 1182)",
			function()
				local function measure(text: string, size: number): number
					return #text * size * 0.5 -- a fake font: each letter half its size wide
				end
				-- 24 letters at 26 px: 312 wide, 330.7 with the slack
				expect(select(1, BubbleRules.fitTitle(string.rep("a", 24), 26, 400, measure))).to.equal(
					26
				)
				expect(select(2, BubbleRules.fitTitle(string.rep("a", 24), 26, 400, measure))).to.equal(
					1
				)
				-- at 24 px it is 288 wide, 305.3 with the slack: one step down fits a 310 px box
				local size, lines = BubbleRules.fitTitle(string.rep("a", 24), 26, 310, measure)
				expect(size).to.equal(24)
				expect(lines).to.equal(1)
				-- the iPhone 7's 166 px box: two lines at the full size
				size, lines = BubbleRules.fitTitle("Bring the cat to the tub", 26, 166, measure)
				expect(size).to.equal(26)
				expect(lines).to.equal(2)
				expect(LiveFlags.OFF_BY_DEFAULT[BubbleRules.TITLE_FLAG]).to.equal(true)
			end
		)

		it("gives a new save an empty list", function()
			expect(next(SaveSchema.template(0).bubbles)).to.equal(nil)
		end)
	end)

	describe("BubbleRules.OPENING", function()
		it("names only known bubbles", function()
			for id in BubbleRules.OPENING do
				expect(BubbleRules.get(id)).never.to.equal(nil)
			end
		end)
	end)

	describe("BubbleRules.pick", function()
		it("shows nothing when nothing is due", function()
			expect(BubbleRules.pick({}, {})).to.equal(nil)
		end)

		it("shows the first due bubble in list order", function()
			local b = BubbleRules.pick({ build = true, newSoap = true }, {})
			expect(b and b.id).to.equal("newSoap")
		end)

		it("never shows a bubble this save already showed", function()
			local b = BubbleRules.pick({ build = true, newSoap = true }, { newSoap = true })
			expect(b and b.id).to.equal("build")
			expect(BubbleRules.pick({ openSpa = true }, { openSpa = true })).to.equal(nil)
		end)
	end)

	describe("BubbleRules seen list", function()
		it("keeps only known ids set to true", function()
			local seen =
				BubbleRules.cleanSeen({ openSpa = true, build = false, nope = true, [1] = true })
			expect(seen.openSpa).to.equal(true)
			expect(seen.build).to.equal(nil)
			expect(seen.nope).to.equal(nil)
			expect(next(BubbleRules.cleanSeen("broken"))).to.equal(nil)
		end)

		it("packs and unpacks the attribute", function()
			local text = BubbleRules.pack({ build = true, openSpa = true })
			expect(text).to.equal("openSpa,build")
			local back = BubbleRules.unpack(text)
			expect(back and back.openSpa).to.equal(true)
			expect(back and back.build).to.equal(true)
			expect(BubbleRules.pack({})).to.equal("")
			-- (moreArrow) a mark that is not a bubble is kept and read back the same way, and never shows as one
			local marked = BubbleRules.unpack(BubbleRules.pack({ moreTray = true }))
			expect(marked ~= nil and marked.moreTray == true).to.equal(true)
			expect(BubbleRules.get("moreTray")).to.equal(nil)
			expect(BubbleRules.cleanSeen({ moreTray = true }).moreTray).to.equal(true)
		end)

		it("reads no list before the save loads, and drops unknown ids", function()
			expect(BubbleRules.unpack(nil)).to.equal(nil)
			local back = BubbleRules.unpack("nope,,firstCustomer")
			expect(back and back.firstCustomer).to.equal(true)
			expect(back and back.nope).to.equal(nil)
		end)

		it(
			"with contextAsks: cuts announcements, renames guide cards and adds the new ones",
			function()
				local function on(flag: string): boolean
					return flag == BubbleRules.CONTEXT_FLAG
				end
				local none: { [string]: boolean } = {}
				expect(BubbleRules.pick({ openSpa = true }, none, on)).to.equal(nil)
				expect(BubbleRules.pick({ stationReady = true }, none, on)).to.equal(nil)
				expect(BubbleRules.pick({ quests = true }, none, on)).to.equal(nil)
				expect((BubbleRules.pick({ openSpa = true }, none) :: any).id).to.equal("openSpa")
				local first = BubbleRules.pick({ firstCustomer = true }, none, on) :: any
				expect(first.title).to.equal("Bring the cat to the tub")
				expect(first.showMe).to.equal(true)
				for _, id in { "special", "crate", "hireJo" } do
					expect(BubbleRules.pick({ [id] = true }, none)).to.equal(nil)
					expect((BubbleRules.pick({ [id] = true }, none, on) :: any).id).to.equal(id)
					expect(BubbleRules.pick({ [id] = true }, { [id] = true }, on)).to.equal(nil)
				end
			end
		)
	end)

	describe("BubbleRules.stay (showLit, issue 1811)", function()
		it("keeps a Show me card up 20 s with the switch on, and never shortens a stay", function()
			local function on(flag: string): boolean
				return flag == BubbleRules.STAY_FLAG
			end
			local function off(_flag: string): boolean
				return false
			end
			expect(BubbleRules.STAY_FLAG).to.equal("showLit")
			expect(table.find(LiveFlags.KEYS, BubbleRules.STAY_FLAG)).to.be.ok()
			expect(BubbleRules.stay(true, 6, on)).to.equal(20)
			expect(BubbleRules.stay(true, 6, off)).to.equal(6)
			expect(BubbleRules.stay(true, 6)).to.equal(6)
			expect(BubbleRules.stay(false, 6, on)).to.equal(6) -- an "OK!" card goes with the next cat as before
			expect(BubbleRules.stay(true, 30, on)).to.equal(30)
		end)
	end)

	describe("BubbleRules quick tips (sudsQuickTip, issue 2595)", function()
		local function on(flag: string): boolean
			return flag == BubbleRules.QUICK_FLAG or flag == BubbleRules.STAY_FLAG
		end
		local function off(_flag: string): boolean
			return false
		end

		it("ships behind its own switch, off by default", function()
			expect(BubbleRules.QUICK_FLAG).to.equal("sudsQuickTip")
			expect(table.find(LiveFlags.KEYS, BubbleRules.QUICK_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BubbleRules.QUICK_FLAG]).to.equal(true)
		end)

		it("says OK on a trail card and keeps Show me only where it opens a window", function()
			local first = BubbleRules.get("firstCustomer") :: BubbleRules.Bubble
			expect(BubbleRules.asQuick(first, false, off)).to.equal(first)
			expect(BubbleRules.asQuick(first, false)).to.equal(first)
			local quick = BubbleRules.asQuick(first, false, on)
			expect(quick.showMe).to.equal(false)
			expect(quick.title).to.equal(first.title)
			expect(quick.picture).to.equal(BubbleRules.PICTURES.firstCustomer)
			local soap = BubbleRules.get("newSoap") :: BubbleRules.Bubble
			expect(BubbleRules.asQuick(soap, true, on).showMe).to.equal(true)
			local ok = BubbleRules.get("stationReady") :: BubbleRules.Bubble
			expect(BubbleRules.asQuick(ok, true, on).showMe).to.equal(false)
			local own = table.clone(first) :: BubbleRules.Bubble
			own.button = "Sure!"
			expect(BubbleRules.asQuick(own, false, on)).to.equal(own)
		end)

		it("gives every card a picture, only with the switch on", function()
			for id in BubbleRules.PICTURES do
				expect(BubbleRules.get(id) ~= nil).to.equal(true)
			end
			for _, b in BubbleRules.BUBBLES do
				expect(BubbleRules.asQuick(b, false, on).picture).to.be.ok()
				expect(BubbleRules.asQuick(b, false, off).picture).to.equal(nil)
			end
		end)

		it("keeps a quick OK card up only the usual time", function()
			local first = BubbleRules.get("firstCustomer") :: BubbleRules.Bubble
			local quick = BubbleRules.asQuick(first, false, on)
			expect(BubbleRules.stay(quick.showMe, 6, on)).to.equal(6)
			expect(BubbleRules.QUICK_SECONDS > 0).to.equal(true)
		end)
	end)
end
