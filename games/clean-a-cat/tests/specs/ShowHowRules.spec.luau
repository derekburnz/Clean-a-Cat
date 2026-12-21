--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShowHowRules = require(Shared:WaitForChild("ShowHowRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("ShowHowRules (issue 1232)", function()
		it("waits longer once the step has begun, and never while a finger is down", function()
			expect(ShowHowRules.due("dirty", 0, false, false, 3.9)).to.equal(false)
			expect(ShowHowRules.due("dirty", 0, false, false, 4)).to.equal(true)
			expect(ShowHowRules.due("clean", 0, true, false, 5)).to.equal(false)
			expect(ShowHowRules.due("clean", 0, true, false, 6)).to.equal(true)
			expect(ShowHowRules.due("styled", 0, false, true, 60)).to.equal(false)
		end)

		it("shows only the steps it has a motion for", function()
			expect(ShowHowRules.due(nil, 0, false, false, 60)).to.equal(false)
			expect(ShowHowRules.due("fluffed", 0, false, false, 60)).to.equal(false)
			expect(ShowHowRules.due("done", 0, false, false, 60)).to.equal(false)
		end)

		it("moves in circles, strokes down and taps", function()
			local a = ShowHowRules.at("circles", 0)
			local b = ShowHowRules.at("circles", 0.55)
			expect(math.abs(a.X + b.X) < 0.01).to.equal(true) -- half a loop is the other side
			local top, pressedTop = ShowHowRules.at("strokes", 0)
			local low = ShowHowRules.at("strokes", 0.69)
			expect(low.Y > top.Y).to.equal(true)
			expect(pressedTop).to.equal(1)
			local _, lifted = ShowHowRules.at("strokes", 0.85)
			expect(lifted).to.equal(0)
			local _, down = ShowHowRules.at("tap", 0.45)
			local _, up = ShowHowRules.at("tap", 0.1)
			expect(down).to.equal(1)
			expect(up).to.equal(0)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.FLAG]).to.equal(true)
		end)

		it("hides under an open window only with showHowClear on (issue 1375)", function()
			expect(table.find(LiveFlags.KEYS, ShowHowRules.CLEAR_FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.CLEAR_FLAG]).to.equal(true)
			expect(ShowHowRules.covered(true, true)).to.equal(true)
			expect(ShowHowRules.covered(true, false)).to.equal(false)
			expect(ShowHowRules.covered(false, true)).to.equal(false)
		end)
	end)

	describe("the shared minigame hint (stepHint, issue 1521)", function()
		it("has its own switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, ShowHowRules.HINT_FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.HINT_FLAG]).to.equal(true)
		end)

		it("names every wash minigame, the bath as its lather and its rinse", function()
			expect(ShowHowRules.game("dirty", "scrub")).to.equal("dirty")
			expect(ShowHowRules.game("clean", "brush")).to.equal("clean")
			expect(ShowHowRules.game("bath", "lather")).to.equal("lather")
			expect(ShowHowRules.game("bath", "rinse")).to.equal("rinse")
			expect(ShowHowRules.game("bath", nil)).to.equal("bath")
			expect(ShowHowRules.game("claws", "claws")).to.equal("claws")
			expect(ShowHowRules.game("fluffed", nil)).to.equal("fluffed")
			expect(ShowHowRules.game("styled", nil)).to.equal("styled")
			expect(ShowHowRules.game("done", nil)).to.equal(nil)
			expect(ShowHowRules.game("waiting", nil)).to.equal(nil)
			expect(ShowHowRules.game(nil, "rinse")).to.equal(nil)
		end)

		it(
			"has a motion for every minigame and short words for each one a player is told about",
			function()
				for _, game in { "dirty", "clean", "lather", "rinse", "claws", "fluffed", "styled" } do
					expect(type(ShowHowRules.HINT_MOTION[game])).to.equal("string")
					local say = ShowHowRules.SAY[game]
					expect(type(say)).to.equal("string")
					expect(#say > 0 and #say <= 28).to.equal(true)
				end
				expect(ShowHowRules.HINT_MOTION.fluffed).to.equal("drag")
				expect(#ShowHowRules.SAY_BOW_TAP <= 28).to.equal(true)
			end
		)

		it(
			"shows almost at once the first time, and after a few idle seconds from then on",
			function()
				expect(ShowHowRules.hintDue("dirty", false, ShowHowRules.MEET_WAIT - 0.1, false)).to.equal(
					false
				)
				expect(ShowHowRules.hintDue("dirty", false, ShowHowRules.MEET_WAIT, false)).to.equal(
					true
				)
				expect(ShowHowRules.hintDue("dirty", true, ShowHowRules.MEET_WAIT, false)).to.equal(
					false
				)
				expect(ShowHowRules.hintDue("dirty", true, ShowHowRules.IDLE_WAIT, false)).to.equal(
					true
				)
				expect(ShowHowRules.MEET_WAIT <= 1).to.equal(true)
				expect(ShowHowRules.IDLE_WAIT >= 2 and ShowHowRules.IDLE_WAIT <= 4).to.equal(true)
			end
		)

		it("never shows while the player is busy, or where there is no minigame", function()
			expect(ShowHowRules.hintDue("claws", true, 60, true)).to.equal(false)
			expect(ShowHowRules.hintDue("fluffed", false, 60, true)).to.equal(false)
			expect(ShowHowRules.hintDue(nil, false, 60, false)).to.equal(false)
			expect(ShowHowRules.hintDue("done", false, 60, false)).to.equal(false)
			expect(ShowHowRules.hintDue("dirty", false, 0 / 0, false)).to.equal(false)
		end)

		it("drags from the bow to the cat: press, carry, let go, lift", function()
			local share, pressed = ShowHowRules.drag(0)
			expect(share).to.equal(0)
			expect(pressed).to.equal(0)
			local last = 0
			for step = 1, 18 do
				local s = ShowHowRules.drag(step * 0.1)
				expect(s >= last - 1e-9).to.equal(true) -- never backwards within one drag
				expect(s >= 0 and s <= 1).to.equal(true)
				last = s
			end
			local mid, held = ShowHowRules.drag(0.8)
			expect(mid > 0 and mid < 1).to.equal(true)
			expect(held).to.equal(1) -- the bow is held all the way over
			local atCat, lifted = ShowHowRules.drag(1.8)
			expect(atCat).to.equal(1)
			expect(lifted).to.equal(0)
			expect(ShowHowRules.drag(0 / 0)).to.equal(0)
		end)

		it(
			"puts the words under the spot, over it at the bottom of the screen, and never off a side",
			function()
				local view = Vector2.new(844, 390)
				local size = Vector2.new(220, 36)
				local under = ShowHowRules.wordsAt(Vector2.new(422, 150), 80, size, view, 10)
				expect(under.Y).to.equal(230)
				expect(under.X).to.equal(422)
				-- the bow sits at 78 percent of the height: under it is off the screen, so the words go over it
				local over = ShowHowRules.wordsAt(Vector2.new(422, 304), 80, size, view, 10)
				expect(over.Y).to.equal(224)
				local left = ShowHowRules.wordsAt(Vector2.new(20, 150), 80, size, view, 10)
				expect(left.X - size.X / 2 >= 10).to.equal(true)
				local right = ShowHowRules.wordsAt(Vector2.new(840, 150), 80, size, view, 10)
				expect(right.X + size.X / 2 <= view.X - 10).to.equal(true)
				local top =
					ShowHowRules.wordsAt(Vector2.new(422, 20), 80, size, Vector2.new(844, 90), 10)
				expect(top.Y - size.Y / 2 >= 10).to.equal(true)
			end
		)
	end)
	describe("first time ever on the save (firstPointer, issue 1583)", function()
		it("reads the steps a save has started; no string means the server keeps none", function()
			local list = ShowHowRules.metList("scrub,brush,bow")
			expect(list.scrub).to.equal(true)
			expect(list.bow).to.equal(true)
			expect(list.rinse).to.equal(nil)
			expect(next(ShowHowRules.metList(""))).to.equal(nil)
			expect(ShowHowRules.metList(nil)).to.equal(nil)
			expect(ShowHowRules.metList(7)).to.equal(nil)
		end)
		it("every minigame with a hint has a save id the server takes", function()
			for game in ShowHowRules.HINT_MOTION do
				local id = ShowHowRules.STEP_ID[game]
				expect(type(id)).to.equal("string")
				expect(string.match(id, "^%l%a+$") ~= nil).to.equal(true)
				expect(#id <= 24).to.equal(true)
			end
			for id in ShowHowRules.TASK_SAY do
				expect(string.match(id, "^%l%a+$") ~= nil).to.equal(true)
			end
		end)
		it("a step the save has started is known in a new session; a new one is not", function()
			local list = ShowHowRules.metList("scrub")
			expect(ShowHowRules.known("scrub", list, false)).to.equal(true)
			expect(ShowHowRules.known("brush", list, false)).to.equal(false)
			expect(ShowHowRules.known("brush", list, true)).to.equal(true)
			-- no list: the per session rule
			expect(ShowHowRules.known("scrub", nil, false)).to.equal(false)
			expect(ShowHowRules.known("scrub", nil, true)).to.equal(true)
		end)
		it("tells the server once, and only about a step the save lacks", function()
			local list = ShowHowRules.metList("scrub")
			expect(ShowHowRules.tell("brush", list, false)).to.equal(true)
			expect(ShowHowRules.tell("brush", list, true)).to.equal(false)
			expect(ShowHowRules.tell("scrub", list, false)).to.equal(false)
			expect(ShowHowRules.tell("brush", nil, false)).to.equal(false)
			expect(ShowHowRules.tell(nil, list, false)).to.equal(false)
		end)
		it("a task's pointer shows only for a task the save never started", function()
			local list = ShowHowRules.metList("takeCat")
			expect(ShowHowRules.taskDue("tip", list, ShowHowRules.MEET_WAIT)).to.equal(true)
			expect(ShowHowRules.taskDue("tip", list, 600)).to.equal(true)
			expect(ShowHowRules.taskDue("tip", list, 0)).to.equal(false)
			expect(ShowHowRules.taskDue("takeCat", list, 60)).to.equal(false)
			expect(ShowHowRules.taskDue("tip", nil, 60)).to.equal(false)
			expect(ShowHowRules.taskDue("dance", list, 60)).to.equal(false)
			expect(ShowHowRules.taskDue(nil, list, 60)).to.equal(false)
		end)
	end)

	describe("ShowHowRules fit (hintOnCat, issue 2385)", function()
		-- every frame of `motion` played at `spot` and `size`, as ShowHow draws it, between `lo` and `hi`
		local function inside(
			motion: string,
			spot: Vector2,
			size: number,
			lo: Vector2,
			hi: Vector2
		): boolean
			for t = 0, 1.2, 0.02 do
				local at = spot + (ShowHowRules.at(motion, t) :: Vector2) * size
				if
					at.X < lo.X - 1e-6
					or at.X > hi.X + 1e-6
					or at.Y < lo.Y - 1e-6
					or at.Y > hi.Y + 1e-6
				then
					return false
				end
			end
			return true
		end

		it("reaches as far as the motion plays", function()
			for _, motion in { "circles", "strokes", "tap" } do
				local lo, hi = ShowHowRules.reach(motion)
				expect(inside(motion, Vector2.zero, 1, lo, hi)).to.equal(true)
			end
		end)

		it(
			"keeps a scrub round a mud patch on the cat's edge on the cat, on three phones",
			function()
				-- the cat's box on the screen in the wash view (the gate's WashHints scenes): phone, small phone, Galaxy A06
				for _, cat in
					{
						{ Vector2.new(366, 81), Vector2.new(477, 235) },
						{ Vector2.new(280, 76), Vector2.new(386, 224) },
						{ Vector2.new(304, 63), Vector2.new(400, 196) },
					}
				do
					local safeMin, safeMax = Vector2.new(30, 30), Vector2.new(800, 300)
					local lo, hi = ShowHowRules.area(cat[1], cat[2], safeMin, safeMax)
					for _, motion in { "circles", "strokes" } do
						for _, mark in
							{
								cat[1],
								cat[2],
								Vector2.new(cat[1].X, cat[2].Y),
								(cat[1] + cat[2]) / 2,
							}
						do
							local spot, size = ShowHowRules.fit(motion, mark, 97.5, lo, hi)
							expect(inside(motion, spot, size, cat[1], cat[2])).to.equal(true)
							expect(size >= 97.5 * ShowHowRules.FIT_LEAST).to.equal(true)
						end
					end
				end
			end
		)

		it("leaves a motion that fits where it is, at its size", function()
			local spot, size = ShowHowRules.fit(
				"circles",
				Vector2.new(200, 200),
				50,
				Vector2.zero,
				Vector2.new(400, 400)
			)
			expect(spot).to.equal(Vector2.new(200, 200))
			expect(size).to.equal(50)
		end)

		it(
			"keeps the cat's box inside the safe area, and falls back to the safe area alone",
			function()
				local safeMin, safeMax = Vector2.new(0, 0), Vector2.new(300, 200)
				local lo, hi = ShowHowRules.area(
					Vector2.new(-100, 50),
					Vector2.new(100, 250),
					safeMin,
					safeMax
				)
				expect(lo.X).to.equal(0)
				expect(hi.Y).to.equal(200)
				local a, b = ShowHowRules.area(nil, nil, safeMin, safeMax)
				expect(a).to.equal(safeMin)
				expect(b).to.equal(safeMax)
				local c, d = ShowHowRules.area(
					Vector2.new(400, 400),
					Vector2.new(500, 500),
					safeMin,
					safeMax
				)
				expect(c).to.equal(safeMin)
				expect(d).to.equal(safeMax)
			end
		)

		it("moves a tap or a drag end that is off the screen back in", function()
			local lo, hi = Vector2.new(20, 20), Vector2.new(820, 300)
			expect(ShowHowRules.keepIn(Vector2.new(-50, 400), lo, hi)).to.equal(
				Vector2.new(20, 300)
			)
			expect(ShowHowRules.keepIn(Vector2.new(100, 100), lo, hi)).to.equal(
				Vector2.new(100, 100)
			)
			expect(ShowHowRules.keepIn(Vector2.new(5, 5), Vector2.new(10, 10), Vector2.new(0, 0))).to.equal(
				Vector2.new(5, 5)
			)
		end)
	end)

	describe("ShowHowRules.clearAll (hintClear, issue 3706)", function()
		local AREA = Vector2.new(749, 330)
		local JUMP = { min = Vector2.new(654, 240), max = Vector2.new(724, 310) }
		-- the left quick menu: Helpers over Pets, a column of buttons
		local HELPERS = { min = Vector2.new(10, 120), max = Vector2.new(60, 170) }
		local PETS = { min = Vector2.new(10, 176), max = Vector2.new(60, 226) }
		local SIZE = Vector2.new(150, 30)
		local function crosses(at: Vector2, zone: { min: Vector2, max: Vector2 }): boolean
			local half = SIZE / 2
			return at.X + half.X + 8 > zone.min.X
				and at.X - half.X - 8 < zone.max.X
				and at.Y + half.Y + 8 > zone.min.Y
				and at.Y - half.Y - 8 < zone.max.Y
		end

		it("leaves words that cross nothing where they are", function()
			local at = Vector2.new(400, 200)
			expect(ShowHowRules.clearAll(at, SIZE, { JUMP, HELPERS, PETS }, AREA, 10, 8)).to.equal(
				at
			)
		end)

		it("moves words off a column of buttons onto a spot that crosses none of them", function()
			local at = Vector2.new(90, 172) -- over Helpers and Pets both
			local moved = ShowHowRules.clearAll(at, SIZE, { JUMP, HELPERS, PETS }, AREA, 10, 8)
			expect(moved).never.to.equal(at)
			for _, zone in { JUMP, HELPERS, PETS } do
				expect(crosses(moved, zone)).to.equal(false)
			end
			expect(moved.X - SIZE.X / 2 >= 10 - 0.5).to.equal(true)
		end)

		it("moves words off the jump button", function()
			local moved = ShowHowRules.clearAll(
				Vector2.new(659, 261),
				SIZE,
				{ JUMP, HELPERS, PETS },
				AREA,
				10,
				8
			)
			expect(crosses(moved, JUMP)).to.equal(false)
		end)
	end)

	describe("ShowHowRules.clearOf (hintClearControls, issue 3005)", function()
		-- Studio's iPhone 14 under the top bar (749 x 330): the jump button 654..724 x 240..310
		local AREA = Vector2.new(749, 330)
		local JUMP = { min = Vector2.new(654, 240), max = Vector2.new(724, 310) }
		local STICK = { min = Vector2.new(0, 150), max = Vector2.new(200, 330) }
		local SIZE = Vector2.new(150, 30)

		it("leaves words that cross no control where they are", function()
			local at = Vector2.new(400, 200)
			expect(ShowHowRules.clearOf(at, SIZE, { JUMP, STICK }, AREA, 10, 8)).to.equal(at)
		end)

		it("moves words off the jump button by the least way", function()
			-- "Put the cat in the tub" at x 591..727, y 254..269 in Studio
			local at = Vector2.new(659, 261)
			local moved = ShowHowRules.clearOf(at, SIZE, { JUMP, STICK }, AREA, 10, 8)
			expect(moved).never.to.equal(at)
			local half = SIZE / 2
			local crosses = moved.X + half.X + 8 > JUMP.min.X
				and moved.X - half.X - 8 < JUMP.max.X
				and moved.Y + half.Y + 8 > JUMP.min.Y
				and moved.Y - half.Y - 8 < JUMP.max.Y
			expect(crosses).to.equal(false)
			expect(moved.Y - half.Y >= 10 - 0.5).to.equal(true)
			expect(moved.X + half.X <= AREA.X - 10 + 0.5).to.equal(true)
		end)

		it("moves words off the thumbstick", function()
			local at = Vector2.new(120, 200)
			local moved = ShowHowRules.clearOf(at, SIZE, { JUMP, STICK }, AREA, 10, 8)
			expect(
				moved.Y + SIZE.Y / 2 + 8 <= STICK.min.Y + 0.5
					or moved.X - SIZE.X / 2 - 8 >= STICK.max.X - 0.5
			).to.equal(true)
		end)

		it("estimates the controls for a phone and a tablet", function()
			local phone = ShowHowRules.touchZones(AREA)
			expect(#phone).to.equal(2)
			expect(phone[2].min).to.equal(Vector2.new(654, 240))
			expect(phone[2].max).to.equal(Vector2.new(724, 310))
			local tablet = ShowHowRules.touchZones(Vector2.new(1180, 762))
			expect(tablet[2].max - tablet[2].min).to.equal(Vector2.new(120, 120))
		end)
	end)
end
