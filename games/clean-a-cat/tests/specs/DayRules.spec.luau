--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))

return function()
	local HOUR = 3600
	local DAY = 24 * HOUR
	-- 2026-12-03 00:00 UTC: 336 days after the epoch
	local MIDNIGHT = DayRules.EPOCH + 336 * DAY

	describe("DayRules (issue 1576)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DayRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, DayRules.FLAG) ~= nil).to.equal(true)
			expect(DayRules.current(MIDNIGHT, false)).to.equal(nil)
			expect(DayRules.current(MIDNIGHT, true) ~= nil).to.equal(true)
		end)

		it("runs an event for two hours of every three, from 00:00 UTC", function()
			expect(DayRules.EPOCH % DAY).to.equal(0)
			for cycle = 0, 7 do
				local start = MIDNIGHT + cycle * 3 * HOUR
				local first = DayRules.at(start)
				expect(first.event ~= nil).to.equal(true)
				expect(first.ends).to.equal(start + 2 * HOUR)
				expect(first.nextAt).to.equal(start + 3 * HOUR)
				-- the same event to its last second, then none
				local last = DayRules.at(start + 2 * HOUR - 1)
				expect(last.event).to.equal(first.event)
				local gap = DayRules.at(start + 2 * HOUR)
				expect(gap.event).to.equal(nil)
				expect(gap.ends).to.equal(nil)
				expect(gap.nextAt).to.equal(start + 3 * HOUR)
				expect(DayRules.at(start + 3 * HOUR - 1).event).to.equal(nil)
				-- what was promised as next is what comes
				expect(DayRules.at(start + 3 * HOUR).event).to.equal(first.next)
				expect(gap.next).to.equal(first.next)
			end
		end)

		it("runs a 15 minute event in every 20 minutes on the short cycle (dayCycle)", function()
			local cycle, on = DayRules.lengths(true)
			expect(cycle).to.equal(20 * 60)
			expect(on).to.equal(15 * 60)
			expect(select(1, DayRules.lengths(false))).to.equal(DayRules.CYCLE_SECONDS)
			expect(DAY % cycle).to.equal(0)
			for block = 0, 9 do
				local start = MIDNIGHT + block * cycle
				local first = DayRules.at(start, true)
				expect(first.event ~= nil).to.equal(true)
				expect(first.ends).to.equal(start + on)
				expect(first.nextAt).to.equal(start + cycle)
				expect(DayRules.at(start + on - 1, true).event).to.equal(first.event)
				local gap = DayRules.at(start + on, true)
				expect(gap.event).to.equal(nil)
				expect(gap.next).to.equal(first.next)
				expect(DayRules.at(start + cycle, true).event).to.equal(first.next)
				expect(DayRules.current(start, true, true)).to.equal(first.event)
				expect(DayRules.current(start + on, true, true)).to.equal(nil)
			end
			-- never the same event twice in a row on the short cycle either
			local before: string? = nil
			for block = 0, 500 do
				local event = DayRules.at(MIDNIGHT + block * cycle, true).event
				expect(event ~= before).to.equal(true)
				before = event
			end
		end)

		it(
			"nextStart is the first event to start after a moment (eventDing, issue 4028)",
			function()
				for _, short in { false, true } do
					local cycle, on = DayRules.lengths(short)
					for _, into in { 0, 1, on, cycle - 1 } do
						local found = DayRules.nextStart(MIDNIGHT + into, short, true)
						expect(found.start).to.equal(MIDNIGHT + cycle)
						expect(found.ends).to.equal(MIDNIGHT + cycle + on)
						expect(DayRules.at(found.start, short, true).event).to.equal(found.id)
					end
					-- a second before a start, that start is the next one
					expect(DayRules.nextStart(MIDNIGHT - 1, short).start).to.equal(MIDNIGHT)
				end
			end
		)

		it("gives every event once in each round and never the same twice in a row", function()
			local before: string? = nil
			local firsts: { [string]: number } = {}
			for round = -3, 2000 do
				local order = DayRules.order(round)
				expect(#order).to.equal(#DayRules.EVENTS)
				local seen: { [string]: boolean } = {}
				for _, id in order do
					expect(DayRules.clean(id)).to.equal(id)
					expect(seen[id]).to.equal(nil)
					seen[id] = true
					expect(id ~= before).to.equal(true)
					before = id
				end
				firsts[order[1]] = (firsts[order[1]] or 0) + 1
			end
			-- a shuffle, not one fixed order: every event opens a fair share of the rounds
			for _, entry in DayRules.EVENTS do
				expect((firsts[entry.id] or 0) > 300).to.equal(true)
			end
		end)

		it("picks by block the same way the rounds read", function()
			local block = DayRules.block(MIDNIGHT)
			expect(DayRules.startOf(block)).to.equal(MIDNIGHT)
			for offset = 0, 40 do
				local at = block + offset
				local round = math.floor(at / DayRules.ROUND)
				expect(DayRules.pick(at)).to.equal(
					DayRules.order(round)[at - round * DayRules.ROUND + 1]
				)
				expect(DayRules.pick(at) ~= DayRules.pick(at + 1)).to.equal(true)
			end
			-- before the epoch too (a wrong clock): still an event, never an error
			expect(DayRules.clean(DayRules.pick(-7)) ~= nil).to.equal(true)
		end)

		it("is the same for every server: the answer comes from the time alone", function()
			local a = DayRules.at(MIDNIGHT + 5000)
			local b = DayRules.at(MIDNIGHT + 5000.9)
			expect(a.event).to.equal(b.event)
			expect(a.ends).to.equal(b.ends)
			expect(a.next).to.equal(b.next)
		end)

		it("refuses an id it does not know", function()
			expect(DayRules.clean("LuckyDay")).to.equal("LuckyDay")
			expect(DayRules.clean("HelperRush")).to.equal(nil)
			expect(DayRules.clean(3)).to.equal(nil)
			expect(DayRules.clean(nil)).to.equal(nil)
			expect(DayRules.name("BigTips")).to.equal("Big Tips Day")
			expect(DayRules.name(nil)).to.equal(nil)
			expect(DayRules.isName("Bow Day")).to.equal(true)
			expect(DayRules.isName("Free Robux Day")).to.equal(false)
		end)

		it("Lucky Day doubles Rare and rarer and keeps the total at 100", function()
			expect(DayRules.rush("LuckyDay", nil)).to.equal(2)
			expect(DayRules.rush("BigTips", nil)).to.equal(1)
			expect(DayRules.rush(nil, nil)).to.equal(1)
			-- with a live event's rush the larger wins; they never multiply
			expect(DayRules.rush("LuckyDay", 2)).to.equal(2)
			expect(DayRules.rush(nil, 1.5)).to.equal(1.5)
			for tier = 1, #CatRules.TIERS do
				local plain = CatRules.chancesAt(tier, nil, nil)
				local lucky = CatRules.chancesAt(tier, nil, DayRules.rush("LuckyDay", nil))
				local total, rare, rareBefore = 0, 0, 0
				for index, rarity in CatRules.RARITIES do
					total += lucky[rarity]
					if index >= 3 then
						rare += lucky[rarity]
						rareBefore += plain[rarity]
					end
					expect(lucky[rarity] >= 0).to.equal(true)
				end
				expect(math.abs(total - 100) < 1e-6).to.equal(true)
				expect(math.abs(rare - 2 * rareBefore) < 1e-6).to.equal(true)
			end
		end)

		it("never lets the Rare and rarer share pass the cap", function()
			for tier = 1, #CatRules.TIERS do
				for _, rarer in { 0, 0.1, 0.2, 0.35, 0.5 } do
					local before = CatRules.chancesAt(tier, rarer, nil)
					local lucky = CatRules.chancesAt(tier, rarer, 2)
					local total, rare, rareBefore = 0, 0, 0
					for index, rarity in CatRules.RARITIES do
						total += lucky[rarity]
						if index >= 3 then
							rare += lucky[rarity]
							rareBefore += before[rarity]
						end
						expect(lucky[rarity] >= 0).to.equal(true)
					end
					expect(math.abs(total - 100) < 1e-6).to.equal(true)
					expect(rare <= CatRules.RUSH_CAP + 0.25).to.equal(true) -- tenths of a percent, rounded per rarity
					expect(rare >= rareBefore - 1e-6).to.equal(true)
				end
			end
			-- a share already at the cap gets no rush at all
			local full = { Common = 10, Uncommon = 20, Rare = 40, Epic = 20, Legendary = 10 }
			expect(CatRules.rushed(full, 2)).to.equal(full)
		end)

		it("Big Tips Day adds half the tip again, on a hand wash's tip only", function()
			expect(DayRules.tipExtra(10, "BigTips")).to.equal(5)
			expect(DayRules.tipExtra(7, "BigTips")).to.equal(4)
			expect(DayRules.tipExtra(0, "BigTips")).to.equal(0)
			expect(DayRules.tipExtra(10, "LuckyDay")).to.equal(0)
			expect(DayRules.tipExtra(10, nil)).to.equal(0)
			expect(DayRules.tipExtra(0 / 0, "BigTips")).to.equal(0)
		end)

		it("Bow Day pays the bow's coins again", function()
			expect(DayRules.bowExtra(6, "BowDay")).to.equal(6)
			expect(DayRules.bowExtra(0, "BowDay")).to.equal(0)
			expect(DayRules.bowExtra(6, "BigTips")).to.equal(0)
			expect(DayRules.bowExtra(6, nil)).to.equal(0)
		end)

		it("Quick Wash Day makes the hand a quarter quicker", function()
			expect(DayRules.handTimes("QuickWash")).to.equal(1.25)
			expect(DayRules.handTimes("BowDay")).to.equal(1)
			expect(DayRules.handTimes(nil)).to.equal(1)
			expect(DayRules.handTimes("anything")).to.equal(1)
		end)

		it("shows on the recap as its own line with the event's name", function()
			local pay = { coins = 20, tip = 10, stars = 1 }
			local recap = RecapRules.make("Muffin", pay, 0, 99, false, {
				day = 5,
				dayLine = DayRules.name("BigTips"),
			})
			local found = false
			for _, row in RecapRules.rows(recap) do
				if row.key == "day" then
					found = true
					expect(row.say).to.equal("Big Tips Day")
					expect(row.value).to.equal(5)
				end
			end
			expect(found).to.equal(true)
			local clean = RecapRules.clean(recap)
			expect(clean ~= nil).to.equal(true)
			expect((clean :: RecapRules.Recap).day).to.equal(5)
			-- words that are not an event's name are refused
			local bad = table.clone(recap) :: any
			bad.dayLine = "Free coins, tap here"
			expect(RecapRules.clean(bad)).to.equal(nil)
			-- and a recap with no day event has no such line
			for _, row in RecapRules.rows(RecapRules.make("Muffin", pay, 0, 99, false)) do
				expect(row.key ~= "day").to.equal(true)
			end
		end)
	end)

	describe("Speedy Build Day (issue 1994, switch buildDay)", function()
		-- the first Speedy Build Day block at or after `block`
		local function nextBuildBlock(block: number): number
			local at = block
			while DayRules.pick(at, true) ~= "BuildDay" do
				at += 1
			end
			return at
		end

		it("is off by default and only in the set with its switch", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DayRules.BUILD_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, DayRules.BUILD_FLAG) ~= nil).to.equal(true)
			expect(DayRules.clean("BuildDay")).to.equal("BuildDay")
			expect(DayRules.isName("Speedy Build Day")).to.equal(true)
			local block = DayRules.block(MIDNIGHT)
			for at = block, block + 40 do
				expect(DayRules.pick(at) ~= "BuildDay").to.equal(true)
			end
			-- with the switch each round of five has it once, and never twice in a row
			for round = 30, 40 do
				local order = DayRules.order(round, true)
				expect(#order).to.equal(5)
				expect(table.find(order, "BuildDay") ~= nil).to.equal(true)
			end
			for at = block, block + 40 do
				expect(DayRules.pick(at, true) ~= DayRules.pick(at + 1, true)).to.equal(true)
			end
		end)

		it("leaves a build's end time plain with either switch off", function()
			expect(DayRules.finishAt(MIDNIGHT, 600, false, false, true)).to.equal(MIDNIGHT + 600)
			expect(DayRules.finishAt(MIDNIGHT, 600, true, false, false)).to.equal(MIDNIGHT + 600)
		end)

		it("runs build time 5 times as fast inside the window", function()
			local block = nextBuildBlock(DayRules.block(MIDNIGHT))
			local start = DayRules.startOf(block)
			-- inside: an hour's build takes 12 minutes
			expect(DayRules.finishAt(start + 60, 3600, true, false, true)).to.equal(
				start + 60 + 720
			)
			-- a build longer than the window: the window's 2 hours count as 10, the rest is plain
			local ends = start + 2 * HOUR
			expect(DayRules.finishAt(start, 12 * HOUR, true, false, true)).to.equal(ends + 2 * HOUR)
			-- started before the window: plain up to it, then quick
			expect(DayRules.finishAt(start - 600, 600 + 3600, true, false, true)).to.equal(
				start + 720
			)
			-- one that ends before the window comes is plain
			expect(DayRules.finishAt(start - 600, 300, true, false, true)).to.equal(start - 300)
			-- in the gap after the window: plain
			expect(DayRules.finishAt(ends + 60, 600, true, false, true)).to.equal(ends + 660)
		end)

		it("counts every window ahead of a long build, also on the short cycle", function()
			for _, short in { false, true } do
				local cycle, on = DayRules.lengths(short)
				local first = nextBuildBlock(DayRules.block(MIDNIGHT, short))
				local second = nextBuildBlock(first + 1)
				local start = DayRules.startOf(first, short)
				local secondStart = DayRules.startOf(second, short)
				-- the work in both windows plus the plain time between them, plus one minute more
				local between = secondStart - (start + on)
				local work = on * 5 + between + on * 5 + 60
				local ends = DayRules.finishAt(start, work, true, short, true)
				expect(ends).to.equal(secondStart + on + 60)
				expect(ends < start + work).to.equal(true)
				expect(cycle > on).to.equal(true)
			end
		end)
	end)
end
