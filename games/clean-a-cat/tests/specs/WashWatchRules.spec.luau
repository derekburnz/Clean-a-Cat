--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WashWatchRules = require(Shared:WaitForChild("WashWatchRules"))

local TUB = Vector3.new(100, 0, -40)

local function wash(): WashWatchRules.Wash
	return {
		id = 3,
		cat = "CleanACat_Cat_LilacCloud_Dirty_Sit",
		dirt = 2,
		at = TUB + Vector3.new(0, 2, 0),
		look = Vector3.new(0, 0, 1),
		scale = 1.25,
		spot = TUB,
		facing = Vector3.new(1, 0, 0),
		eye = TUB + Vector3.new(0, 5, 9),
		view = Vector3.new(0, -0.6, -0.8),
		stage = "bath",
		plan = { "bath", "claws", "perfume" },
		bar = "bath",
		fill = 0.4567,
		tool = "CleanACat_Tool_Shower",
		aim = Vector2.new(0.2, -0.1),
		down = true,
		beat = TUB + Vector3.new(0, 3, 0),
		beatIn = 0.35,
		left = true,
	}
end

return function()
	describe("WashWatchRules (issue 4754)", function()
		it("is behind a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WashWatchRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, WashWatchRules.FLAG) ~= nil).to.equal(true)
		end)

		it("reads back what it packed", function()
			local sent = wash()
			local got = WashWatchRules.read(WashWatchRules.pack(sent), TUB) :: WashWatchRules.Wash
			expect(got ~= nil).to.equal(true)
			for key, value in sent :: any do
				local back = (got :: any)[key]
				if key == "plan" then
					expect(table.concat(back, " ")).to.equal("bath claws perfume")
				elseif key == "fill" then
					expect(back).to.equal(0.457)
				elseif typeof(value) == "Vector3" then
					expect((back - value).Magnitude < 1e-4).to.equal(true)
				else
					expect(back).to.equal(value)
				end
			end
		end)

		it("reads a wash with no bar, tool, pointer, circle or later step", function()
			local sent = wash()
			sent.plan = {}
			sent.bar, sent.tool, sent.aim, sent.beat = nil, nil, nil, nil
			sent.down = false
			local got = WashWatchRules.read(WashWatchRules.pack(sent), TUB) :: WashWatchRules.Wash
			expect(got ~= nil).to.equal(true)
			expect(#got.plan).to.equal(0)
			expect(got.bar).to.equal(nil)
			expect(got.tool).to.equal(nil)
			expect(got.aim).to.equal(nil)
			expect(got.beat).to.equal(nil)
		end)

		it(
			"carries what is on the cat, and nothing of it with that switch off (issue 4755)",
			function()
				local sent = wash()
				local bare =
					WashWatchRules.read(WashWatchRules.pack(sent), TUB) :: WashWatchRules.Wash
				expect(bare.looks == nil and bare.foam == nil and bare.bow == nil).to.equal(true)
				sent.looks = {
					mud = { 0, 1 },
					tangles = 1,
					claws = 2,
					wet = 1,
					swept = 0,
					sparkled = 0,
					brush = 0,
					brushed = 0,
					water = 0,
					shaking = false,
				}
				sent.foam = {
					all = false,
					list = { { id = 4, group = 2, at = Vector3.yAxis, size = 0.5 } },
				}
				sent.bow = "BowPinkGolden"
				sent.bowAt = TUB + Vector3.new(1, 3, 0)
				local got =
					WashWatchRules.read(WashWatchRules.pack(sent), TUB) :: WashWatchRules.Wash
				expect((got.looks :: any).mud[2]).to.equal(1)
				expect((got.foam :: any).list[1].at).to.equal(Vector3.yAxis)
				expect(got.bow).to.equal("BowPinkGolden")
				expect(got.bowAt).to.equal(sent.bowAt)
				-- foam is a change by itself, and the same look is none
				local packed = WashWatchRules.pack(sent)
				expect(WashWatchRules.same(packed, packed)).to.equal(false)
				sent.foam = nil
				local quiet = WashWatchRules.pack(sent)
				expect(WashWatchRules.same(packed, quiet)).to.equal(true)
				expect(WashWatchRules.same(quiet, WashWatchRules.pack(sent))).to.equal(true)
				local looks = sent.looks :: any
				looks.mud[1] = 0.4
				expect(WashWatchRules.same(quiet, WashWatchRules.pack(sent))).to.equal(false)
			end
		)

		it("refuses anything that is not a whole wash", function()
			for _, raw in { 1, "wash", true, {}, { 1, 2, 3 } } :: { any } do
				expect(WashWatchRules.read(raw, TUB)).to.equal(nil)
			end
			local long = WashWatchRules.pack(wash())
			table.insert(long, "more")
			expect(WashWatchRules.read(long, TUB)).to.equal(nil)
		end)

		it("refuses a wash with any one value that a real device never sends", function()
			local nan = 0 / 0
			local far = TUB + Vector3.new(WashWatchRules.REACH + 1, 0, 0)
			local bad: { { any } } = {
				{ 1, -1 },
				{ 1, 1.5 },
				{ 2, "CleanACat_Pass_Vip" },
				{ 2, "CleanACat_Cat_Suds_Sit" },
				{ 2, 7 },
				{ 3, 11 },
				{ 4, far },
				{ 4, Vector3.new(nan, 0, 0) },
				{ 4, Vector3.new(math.huge, 0, 0) },
				{ 4, false },
				{ 5, Vector3.zero },
				{ 5, Vector3.new(0, 1, 0) },
				{ 5, Vector3.new(0, 0, 40) },
				{ 6, far },
				{ 7, Vector3.new(nan, nan, nan) },
				{ 8, far },
				{ 9, Vector3.new(0, -1, 0) },
				{ 10, "winning" },
				{ 11, string.rep("a", WashWatchRules.MOST_PLAN + 1) },
				{ 11, "bath,<b>hi</b>" },
				{ 11, { "bath" } },
				{ 12, "two words" },
				{ 13, 1.2 },
				{ 13, nan },
				{ 14, "CleanACat_Cat_Suds_Dirty_Sit" },
				{ 15, Vector2.new(nan, 0) },
				{ 15, Vector2.new(0, WashWatchRules.MOST_AIM + 1) },
				{ 15, "middle" },
				{ 16, "yes" },
				{ 17, far },
				{ 17, 5 },
				{ 18, 60 },
				{ 19, 0 },
				{ 19, 50 },
				{ 20, "clean" },
				{ 20, buffer.create(5) },
				{ 21, 5 },
				{ 21, buffer.create(4) },
				{ 22, "Pink" },
				{ 22, "Bow<b>" },
				{ 22, 5 },
				{ 23, far },
				{ 23, Vector3.new(nan, 0, 0) },
				{ 23, "hand" },
			}
			for _, case in bad do
				local packed = WashWatchRules.pack(wash())
				packed[case[1]] = case[2]
				local got = WashWatchRules.read(packed, TUB)
				if got ~= nil then
					error(`value {case[1]} was taken as {case[2]}`)
				end
			end
			expect(#bad > 0).to.equal(true)
		end)

		it("sends ten a second while the picture changes and two while it does not", function()
			expect(WashWatchRules.due(0.05, true)).to.equal(false)
			expect(WashWatchRules.due(0.1, true)).to.equal(true)
			expect(WashWatchRules.due(0.1, false)).to.equal(false)
			expect(WashWatchRules.due(0.5, false)).to.equal(true)
			expect(1 / WashWatchRules.EVERY < WashWatchRules.PER_SECOND).to.equal(true)
			expect(WashWatchRules.STILL < WashWatchRules.LOST / 2).to.equal(true)
		end)

		it("knows when nothing the owner sees changed", function()
			local a, b = wash(), wash()
			expect(WashWatchRules.same(nil, WashWatchRules.pack(a))).to.equal(false)
			expect(WashWatchRules.same(WashWatchRules.pack(a), WashWatchRules.pack(b))).to.equal(
				true
			)
			b.eye += Vector3.new(0.0005, 0, 0) -- the camera's own tremble
			expect(WashWatchRules.same(WashWatchRules.pack(a), WashWatchRules.pack(b))).to.equal(
				true
			)
			b.aim = Vector2.new(0.3, -0.1)
			expect(WashWatchRules.same(WashWatchRules.pack(a), WashWatchRules.pack(b))).to.equal(
				false
			)
		end)

		it("turns the pointer into a slope and back, and never one behind the camera", function()
			local way = Vector3.new(0.3, -0.2, -1).Unit
			local aim = WashWatchRules.aim(way) :: Vector2
			expect((WashWatchRules.toward(aim) - way).Magnitude < 1e-4).to.equal(true)
			expect(WashWatchRules.aim(Vector3.new(0, 0, 1))).to.equal(nil)
			expect(WashWatchRules.aim(Vector3.new(1, 0, 0))).to.equal(nil)
		end)

		it("catches up smoothly, the same at any frame rate", function()
			expect(WashWatchRules.follow(0)).to.equal(0)
			local two = 1 - (1 - WashWatchRules.follow(1 / 60)) ^ 2
			expect(math.abs(two - WashWatchRules.follow(1 / 30)) < 1e-6).to.equal(true)
			expect(WashWatchRules.follow(0.3) > 0.95).to.equal(true)
		end)

		it(
			"shows the mud for the scrub, tangles until the brush, claws until they are cut",
			function()
				local plan = { "bath", "claws" }
				expect(WashWatchRules.shows("Mud", "dirty", plan)).to.equal(true)
				expect(WashWatchRules.shows("Mud", "clean", plan)).to.equal(false)
				expect(WashWatchRules.shows("Tangle", "clean", plan)).to.equal(true)
				expect(WashWatchRules.shows("Tangle", "fluffed", plan)).to.equal(false)
				expect(WashWatchRules.shows("Claw", "claws", plan)).to.equal(true)
				expect(WashWatchRules.shows("Claw", "clean", plan)).to.equal(false)
				expect(WashWatchRules.shows("Claw", "dirty", {})).to.equal(false)
			end
		)
	end)
end
