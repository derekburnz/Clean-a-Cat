--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))

local LATE = 3600 -- seconds of play well past the first minutes

return function()
	describe("HeartRules", function()
		it("gives long bars in the first minutes and rarity bars after", function()
			expect(HeartRules.lasts("Cotton", 0)).to.equal(240)
			expect(HeartRules.lasts("Starcoat", 599)).to.equal(240)
			expect(HeartRules.lasts("Cotton", LATE)).to.equal(150)
			expect(HeartRules.lasts("Tux", LATE)).to.equal(140)
			expect(HeartRules.lasts("Marble", LATE)).to.equal(120)
			expect(HeartRules.lasts("LilacCloud", LATE)).to.equal(100)
			expect(HeartRules.lasts("Starcoat", LATE)).to.equal(90)
			expect(HeartRules.lasts("Nobody", LATE)).to.equal(150)
		end)

		it("drains the bar and empties it at the end", function()
			expect(HeartRules.left(100, 150, 100)).to.equal(1)
			expect(HeartRules.left(100, 150, 175)).to.equal(0.5)
			expect(HeartRules.left(100, 150, 400)).to.equal(0)
			expect(HeartRules.left(100, 0, 400)).to.equal(1) -- a bar of no length shows full
		end)

		it("never lets a cat leave in the first ten minutes of play", function()
			expect(HeartRules.gone(0, 150, 151, 599)).to.equal(false)
			expect(HeartRules.shown(0, 150, 151, 599)).to.equal(HeartRules.SLIVER)
			expect(HeartRules.gone(0, 150, 151, LATE)).to.equal(true)
			expect(HeartRules.gone(0, 150, 149, LATE)).to.equal(false)
			expect(HeartRules.shown(0, 150, 151, LATE)).to.equal(0)
			expect(HeartRules.gone(0, 0, 999, LATE)).to.equal(false)
		end)

		it("gives a sliver bar a grumpy bar's worth back when the first minutes end", function()
			local since = HeartRules.graceSince(0, 150, 400)
			expect(math.abs(HeartRules.left(since, 150, 400) - HeartRules.GRUMPY_AT) < 1e-9).to.equal(
				true
			)
			expect(HeartRules.gone(since, 150, 400, LATE)).to.equal(false)
			expect(HeartRules.gone(since, 150, 400 + 150 * HeartRules.GRUMPY_AT + 0.01, LATE)).to.equal(
				true
			)
			expect(HeartRules.graceSince(100, 150, 120)).to.equal(100) -- a fuller bar keeps its start
			-- each place after the first waits RELEASE_STAGGER seconds longer
			local second = HeartRules.graceSince(0, 150, 400, 2)
			local third = HeartRules.graceSince(0, 150, 400, 3)
			expect(second - since).to.equal(HeartRules.RELEASE_STAGGER)
			expect(third - since).to.equal(2 * HeartRules.RELEASE_STAGGER)
		end)

		it("spaces bars that start together so they end RELEASE_STAGGER apart", function()
			expect(HeartRules.spacedSince(100, 150, nil)).to.equal(100) -- the front starts now
			-- three bars rolled in the same second: each ends a stagger after the one ahead
			local first = HeartRules.spacedSince(100, 150, nil)
			local second = HeartRules.spacedSince(100, 150, first + 150)
			local third = HeartRules.spacedSince(100, 150, second + 150)
			expect(second + 150 - (first + 150)).to.equal(HeartRules.RELEASE_STAGGER)
			expect(third + 150 - (second + 150)).to.equal(HeartRules.RELEASE_STAGGER)
			expect(HeartRules.left(third, 150, 100)).to.equal(1) -- a later start shows full
			-- a bar ahead that ends well before this one changes nothing
			expect(HeartRules.spacedSince(100, 150, 120)).to.equal(100)
			-- a shorter bar behind a long one waits until it would end after it
			expect(HeartRules.spacedSince(100, 90, 100 + 240)).to.equal(
				100 + 240 + HeartRules.RELEASE_STAGGER - 90
			)
		end)

		it("spreads bars only where two would end together (barSpread, issue 2000)", function()
			local gap = HeartRules.RELEASE_STAGGER
			expect(HeartRules.spreadSince(100, 150, {})).to.equal(100) -- the front starts now
			-- three bars rolled in the same second end a stagger apart, as with spacedSince
			local first = HeartRules.spreadSince(100, 150, {})
			local second = HeartRules.spreadSince(100, 150, { first + 150 })
			local third = HeartRules.spreadSince(100, 150, { first + 150, second + 150 })
			expect(second - first).to.equal(gap)
			expect(third - second).to.equal(gap)
			-- a short bar behind a long one starts now: it ends long before it, so nobody leaves together
			expect(HeartRules.spreadSince(100, 60, { 100 + 240 })).to.equal(100)
			expect(HeartRules.left(100, 60, 130)).to.equal(0.5) -- and it drains from the first second
			-- a long bar behind a short one starts now too
			expect(HeartRules.spreadSince(100, 240, { 100 + 60 })).to.equal(100)
			-- an end just inside the stagger of another, before or after it, moves to a stagger past it
			expect(HeartRules.spreadSince(100, 150, { 260 })).to.equal(260 + gap - 150)
			expect(HeartRules.spreadSince(100, 150, { 240 })).to.equal(240 + gap - 150)
			-- exactly a stagger apart is clear
			expect(HeartRules.spreadSince(100, 150, { 250 + gap })).to.equal(100)
			expect(HeartRules.spreadSince(100, 150, { 250 - gap })).to.equal(100)
			-- never before now, and never later than a stagger a bar in the line
			local ends = { 250, 250 + gap, 250 + 2 * gap, 250 + 3 * gap, 250 + 4 * gap }
			local late = HeartRules.spreadSince(100, 150, ends)
			expect(late).to.equal(100 + 5 * gap)
			-- whatever order the line's bars come in
			expect(HeartRules.spreadSince(100, 150, { 250 + 2 * gap, 250, 250 + gap })).to.equal(
				100 + 3 * gap
			)
		end)

		it("starts a bar now and makes it longer instead of late (barsMove, issue 4183)", function()
			local gap = HeartRules.RELEASE_STAGGER
			expect(HeartRules.spreadLasts(100, 69, {})).to.equal(69) -- the front keeps its length
			-- three Commons rolled in the same second: each starts now, and they still end a stagger apart
			local first = HeartRules.spreadLasts(100, 69, {})
			local second = HeartRules.spreadLasts(100, 69, { 100 + first })
			local third = HeartRules.spreadLasts(100, 69, { 100 + first, 100 + second })
			expect(second - first).to.equal(gap)
			expect(third - second).to.equal(gap)
			-- each ends at the moment spreadSince's late start ended it, so nobody leaves sooner or together
			local late = HeartRules.spreadSince(100, 69, { 100 + first, 100 + second })
			expect(100 + third).to.equal(late + 69)
			-- and it drains from its first second, where the late bar stood full
			expect(HeartRules.left(100, third, 110) < 1).to.equal(true)
			expect(HeartRules.left(late, 69, 110)).to.equal(1)
			-- a bar that ends clear of the others keeps its length
			expect(HeartRules.spreadLasts(100, 46, { 100 + 69 })).to.equal(46)
			-- never shorter than its own length, whatever the line holds
			expect(HeartRules.spreadLasts(100, 69, { 20, 100, 169, 400 }) >= 69).to.equal(true)
		end)

		it("runs every rarity's bar 30% faster (barsFaster, issue 4183)", function()
			expect(HeartRules.lasts("Cotton", LATE, true, true)).to.equal(69)
			expect(HeartRules.lasts("Tux", LATE, true, true)).to.equal(65)
			expect(HeartRules.lasts("Marble", LATE, true, true)).to.equal(58)
			expect(HeartRules.lasts("LilacCloud", LATE, true, true)).to.equal(50)
			expect(HeartRules.lasts("Starcoat", LATE, true, true)).to.equal(46)
			expect(HeartRules.lasts("Cotton", 0, true, true)).to.equal(185) -- the first minutes too
			-- every bar is 1.3 times as fast, to the second
			for _, name in { "Cotton", "Tux", "Marble", "LilacCloud", "Starcoat" } do
				local was = HeartRules.lasts(name, LATE, true)
				local now = HeartRules.lasts(name, LATE, true, true)
				expect(math.abs(was / now - HeartRules.FAST_TIMES) < 0.02).to.equal(true)
			end
			-- a special visitor's bar too (Derek, 2026-12-23: "rush a special its fine"), and the first one's
			expect(HeartRules.lasts("Prism", LATE, true, true)).to.equal(185)
			expect(HeartRules.lasts("Prism", 0, true, true)).to.equal(185)
			expect(HeartRules.lasts("Prism", LATE, true)).to.equal(240)
			expect(HeartRules.faster(HeartRules.SECONDS.Special)).to.equal(185)
			expect(HeartRules.faster(HeartRules.FIRST_SPECIAL_SECONDS)).to.equal(462)
			-- off: as before
			expect(HeartRules.lasts("Cotton", LATE, true)).to.equal(90)
			expect(HeartRules.lasts("Cotton", LATE, true, false)).to.equal(90)
			-- before NO_LEAVE_BEFORE a faster bar still stops at the sliver and nobody leaves
			expect(HeartRules.shown(0, 185, 400, 400)).to.equal(HeartRules.SLIVER)
			expect(HeartRules.gone(0, 185, 400, 400)).to.equal(false)
		end)

		it("gives the early bonus only in the first tenth of the bar", function()
			expect(HeartRules.early(0, 150, 15)).to.equal(true)
			expect(HeartRules.early(0, 150, 16)).to.equal(false)
		end)

		it("grades the wash by seconds per hand step", function()
			expect(HeartRules.grade(24, 2)).to.equal(3) -- 12 s a step or less
			expect(HeartRules.grade(25, 2)).to.equal(2)
			expect(HeartRules.grade(40, 2)).to.equal(2) -- 20 s a step or less
			expect(HeartRules.grade(41, 2)).to.equal(1)
			expect(HeartRules.grade(108, 9)).to.equal(3)
			expect(HeartRules.grade(3, 2)).to.equal(1) -- under 2 s a step is not a hand wash
		end)

		it("pays base x stars x early x dirt, one line each, adding up", function()
			-- tuning.md's worked example: an Uncommon at level 3, 3 stars, picked early: 15 x 1.2 x 1.25 x 1.6 = 36
			local pay = HeartRules.pay("Tux", { grade = 3, early = true, dirt = 3 })
			expect(pay.coins).to.equal(36)
			expect(pay.base + pay.speed + pay.early + pay.dirt).to.equal(36)
			expect(pay.speed).to.equal(3)
			expect(pay.tip).to.equal(3)
			expect(pay.grade).to.equal(3)
			local slow = HeartRules.pay("Cotton", { grade = 1, early = false })
			expect(slow.coins).to.equal(10) -- a slow wash is never a cut
			expect(slow.speed).to.equal(0)
			expect(slow.early).to.equal(0)
			expect(slow.dirt).to.equal(0)
			expect(HeartRules.pay("Cotton", { grade = 2, early = false }).speed).to.equal(1)
			local plain = HeartRules.pay("Cotton", { early = false })
			expect(plain.coins).to.equal(10)
		end)

		it("reads a card's bar from the network", function()
			local heart = HeartRules.cleanHeart({ 100, 150, 0, 0 })
			expect(heart).never.to.equal(nil)
			local h = heart :: HeartRules.Heart
			expect(HeartRules.fill(h, 175)).to.equal(0.5)
			expect(HeartRules.fill({ since = 0, lasts = 150, stops = true, paused = false }, 999)).to.equal(
				HeartRules.SLIVER
			)
			expect(HeartRules.fill({ since = 0, lasts = 150, stops = false, paused = true }, 999)).to.equal(
				1
			)
			expect(HeartRules.cleanHeart({ "x", 150 })).to.equal(nil)
			expect(HeartRules.cleanHeart({ 1, -1 })).to.equal(nil)
			expect(HeartRules.cleanHeart(5)).to.equal(nil)
			local hearts = QueueViewRules.cleanHearts({ { 1, 150, 0, 0 }, "bad", { 2, 140, 1, 0 } })
			expect(hearts[1].lasts).to.equal(150)
			expect(hearts[2]).to.equal(nil)
			expect(hearts[3].stops).to.equal(true)
			local cards = QueueViewRules.cards({ "Cotton", "Cotton" }, {}, {}, nil, nil, hearts)
			expect((cards[1].heart :: HeartRules.Heart).lasts).to.equal(150)
			expect(cards[2].heart).to.equal(nil)
		end)

		it("lists each multiplier on its own recap line", function()
			local recap = RecapRules.make(
				"Tux",
				{ coins = 15, tip = 3, stars = 1 },
				0,
				0,
				false,
				{ speed = 3, early = 4, dirt = 14, grade = 3 }
			)
			expect(RecapRules.total(recap)).to.equal(39)
			local keys = {}
			for _, row in RecapRules.rows(recap) do
				table.insert(keys, row.key)
			end
			expect(table.concat(keys, ",")).to.equal("wash,speed,early,dirt,tip")
			local back = RecapRules.clean(recap) :: RecapRules.Recap
			expect(back.dirt).to.equal(14)
			expect(back.grade).to.equal(3)
			local old = RecapRules.clean({
				cat = "Tux",
				rarity = "Uncommon",
				coins = 15,
				tip = 3,
				bonus = 0,
				stars = 1,
			})
			expect((old :: RecapRules.Recap).speed).to.equal(0)
			expect(RecapRules.clean({
				cat = "Tux",
				rarity = "Uncommon",
				coins = 15,
				tip = 3,
				bonus = 0,
				stars = 1,
				speed = -4,
			})).to.equal(nil)
		end)
	end)
	describe("benchSix and washPause (issue 1247)", function()
		it(
			"gives shorter bars after the first minutes with short on, and the same ones before",
			function()
				local after = HeartRules.FIRST_MINUTES + 1
				expect(HeartRules.lasts("Ginger", after, true)).to.equal(
					HeartRules.SHORT_SECONDS.Common
				)
				expect(HeartRules.lasts("Ginger", after, false)).to.equal(HeartRules.SECONDS.Common)
				expect(HeartRules.lasts("Ginger", 0, true)).to.equal(
					HeartRules.FIRST_MINUTES_SECONDS
				)
			end
		)
		it("shows a held bar at its frozen share whatever the time", function()
			local heart = HeartRules.cleanHeart({ 0, 100, 0, 0, 0.4 }) :: any
			expect(heart.frozen).to.equal(0.4)
			expect(HeartRules.fill(heart, 10)).to.equal(0.4)
			expect(HeartRules.fill(heart, 1000)).to.equal(0.4)
		end)
		it("reads a bar with no fifth field as running", function()
			local heart = HeartRules.cleanHeart({ 0, 100, 0, 0 }) :: any
			expect(heart.frozen).to.equal(nil)
			expect(math.abs(HeartRules.fill(heart, 50) - 0.5) < 1e-9).to.equal(true)
		end)
		it(
			"holds the bars only 20 s after the last wash input and 120 s per cat (washPause cap)",
			function()
				expect(HeartRules.holds(100, 90, 0, 50)).to.equal(true)
				expect(HeartRules.holds(100, 79, 0, 50)).to.equal(false)
				expect(HeartRules.holds(100, nil, 0, 85)).to.equal(true) -- no input yet: the hold's start counts
				expect(HeartRules.holds(100, nil, 0, 70)).to.equal(false)
				expect(HeartRules.holds(100, 99, 119, 0)).to.equal(true)
				expect(HeartRules.holds(100, 99, 120, 0)).to.equal(false)
			end
		)
		it(
			"holds up to 240 s per cat while input keeps coming, and still lets go 20 s after the last (holdWhileWashing)",
			function()
				expect(HeartRules.holds(300, 295, 180, 0, true)).to.equal(true) -- past 120 s, still washing
				expect(HeartRules.holds(300, 295, 180, 0, false)).to.equal(false) -- switch off: the old cap
				expect(HeartRules.holds(300, 299, 239, 0, true)).to.equal(true)
				expect(HeartRules.holds(300, 299, 240, 0, true)).to.equal(false) -- the long cap
				expect(HeartRules.holds(300, 279, 60, 0, true)).to.equal(false) -- idle tub: the line moves
				expect(HeartRules.holds(100, nil, 0, 70, true)).to.equal(false) -- no input since the hold began
			end
		)
		it("lets a wash go 30 s idle in place of 20 with holdPauses, the caps unchanged", function()
			local idle = HeartRules.PAUSE_IDLE
			expect(HeartRules.holds(300, 275, 60, 0, true, idle)).to.equal(true) -- 25 s since a press
			expect(HeartRules.holds(300, 275, 60, 0, true)).to.equal(false) -- switch off: 20 s
			expect(HeartRules.holds(300, 269, 60, 0, true, idle)).to.equal(false) -- 31 s idle: the line moves
			expect(HeartRules.holds(300, 299, 240, 0, true, idle)).to.equal(false) -- the long cap still holds
		end)
		it("lets only a bar on its last bit run out through a hold (emptyLeaves)", function()
			expect(HeartRules.runsOut(0, 100, 94)).to.equal(false) -- 6% left: held as before
			expect(HeartRules.runsOut(0, 100, 96)).to.equal(true)
			expect(HeartRules.runsOut(0, 100, 99.8)).to.equal(true) -- drawn as 0
			expect(HeartRules.runsOut(0, 100, 130)).to.equal(true)
			expect(HeartRules.runsOut(50, 100, 40)).to.equal(false) -- starts later: full
			expect(HeartRules.runsOut(0, 0, 40)).to.equal(false) -- no bar (its cat is already taken)
		end)
		it("names the phase of the spa between washes (holdPauses)", function()
			expect(HeartRules.phase(false, nil, nil)).to.equal("none")
			expect(HeartRules.phase(true, "door", "dirty")).to.equal("door")
			expect(HeartRules.phase(true, "arms", "dirty")).to.equal("arms")
			expect(HeartRules.phase(true, nil, "done")).to.equal("done")
			expect(HeartRules.phase(true, nil, "dirty")).to.equal("wash")
			expect(HeartRules.phase(true, nil, "clean")).to.equal("wash")
		end)
		it("holds each pause 45 s at most, join 60 s until the first take (holdPauses)", function()
			expect(HeartRules.holdsPause("done", 44, true)).to.equal(true) -- the recap is up
			expect(HeartRules.holdsPause("done", 45, true)).to.equal(false) -- an idle recap lets the line move
			expect(HeartRules.holdsPause("door", 44, true)).to.equal(true)
			expect(HeartRules.holdsPause("arms", 45, true)).to.equal(false)
			expect(HeartRules.holdsPause("none", 59, false)).to.equal(true) -- join, before the first take
			expect(HeartRules.holdsPause("door", 59, false)).to.equal(true)
			expect(HeartRules.holdsPause("door", 60, false)).to.equal(false)
			expect(HeartRules.holdsPause("none", 50, true)).to.equal(false) -- after a take: the usual cap
			expect(HeartRules.holdsPause("wash", 0, true)).to.equal(false) -- the wash has its own rule
		end)
	end)
end
