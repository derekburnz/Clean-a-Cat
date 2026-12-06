--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CatIdle = require(Client:WaitForChild("Effects"):WaitForChild("CatIdle")) :: any

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end

	-- The shape of assets/clean-a-cat/rbx/CleanACat_IdlePoses.json, cut down
	local RAW = {
		note = "test",
		poses = {
			stand = { body = "walk", carrier = false, eyesShut = false, pieces = {} },
			loaf = {
				body = "walk",
				carrier = true,
				eyesShut = false,
				pieces = { LegB1 = { 90, 0, -26 }, Tail = { 42, 23, -19 } },
			},
			sleep = {
				body = "walk",
				carrier = true,
				eyesShut = true,
				pieces = { Head = { -26, 25, 12 }, LegB1 = { 90, 0, -26 } },
			},
			stretch = {
				body = "walk",
				carrier = false,
				eyesShut = false,
				pieces = { LegF1 = { 62, 0, 0 } },
				tilt = { about = "hips", deg = { -16, 0, 0 } },
			},
			sit = { body = "sit", carrier = true, eyesShut = false, pieces = {} },
			lick = {
				body = "sit",
				carrier = true,
				eyesShut = false,
				pieces = { LegF1 = { 128, -11, 8 } },
			},
			broken = { body = "fly", pieces = {} },
		},
		lift = { Muffin = { loaf = -0.285, sleep = -0.285, stretch = 0.084 } },
	}

	describe("parse", function()
		it("reads poses in radians, sorted, and drops broken entries", function()
			local t = CatIdle.parse(RAW)
			expect(t ~= nil).to.equal(true)
			expect(table.concat(t.order, ",")).to.equal("lick,loaf,sit,sleep,stand,stretch")
			expect(near(t.poses.loaf.pieces.LegB1[1], math.rad(90))).to.equal(true)
			expect(near(t.poses.stretch.tilt[1], math.rad(-16))).to.equal(true)
			expect(t.poses.sleep.eyesShut).to.equal(true)
			expect(t.poses.broken).to.equal(nil)
		end)
		it("refuses a table with no poses, and drops wild numbers", function()
			expect(CatIdle.parse(nil)).to.equal(nil)
			expect(CatIdle.parse({ poses = {} })).to.equal(nil)
			local t = CatIdle.parse({
				poses = {
					a = { body = "sit", pieces = { Head = { 1e9, 0, 0 }, Nose = { 1, 2, 3 } } },
				},
				lift = { X = { a = 50 } },
			})
			expect(t.poses.a.pieces.Head).to.equal(nil)
			expect(t.poses.a.pieces.Nose).to.equal(nil)
			expect(CatIdle.liftOf(t, "X", "a")).to.equal(0)
		end)
	end)

	describe("bodyOf", function()
		it("tells the walking, sitting and loaf bodies apart", function()
			expect(CatIdle.bodyOf(true, true, false)).to.equal("walk")
			expect(CatIdle.bodyOf(false, true, false)).to.equal("sit")
			expect(CatIdle.bodyOf(true, true, true)).to.equal(nil)
			expect(CatIdle.bodyOf(false, false, false)).to.equal(nil)
		end)
	end)

	describe("choices", function()
		it(
			"keeps tall poses out of carriers and stands, and the stretch out of Reduce Motion",
			function()
				local t = CatIdle.parse(RAW)
				expect(table.concat(CatIdle.choices(t, "walk", "room", false), ",")).to.equal(
					"loaf,sleep,stand,stretch"
				)
				expect(table.concat(CatIdle.choices(t, "walk", "carrier", false), ",")).to.equal(
					"loaf,sleep"
				)
				expect(table.concat(CatIdle.choices(t, "walk", "stand", false), ",")).to.equal(
					"loaf,sleep"
				)
				expect(table.concat(CatIdle.choices(t, "walk", "room", true), ",")).to.equal(
					"loaf,sleep,stand"
				)
				expect(table.concat(CatIdle.choices(t, "sit", "table", false), ",")).to.equal(
					"lick,sit"
				)
			end
		)
	end)

	describe("pick", function()
		it("never repeats the pose it is in, and repeats per seed", function()
			local choices = { "loaf", "sleep", "stand", "stretch" }
			for n = 1, 40 do
				local a = CatIdle.pick(choices, "sleep", 0.42, n, false, "walk")
				expect(a ~= "sleep").to.equal(true)
				expect(table.find(choices, a) ~= nil).to.equal(true)
				expect(CatIdle.pick(choices, "sleep", 0.42, n, false, "walk")).to.equal(a)
			end
		end)
		it("holds the calm pose with Reduce Motion", function()
			expect(CatIdle.pick({ "loaf", "sleep", "stand" }, nil, 0.1, 3, true, "walk")).to.equal(
				"loaf"
			)
			expect(CatIdle.pick({ "lick", "sit" }, nil, 0.1, 3, true, "sit")).to.equal("sit")
			expect(CatIdle.pick({}, nil, 0.1, 3, false, "sit")).to.equal(nil)
		end)
	end)

	describe("step and mix", function()
		it("waits a moment, takes a pose, blends in, and changes after its hold", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			expect(s.nextAt >= CatIdle.FIRST[1] and s.nextAt <= CatIdle.FIRST[2]).to.equal(true)
			CatIdle.step(s, t, "walk", "room", 0, 0.3, false)
			expect(s.to).to.equal(nil)
			local at = s.nextAt
			expect(CatIdle.step(s, t, "walk", "room", at, 0.3, false)).to.equal(true)
			local first = s.to
			expect(first ~= nil).to.equal(true)
			local done = at + CatIdle.BLEND_SECONDS + 0.01
			expect(CatIdle.step(s, t, "walk", "room", done, 0.3, false)).to.equal(false)
			expect(s.nextAt - at >= CatIdle.HOLD[1] and s.nextAt - at <= CatIdle.HOLD[2]).to.equal(
				true
			)
			CatIdle.step(s, t, "walk", "room", s.nextAt, 0.3, false)
			expect(s.to ~= first).to.equal(true)
			expect(s.from).to.equal(first)
		end)
		it("with idleFlow holds a stretch only briefly and settles into sleep", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "loaf", -10, 0
			-- force the pick to the stretch by trying seeds until one lands there
			local seed = 0
			for k = 1, 200 do
				local probe = CatIdle.newState(0, k)
				probe.to, probe.at, probe.nextAt = "loaf", -10, 0
				CatIdle.step(probe, t, "walk", "room", 0, k, false, true)
				if probe.to == "stretch" then
					seed = k
					s = probe
					break
				end
			end
			expect(s.to).to.equal("stretch")
			local quick = CatIdle.QUICK.stretch
			local held = s.nextAt - CatIdle.BLEND_SECONDS
			expect(held >= quick[1] - 1e-6 and held <= quick[2] + 1e-6).to.equal(true)
			CatIdle.step(s, t, "walk", "room", s.nextAt, seed, false, true)
			expect(s.from).to.equal("stretch")
			expect(s.to).to.equal("sleep")
			expect(s.nextAt - s.at >= CatIdle.HOLD[1]).to.equal(true)
		end)
		it("changes at once when moved where the pose does not fit", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "stretch", -10, 100
			CatIdle.step(s, t, "walk", "carrier", 0, 0.3, false)
			expect(s.to == "loaf" or s.to == "sleep").to.equal(true)
			expect(s.from).to.equal("stretch")
		end)
		it("blends back to the built pose when the mark goes", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "sleep", -10, 100
			CatIdle.step(s, t, "walk", nil, 0, 0.3, false)
			expect(s.to).to.equal(nil)
			expect(s.from).to.equal("sleep")
			local half = CatIdle.mix(s, t, "Muffin", CatIdle.BLEND_SECONDS / 2)
			expect(near(half.shut, 0.5)).to.equal(true)
			expect(near(half.lift, -0.285 / 2)).to.equal(true)
			local done = CatIdle.mix(s, t, "Muffin", CatIdle.BLEND_SECONDS)
			expect(CatIdle.still(done)).to.equal(true)
		end)
		it("keeps a fitting pose with Reduce Motion", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "sleep", -10, 0
			CatIdle.step(s, t, "walk", "room", 50, 0.3, true)
			expect(s.to).to.equal("sleep")
		end)
		it("mixes a pose's turns, tilt, lift and eyes", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at = "stretch", 0
			local m = CatIdle.mix(s, t, "Muffin", 5)
			expect(near(m.pieces.LegF1[1], math.rad(62))).to.equal(true)
			expect(near(m.tilt[1], math.rad(-16))).to.equal(true)
			expect(near(m.lift, 0.084)).to.equal(true)
			expect(m.shut).to.equal(0)
			expect(CatIdle.liftOf(t, "Nobody", "stretch")).to.equal(0)
		end)
	end)

	describe("ease", function()
		it("runs 0 to 1 over the blend", function()
			expect(CatIdle.ease(-1)).to.equal(0)
			expect(near(CatIdle.ease(CatIdle.BLEND_SECONDS / 2), 0.5)).to.equal(true)
			expect(CatIdle.ease(CatIdle.BLEND_SECONDS * 2)).to.equal(1)
		end)
	end)

	describe("sleepSmooth (issue 1384)", function()
		it("eases with smootherstep: still at the ends, half way at the middle", function()
			expect(CatIdle.ease(0, 1, true)).to.equal(0)
			expect(near(CatIdle.ease(0.5, 1, true), 0.5)).to.equal(true)
			expect(CatIdle.ease(1, 1, true)).to.equal(1)
			-- slower than smoothstep near the start
			expect(CatIdle.ease(0.1, 1, true) < CatIdle.ease(0.1, 1, false)).to.equal(true)
		end)
		it("takes longer into and out of sleep", function()
			local t = CatIdle.parse(RAW)
			expect(CatIdle.blendFor(t, "loaf", "sleep")).to.equal(CatIdle.SLEEP_BLEND)
			expect(CatIdle.blendFor(t, "sleep", nil)).to.equal(CatIdle.SLEEP_BLEND)
			expect(CatIdle.blendFor(t, "loaf", "stretch")).to.equal(CatIdle.SMOOTH_BLEND)
			expect(CatIdle.SLEEP_BLEND > CatIdle.BLEND_SECONDS).to.equal(true)
		end)
		it("a change mid-blend starts from where the cat is, with no jump", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "loaf", -10, 100
			-- the mark goes: blend loaf -> built, then half way the cat is put on a carrier again
			CatIdle.step(s, t, "walk", nil, 0, 0.3, false, true, true, "Muffin")
			expect(s.blend).to.equal(CatIdle.SMOOTH_BLEND)
			local mid = CatIdle.SMOOTH_BLEND / 2
			local before = CatIdle.mix(s, t, "Muffin", mid)
			s.nextAt = mid
			CatIdle.step(s, t, "walk", "carrier", mid, 0.3, false, true, true, "Muffin")
			expect(s.at).to.equal(mid)
			expect(s.fromMix ~= nil).to.equal(true)
			local after = CatIdle.mix(s, t, "Muffin", mid)
			expect(near(after.lift, before.lift)).to.equal(true)
			expect(near(after.shut, before.shut)).to.equal(true)
			expect(near(after.pieces.LegB1[1], before.pieces.LegB1[1])).to.equal(true)
		end)
		it("without the switch a mid-blend change jumps to the old pose (the old way)", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "loaf", -10, 100
			CatIdle.step(s, t, "walk", nil, 0, 0.3, false, true)
			expect(s.blend).to.equal(nil)
			expect(s.fromMix).to.equal(nil)
		end)
		it("a change after a blend has ended keeps no snapshot", function()
			local t = CatIdle.parse(RAW)
			local s = CatIdle.newState(0, 0.3)
			s.to, s.at, s.nextAt = "sleep", -10, 100
			CatIdle.step(s, t, "walk", nil, 0, 0.3, false, true, true, "Muffin")
			expect(s.fromMix).to.equal(nil)
			expect(s.blend).to.equal(CatIdle.SLEEP_BLEND)
			expect(
				CatIdle.step(s, t, "walk", nil, CatIdle.SLEEP_BLEND - 0.01, 0.3, false, true, true)
			).to.equal(true)
			expect(
				CatIdle.step(s, t, "walk", nil, CatIdle.SLEEP_BLEND + 0.01, 0.3, false, true, true)
			).to.equal(false)
		end)
	end)
	describe("stretchSoft (issue 1802)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, CatIdle.SOFT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CatIdle.SOFT_FLAG]).to.equal(true)
		end)
		it(
			"tips less, keeps the back legs straight under the tip, does not rise and ends standing",
			function()
				local t = CatIdle.parse(RAW)
				local pose = t.poses.stretch
				local old = CatIdle.stretchMix(pose, 0.084, 0.4)
				local soft = CatIdle.stretchMix(pose, 0.084, 0.4, true)
				expect(math.abs(soft.tilt[1]) < math.abs(old.tilt[1])).to.equal(true)
				expect(near(soft.pieces.LegB1[1], -soft.tilt[1])).to.equal(true)
				expect(near(soft.pieces.LegB2[1], -soft.tilt[1])).to.equal(true)
				expect(soft.lift).to.equal(0)
				expect(soft.shut).to.equal(1)
				expect(CatIdle.still(CatIdle.stretchMix(pose, 0.084, 1, true))).to.equal(true)
				local last = CatIdle.stretchMix(pose, 0.084, 0, true)
				for i = 1, 200 do
					local m = CatIdle.stretchMix(pose, 0.084, i / 200, true)
					for _, piece in CatIdle.PIECES do
						expect(math.abs(m.pieces[piece][1] - last.pieces[piece][1]) < 0.08).to.equal(
							true
						)
					end
					last = m
				end
			end
		)
	end)
	describe("idleLife (issue 1528)", function()
		it("makes the stretch one move that ends standing, eyes shut only in the bow", function()
			local t = CatIdle.parse(RAW)
			local pose = t.poses.stretch
			local start = CatIdle.stretchMix(pose, 0.084, 0)
			local done = CatIdle.stretchMix(pose, 0.084, 1)
			expect(CatIdle.still(start)).to.equal(true)
			expect(CatIdle.still(done)).to.equal(true)
			local bow = CatIdle.stretchMix(pose, 0.084, 0.4)
			expect(near(bow.pieces.LegF1[1], pose.pieces.LegF1[1])).to.equal(true)
			expect(near(bow.tilt[1], pose.tilt[1])).to.equal(true)
			expect(near(bow.lift, 0.084)).to.equal(true)
			expect(bow.shut).to.equal(1)
			-- the left back leg stretches out behind first, then the right
			local left = CatIdle.stretchMix(pose, 0.084, 0.64)
			expect(left.pieces.LegB1[1] < left.pieces.LegB2[1]).to.equal(true)
			expect(left.shut).to.equal(0)
			local right = CatIdle.stretchMix(pose, 0.084, 0.8)
			expect(right.pieces.LegB2[1] < right.pieces.LegB1[1]).to.equal(true)
			expect(right.tilt[1] > 0).to.equal(true)
			-- no jump from one moment to the next
			local last = start
			for i = 1, 200 do
				local m = CatIdle.stretchMix(pose, 0.084, i / 200)
				for _, piece in CatIdle.PIECES do
					expect(math.abs(m.pieces[piece][1] - last.pieces[piece][1]) < 0.08).to.equal(
						true
					)
				end
				last = m
			end
		end)
		it(
			"takes the stretch for its length, never holds it, and leaves from where the cat is",
			function()
				local t = CatIdle.parse(RAW)
				local s = CatIdle.newState(0, 1)
				local seed = 0
				for k = 1, 200 do
					local probe = CatIdle.newState(0, k)
					probe.to, probe.at, probe.nextAt = "loaf", -10, 0
					CatIdle.step(probe, t, "walk", "room", 0, k, false, true, true, "Muffin", true)
					if probe.to == "stretch" then
						seed = k
						s = probe
						break
					end
				end
				expect(s.to).to.equal("stretch")
				expect(s.nextAt).to.equal(CatIdle.STRETCH.seconds)
				expect(CatIdle.blendOf(s)).to.equal(CatIdle.STRETCH.rise)
				-- still moving after the blend is over
				expect(
					CatIdle.step(s, t, "walk", "room", 2, seed, false, true, true, "Muffin", true)
				).to.equal(true)
				local before = CatIdle.mix(s, t, "Muffin", CatIdle.STRETCH.seconds)
				CatIdle.step(
					s,
					t,
					"walk",
					"room",
					CatIdle.STRETCH.seconds,
					seed,
					false,
					true,
					true,
					"Muffin",
					true
				)
				expect(s.to).to.equal("sleep")
				local after = CatIdle.mix(s, t, "Muffin", CatIdle.STRETCH.seconds)
				expect(near(after.tilt[1], before.tilt[1])).to.equal(true)
				expect(near(after.lift, before.lift)).to.equal(true)
			end
		)
		it("gives the loaf sleepy eyes and a slow look to each side in turn", function()
			local t = CatIdle.parse(RAW)
			local l = CatIdle.LOAF
			local s = CatIdle.newState(0, 1)
			s.to, s.at, s.nextAt, s.life = "loaf", 0, 1000, true
			local ahead = CatIdle.mix(s, t, "Muffin", 5)
			expect(near(ahead.shut, l.sleepy)).to.equal(true)
			expect(near(ahead.pieces.Head[2], 0)).to.equal(true)
			expect(near(ahead.pieces.Head[1], -math.rad(l.droop))).to.equal(true)
			local mid = l.lookEvery - l.lookSeconds / 2
			expect(CatIdle.loafLook(mid)).to.equal(1)
			expect(CatIdle.loafLook(mid + l.lookEvery)).to.equal(-1)
			expect(CatIdle.loafLook(l.lookEvery)).to.equal(0)
			expect(near(CatIdle.mix(s, t, "Muffin", mid).pieces.Head[2], math.rad(l.look))).to.equal(
				true
			)
			expect(CatIdle.alive(s, mid)).to.equal(true)
			expect(CatIdle.alive(s, 5)).to.equal(false)
			-- with the switch off the loaf is the fixed pose
			s.life = nil
			local plain = CatIdle.mix(s, t, "Muffin", mid)
			expect(plain.shut).to.equal(0)
			expect(plain.pieces.Head).to.equal(nil)
		end)
	end)

	describe("CatIdle, tucked legs (legTuck)", function()
		it("leaves the legs unturned in a loaf and a sleep, and keeps the head and tail", function()
			local t = CatIdle.parse(RAW)
			for _, name in { "loaf", "sleep" } do
				local kept = CatIdle.piecesOf(t.poses[name], true)
				for _, leg in CatIdle.LEGS do
					expect(kept[leg]).to.equal(nil)
				end
				expect(kept.Tail).to.equal(t.poses[name].pieces.Tail)
				expect(CatIdle.piecesOf(t.poses[name], false)).to.equal(t.poses[name].pieces)
			end
			expect(CatIdle.piecesOf(t.poses.stretch, true)).to.equal(t.poses.stretch.pieces)
		end)
		it(
			"mixes a sleep with no leg turn and draws the legs up as far as the body is lowered",
			function()
				local t = CatIdle.parse(RAW)
				local s = CatIdle.newState(0, 0.3)
				s.to, s.at, s.nextAt = "sleep", -10, 100
				s.tuck = true
				local m = CatIdle.mix(s, t, "Muffin", 5)
				for _, leg in CatIdle.LEGS do
					expect(m.pieces[leg]).to.equal(nil)
				end
				expect(m.lift < 0).to.equal(true)
				expect(near(CatIdle.tuckOf(m), -m.lift)).to.equal(true)
				s.tuck = nil
				local folded = CatIdle.mix(s, t, "Muffin", 5)
				expect(folded.pieces.LegB1 ~= nil).to.equal(true)
			end
		)
		it("draws nothing up while the cat stands or stretches", function()
			expect(CatIdle.tuckOf({ pieces = {}, tilt = { 0, 0, 0 }, lift = 0.216, shut = 0 })).to.equal(
				0
			)
			expect(CatIdle.tuckOf({ pieces = {}, tilt = { 0, 0, 0 }, lift = 0, shut = 0 })).to.equal(
				0
			)
		end)
	end)
end
