--!strict
return function()
	local AdventRules = require(game:GetService("ReplicatedStorage").Shared.AdventRules)
	local AdventViewRules = require(game:GetService("ReplicatedStorage").Shared.AdventViewRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)

	local DAY = 86400
	local START = ChristmasRules.START

	describe("AdventViewRules (advent, issue 2337)", function()
		it(
			"offers the calendar with both switches before the start, never after the end",
			function()
				expect(AdventViewRules.offered(true, true, START - 4 * DAY)).to.equal(true)
				expect(AdventViewRules.offered(true, true, START + DAY)).to.equal(true)
				expect(AdventViewRules.offered(true, true, ChristmasRules.FINISH)).to.equal(false)
				expect(AdventViewRules.offered(false, true, START + DAY)).to.equal(false)
				expect(AdventViewRules.offered(true, false, START + DAY)).to.equal(false)
			end
		)

		it("opens no door before the start, whatever the card shows", function()
			local before = START - 4 * DAY
			expect(AdventViewRules.early(before)).to.equal(true)
			expect(AdventViewRules.early(START)).to.equal(false)
			local running = AdventRules.running(true, true, before)
			expect(running).to.equal(false)
			expect(AdventRules.today({}, before, running)).to.equal(nil)
			for door = 1, AdventRules.DOORS do
				expect(AdventRules.canOpen(door, {}, before, running)).to.equal(nil)
				expect(AdventRules.state(door, {}, before, running) ~= "today").to.equal(true)
			end
		end)

		it(
			"says when it opens, then today's door, then the next door's time, then all done",
			function()
				local soon = AdventViewRules.headline("Dec 12, 10:00 AM", nil, nil)
				expect(soon.kind).to.equal("soon")
				expect(soon.text).to.equal("Opens Dec 12, 10:00 AM")
				local ready = AdventViewRules.headline(nil, 15, "7:00 PM")
				expect(ready.kind).to.equal("ready")
				expect(ready.text).to.equal("Door 15 is ready!")
				expect(AdventViewRules.headline(nil, nil, "7:00 PM").text).to.equal(
					"Next door 7:00 PM"
				)
				expect(AdventViewRules.headline(nil, nil, nil).kind).to.equal("done")
			end
		)

		it("names the oldest waiting door first with adventOldest (issue 3289)", function()
			-- 16 December 13:00 UTC with adventTwoDays: doors 15 and 16 both wait, 14 is missed
			local at = AdventRules.DECEMBER_1 + 15 * DAY + 13 * 3600
			local doors = AdventRules.doors({ 12, 13 }, at, true, true)
			expect(AdventViewRules.ready(doors, true)).to.equal(15)
			expect(AdventViewRules.ready(doors, false)).to.equal(16) -- as before
			expect(AdventViewRules.ready(doors, true)).to.equal(
				AdventRules.today({ 12, 13 }, at, true, true)
			)
			local after = AdventRules.doors({ 12, 13, 15 }, at, true, true)
			expect(AdventViewRules.ready(after, true)).to.equal(16)
			local done = AdventRules.doors({ 12, 13, 15, 16 }, at, true, true)
			expect(AdventViewRules.ready(done, true)).to.equal(nil)
			expect(AdventViewRules.ready({}, true)).to.equal(nil)
		end)

		it("finds the doors that just opened, for the pop", function()
			local at = AdventRules.DECEMBER_1 + 14 * DAY + 9 * 3600
			local before = AdventRules.doors({ 12, 13 }, at, true)
			local after = AdventRules.doors({ 12, 13, 15 }, at, true)
			local fresh = AdventViewRules.newlyOpened(before, after)
			expect(#fresh).to.equal(1)
			expect(fresh[1]).to.equal(15)
			expect(#AdventViewRules.newlyOpened({}, after)).to.equal(0)
		end)

		it("lays every door out whole on a phone held sideways (issue 2484)", function()
			-- 667 by 375 at the smallest scale (0.75): a short screen; doors of 64 px (48 real) or 59 (44 real)
			local phone = AdventViewRules.layout(24, 809, 180, 6, 64, 59, true)
			expect(phone.scrolls).to.equal(false)
			expect(phone.columns).to.equal(12)
			expect(phone.side >= 59).to.equal(true)
			expect(phone.width <= 809).to.equal(true)
			local calm = AdventViewRules.layout(24, 809, 208, 6, 64, 59, true)
			expect(calm.scrolls).to.equal(false)
			expect(calm.height <= 208).to.equal(true)
			expect(calm.side >= 59).to.equal(true)
			expect(calm.width <= 809).to.equal(true)
			-- a desktop keeps big doors, eight across in three lines
			local desk = AdventViewRules.layout(24, 692, 380, 10, 48, 44, false)
			expect(desk.scrolls).to.equal(false)
			expect(desk.columns).to.equal(8)
			expect(desk.side >= 48).to.equal(true)
			-- a tall screen keeps six across in four lines
			local tall = AdventViewRules.layout(24, 692, 600, 10, 48, 44, false)
			expect(tall.columns).to.equal(6)
		end)
		describe("AdventViewRules.look (adventLook, issue 3506)", function()
			it("heaps one, two or three coins by the prize", function()
				expect(AdventViewRules.look(1, false).icon).to.equal("Coins") -- 150
				expect(AdventViewRules.look(1, false).count).to.equal(1)
				expect(AdventViewRules.look(5, false).count).to.equal(2) -- 250
				expect(AdventViewRules.look(11, false).count).to.equal(2) -- 350
				expect(AdventViewRules.look(17, false).count).to.equal(3) -- 400
				expect(AdventViewRules.look(22, false).count).to.equal(3) -- 500
			end)

			it("never uses a picture with words on it, so nothing reads as a boost", function()
				for door = 1, AdventRules.DOORS do
					for _, snow in { false, true } do
						local look = AdventViewRules.look(door, snow)
						expect(string.find(look.icon, "ShopCoins", 1, true)).to.equal(nil)
						expect(
							look.extra == nil
								or string.find(look.extra, "ShopCoins", 1, true) == nil
						).to.equal(true)
					end
				end
			end)

			it("shows a door's second prize", function()
				expect(AdventViewRules.look(12, false).extra).to.equal("SupplySoap")
				expect(AdventViewRules.look(23, false).extra).to.equal("SupplySoap")
				expect(AdventViewRules.look(12, true).extra).to.equal("CrateSnow")
				expect(AdventViewRules.look(22, true).extra).to.equal("CrateSnow")
				expect(AdventViewRules.look(22, false).extra).to.equal(nil)
				expect(AdventViewRules.look(24, false).icon).to.equal("Star")
				expect(AdventViewRules.look(24, false).extra).to.equal("Coins")
			end)

			it(
				"gives no two neighbouring doors one colour at six, eight or twelve across",
				function()
					for _, across in AdventViewRules.COLUMN_CHOICES do
						for door = 1, AdventRules.DOORS do
							local mine = AdventViewRules.look(door, false).colour
							if door % across ~= 0 and door < AdventRules.DOORS then
								expect(AdventViewRules.look(door + 1, false).colour ~= mine).to.equal(
									true
								)
							end
							if door + across <= AdventRules.DOORS then
								expect(AdventViewRules.look(door + across, false).colour ~= mine).to.equal(
									true
								)
							end
						end
					end
				end
			)
		end)

		describe("adventSnappy (issue 3578)", function()
			it("adds pending doors until their time passes", function()
				local out = AdventViewRules.merge({ 12, 14 }, { [13] = 10, [15] = 4 }, 5)
				expect(table.concat(out, ",")).to.equal("12,13,14")
				expect(table.concat(AdventViewRules.merge({}, { [13] = 10 }, 10), ",")).to.equal("")
				expect(table.concat(AdventViewRules.merge({ 13 }, { [13] = 10 }, 1), ",")).to.equal(
					"13"
				)
			end)

			it("says when the card draws the same", function()
				local at = AdventRules.DECEMBER_1 + 19 * 86400 + 9 * 3600
				local a = AdventRules.doors({ 12 }, at, true)
				local b = AdventRules.doors({ 12 }, at, true)
				local c = AdventRules.doors({ 12, 20 }, at, true)
				expect(AdventViewRules.same(a, b, { "7:00 PM" }, { "7:00 PM" })).to.equal(true)
				expect(AdventViewRules.same(a, c, {}, {})).to.equal(false)
				expect(AdventViewRules.same(a, b, { "7:00 PM" }, { "8:00 PM" })).to.equal(false)
				expect(AdventViewRules.same(a, {}, {}, {})).to.equal(false)
			end)
		end)

		describe("adventHidden (issue 3579)", function()
			it("hides every door not opened, only with the switch on", function()
				local at = AdventRules.DECEMBER_1 + 19 * 86400 + 9 * 3600
				for _, d in AdventRules.doors({ 12 }, at, true) do
					expect(AdventViewRules.hides(d, true)).to.equal(d.state ~= "open")
					expect(AdventViewRules.hides(d, false)).to.equal(false)
				end
			end)
		end)
	end)

	describe("AdventViewRules.paint (adventCalm, issue 4008)", function()
		-- 22 December 22:22 UTC, 5:22 PM Eastern: Derek's picture, by the Eastern date (adventToday)
		local at = AdventRules.DECEMBER_1 + 21 * DAY + 22 * 3600 + 22 * 60
		local span: AdventRules.Span = "eastern"

		local function painted(opened: { number }, calm: boolean): { string }
			local out: { string } = {}
			for _, d in AdventRules.doors(opened, at, true, span) do
				out[d.door] = AdventViewRules.paint(d, calm)
			end
			return out
		end

		it("paints no door to come as ready once today's is opened", function()
			local out = painted({ 22 }, true)
			expect(out[21]).to.equal("missed")
			expect(out[22]).to.equal("open")
			expect(out[23]).to.equal("later")
			expect(out[24]).to.equal("later")
		end)

		it("paints only today's door as ready while it waits", function()
			for door, paint in painted({}, true) do
				expect(paint == "ready").to.equal(door == 22)
			end
		end)

		it("keeps door 24 gold and the rest festive with the switch off", function()
			local out = painted({ 22 }, false)
			expect(out[23]).to.equal("shut")
			expect(out[24]).to.equal("star")
		end)
	end)

	describe("AdventViewRules.biggest", function()
		it("takes the count whose doors come out biggest, not the first that fits", function()
			-- a PC board 1208 across and 480 down: twelve across fit first, eight across give bigger doors
			local lay = AdventViewRules.biggest(24, 1208, 480, 10, 37, false)
			assert(lay, "a layout")
			expect(lay.columns).to.equal(8)
			expect(lay.side).to.equal(140)
			expect(lay.scrolls).to.equal(false)
			expect(lay.height <= 480).to.equal(true)
		end)

		it(
			"skips six across on a short screen and gives nil when no doors reach the least side",
			function()
				local lay = AdventViewRules.biggest(24, 1208, 2000, 10, 37, true)
				assert(lay, "a layout")
				expect(lay.columns).to.equal(8)
				expect(AdventViewRules.biggest(24, 300, 100, 10, 60, false)).to.equal(nil)
			end
		)
	end)
end
