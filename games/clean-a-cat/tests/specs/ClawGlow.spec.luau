--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local ClawGlow = require(Client:WaitForChild("Effects"):WaitForChild("ClawGlow")) :: any

	describe("ClawGlow (clawGlow, issue 3180)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, "clawGlow")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.clawGlow).to.equal(true)
			expect(ClawGlow.FLAG).to.equal("clawGlow")
		end)

		it("reads on black, white and orange fur", function()
			-- coat_inky, coat_cotton, coat_muffin, fur_ginger (assets/clean-a-cat/blender/palette.py)
			expect(ClawGlow.reads(Color3.fromHex("2F2D3B")) >= 7).to.equal(true)
			expect(ClawGlow.reads(Color3.fromHex("FBF7F1")) >= 7).to.equal(true)
			expect(ClawGlow.reads(Color3.fromHex("EBA766")) >= 4.5).to.equal(true)
			expect(ClawGlow.reads(Color3.fromHex("D9662E")) >= 2.5).to.equal(true)
		end)

		it(
			"keeps one tone clear of every mid coat, and the two tones clear of each other",
			function()
				-- the hardest coats for a yellow and brown pair: the mid oranges, browns and greys
				for _, hex in
					{ "B8732B", "A27A55", "B9762E", "B86A33", "6E7E98", "2E9E6B", "8A8F99" }
				do
					expect(ClawGlow.reads(Color3.fromHex(hex)) >= 2.5).to.equal(true)
				end
				expect(ClawGlow.contrast(ClawGlow.CORE, ClawGlow.RIM) >= 7).to.equal(true)
				expect(ClawGlow.contrast(ClawGlow.CORE, ClawGlow.CORE)).to.equal(1)
			end
		)

		it("pulses slowly and smoothly, far under three flashes a second", function()
			expect(ClawGlow.PERIOD >= 1).to.equal(true)
			expect(ClawGlow.wave(0)).to.equal(0)
			expect(math.abs(ClawGlow.wave(ClawGlow.PERIOD / 2) - 1) < 1e-6).to.equal(true)
			expect(math.abs(ClawGlow.wave(ClawGlow.PERIOD)) < 1e-6).to.equal(true)
			expect(ClawGlow.wave(0 / 0)).to.equal(0)
			expect(ClawGlow.wave(math.huge)).to.equal(0)
			for i = 0, 40 do
				local w = ClawGlow.wave(i * 0.07)
				expect(w >= 0 and w <= 1).to.equal(true)
			end
		end)

		it("picks the next claw as the claw step does", function()
			local paw, claw = ClawGlow.nextClaw({ { true, true }, { true, true } })
			expect(paw).to.equal(1)
			expect(claw).to.equal(1)
			paw, claw = ClawGlow.nextClaw({ { false, true }, { true, true } })
			expect(paw).to.equal(1)
			expect(claw).to.equal(2)
			paw, claw = ClawGlow.nextClaw({ { false, false }, { false, true } })
			expect(paw).to.equal(2)
			expect(claw).to.equal(2)
			paw, claw = ClawGlow.nextClaw({ { false }, {} })
			expect(paw).to.equal(nil)
			expect(claw).to.equal(nil)
		end)

		it("finds the snipped claw by its tip, leaving out claws already clipped", function()
			local points = { Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(2, 0, 0) }
			expect(ClawGlow.nearest(points, Vector3.new(1.1, 0, 0))).to.equal(2)
			expect(ClawGlow.nearest(points, Vector3.new(1.1, 0, 0), { [2] = true })).to.equal(3)
			expect(ClawGlow.nearest({}, Vector3.new(0, 0, 0))).to.equal(nil)
			expect(ClawGlow.nearest(points, Vector3.new(0, 0, 0), { true, true, true })).to.equal(
				nil
			)
		end)

		it("keeps waiting claws steady and the next claw the clearest", function()
			local rest = ClawGlow.look(false, 1, false)
			expect(rest.grow).to.equal(0)
			expect(rest.heat).to.equal(0)
			local low = ClawGlow.look(true, 0, false)
			local peak = ClawGlow.look(true, 1, false)
			expect(low.see <= rest.see).to.equal(true)
			expect(peak.grow > low.grow).to.equal(true)
			expect(peak.grow).to.equal(ClawGlow.SWELL)
			expect(peak.front).to.equal(true)
			expect(rest.front).to.equal(false)
			expect(peak.heat).to.equal(1)
			expect(ClawGlow.look(true, 0 / 0, false).grow).to.equal(0)
			expect(ClawGlow.look(true, 9, false).heat).to.equal(1)
		end)

		it("does not move with Reduced Motion, and the next claw still stands out", function()
			local a = ClawGlow.look(true, 0, true)
			local b = ClawGlow.look(true, 1, true)
			expect(a.grow).to.equal(b.grow)
			expect(a.heat).to.equal(b.heat)
			expect(a.grow > 0).to.equal(true)
		end)

		it("draws the rim wider than the core, and both wider than the claw", function()
			expect(ClawGlow.CORE_PAD > 0).to.equal(true)
			expect(ClawGlow.RIM_PAD > ClawGlow.CORE_PAD).to.equal(true)
			-- a tub cat's claw (Inky at 1.5): 0.057 x 0.054 x 0.093 studs, 0.0855 apart
			local claw = Vector3.new(0.057, 0.054, 0.093)
			local core = ClawGlow.padded(claw, ClawGlow.CORE_PAD, 0)
			local rim = ClawGlow.padded(claw, ClawGlow.RIM_PAD, 0)
			expect(claw.X + core < 0.0855).to.equal(true) -- neighbours' cores never touch
			expect(rim > core).to.equal(true)
			-- the next claw at its peak stays inside its neighbours' rims
			local peak = ClawGlow.padded(claw, ClawGlow.CORE_PAD, ClawGlow.SWELL)
			expect((claw.X + peak) / 2 < 0.0855 - (claw.X + core) / 2 + 0.02).to.equal(true)
			expect(ClawGlow.padded(claw * 2, ClawGlow.CORE_PAD, 0)).to.equal(core * 2)
		end)

		describe("clawPick (issue 3324): show every claw, highlight one", function()
			it("ships behind its own switch, off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT.clawPick).to.equal(true)
				expect(ClawGlow.PICK_FLAG).to.equal("clawPick")
			end)
			it("a waiting claw is pale and steady, only the next claw is yellow", function()
				local waiting = ClawGlow.look(false, 0.7, false, true)
				expect(waiting.pale).to.equal(true)
				expect(waiting.grow).to.equal(0)
				expect(waiting.front).to.equal(false)
				expect(waiting.see < 0.1).to.equal(true) -- it shows fully: every claw is seen
				for step = 0, 10 do
					local nextLook = ClawGlow.look(true, step / 10, false, true)
					expect(nextLook.pale).to.never.equal(true)
					expect(nextLook.front).to.equal(true)
					-- it stays clearly yellow at the pulse's peak: never as pale as the waiting claws
					expect(nextLook.heat <= ClawGlow.PICK_HEAT + 1e-9).to.equal(true)
				end
			end)
			it(
				"the pale claw and the yellow claw are told apart, and both show on dark and light fur",
				function()
					local yellowAtPeak = ClawGlow.CORE:Lerp(ClawGlow.HOT, ClawGlow.PICK_HEAT)
					expect(ClawGlow.contrast(ClawGlow.PALE, ClawGlow.RIM) >= 7).to.equal(true)
					expect(ClawGlow.contrast(ClawGlow.PALE, Color3.fromHex("2F2D3B")) >= 7).to.equal(
						true
					)
					-- the yellow is a hue, the ivory is not: its blue stays well under the ivory's
					expect(yellowAtPeak.B < ClawGlow.PALE.B - 0.25).to.equal(true)
				end
			)
			it("without the switch the look is as before", function()
				local before = ClawGlow.look(false, 0, false)
				expect(before.pale).to.equal(nil)
				expect(before.see).to.equal(ClawGlow.WAIT_SEE)
				expect(ClawGlow.look(true, 1, false).heat).to.equal(1)
			end)
			it("tapers each claw: a wide base at the paw, a narrow tip, end to end", function()
				for _, toTip in { 1, -1 } do
					local size = Vector3.new(0.057, 0.054, 0.093)
					local baseSize, baseAt, tipSize, tipAt = ClawGlow.taper(size, toTip)
					expect(baseSize.Z + tipSize.Z).to.be.near(size.Z, 1e-9)
					expect(tipSize.X).to.be.near(size.X * ClawGlow.TIP_WIDE, 1e-9)
					expect(baseSize.X).to.be.near(size.X, 1e-9)
					-- the tip is on the tip's side, and the two meet
					expect(tipAt.Z * toTip > 0).to.equal(true)
					expect(baseAt.Z * toTip < 0).to.equal(true)
					expect(math.abs(tipAt.Z - baseAt.Z)).to.be.near(size.Z / 2, 1e-9)
					-- together they span the claw exactly
					local far = math.abs(tipAt.Z) + tipSize.Z / 2
					local near = math.abs(baseAt.Z) + baseSize.Z / 2
					expect(far).to.be.near(size.Z / 2, 1e-9)
					expect(near).to.be.near(size.Z / 2, 1e-9)
				end
				-- a claw whose long side is X
				local _, _, tipSize = ClawGlow.taper(Vector3.new(0.09, 0.05, 0.05), 1)
				expect(tipSize.X).to.be.near(0.09 * ClawGlow.TIP_SHARE, 1e-9)
			end)
		end)

		describe("clawParts (issue 4598): claws marked with ordinary parts", function()
			it("ships behind its own switch, off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT.clawParts).to.equal(true)
				expect(ClawGlow.PARTS_FLAG).to.equal("clawParts")
			end)
			it(
				"lays the nail from the paw past the tip, the sheath over its root, the yellow on the claw",
				function()
					local size = Vector3.new(0.057, 0.054, 0.093)
					for _, toTip in { 1, -1 } do
						local nail, quick, lit = ClawGlow.pieces(size, toTip)
						local paw = Vector3.new(0, 0, -toTip * size.Z / 2)
						-- each egg starts at the claw's paw end and runs toward the tip
						for _, egg in { nail, quick } do
							expect(egg.round).to.equal(true)
							expect(egg.neon).to.equal(false)
							local middle = paw + Vector3.new(0, 0, toTip * egg.size.Z / 2)
							expect((egg.middle - middle).Magnitude < 1e-4).to.equal(true)
						end
						expect(nail.size.Z > size.Z).to.equal(true)
						expect(quick.size.Z < nail.size.Z).to.equal(true)
						expect(quick.size.X > nail.size.X).to.equal(true)
						expect(lit.neon).to.equal(true)
						expect((lit.size - size).Magnitude < 1e-6).to.equal(true)
						expect(lit.middle.Magnitude < 1e-6).to.equal(true)
					end
				end
			)
			it("a waiting claw is a nail, the next claw keeps its yellow look", function()
				local waiting = ClawGlow.look(false, 0.4, false, true, true)
				expect(waiting.nail).to.equal(true)
				expect(waiting.pale).to.equal(nil)
				expect(waiting.front).to.equal(false)
				for step = 0, 10 do
					local withNails = ClawGlow.look(true, step / 10, false, true, true)
					local without = ClawGlow.look(true, step / 10, false, true)
					expect(withNails.nail).to.equal(nil)
					expect(withNails.heat).to.equal(without.heat)
					expect(withNails.grow).to.equal(without.grow)
					expect(withNails.see).to.equal(without.see)
				end
				expect(ClawGlow.look(false, 0, false, true).nail).to.equal(nil)
			end)
			it("is a horn colour, not the cream that read as a highlight", function()
				-- darker than the cream and no white: every channel well under 0.95
				expect(ClawGlow.NAIL.R < 0.95 and ClawGlow.NAIL.G < 0.95).to.equal(true)
				expect(ClawGlow.NAIL.B < ClawGlow.PALE.B - 0.2).to.equal(true)
				-- told apart from the yellow next claw: far less saturated
				local function saturation(c: Color3): number
					local high = math.max(c.R, c.G, c.B)
					return if high == 0 then 0 else (high - math.min(c.R, c.G, c.B)) / high
				end
				expect(saturation(ClawGlow.NAIL) < saturation(ClawGlow.CORE) - 0.3).to.equal(true)
				-- the pink sheath is pink, not another cream
				expect(ClawGlow.QUICK.R > ClawGlow.QUICK.G + 0.2).to.equal(true)
			end)
			it("points from the paw end of the claw to its tip, a little past it", function()
				local size = Vector3.new(0.057, 0.054, 0.093)
				for _, toTip in { 1, -1 } do
					local root, dir, up, radius, length, quickRadius, quickLength =
						ClawGlow.nail(size, toTip)
					-- the root is at the paw end, the cone points to the tip
					expect(root.Z).to.be.near(-toTip * size.Z / 2, 1e-9)
					expect(dir.Z).to.be.near(toTip, 1e-9)
					expect(math.abs(dir:Dot(up))).to.be.near(0, 1e-9)
					expect(length > size.Z).to.equal(true)
					expect(length < size.Z * 1.5).to.equal(true)
					expect(radius).to.be.near(0.054 * ClawGlow.NAIL_WIDE, 1e-9)
					expect(quickRadius > radius).to.equal(true)
					expect(quickLength < length / 2).to.equal(true)
				end
				-- a claw that is long along Y still gets a good frame (no NaN)
				local root, dir, up = ClawGlow.nail(Vector3.new(0.05, 0.09, 0.05), -1)
				expect(dir.Y).to.be.near(-1, 1e-9)
				expect(root.Y).to.be.near(0.045, 1e-9)
				expect(math.abs(dir:Dot(up))).to.be.near(0, 1e-9)
			end)
		end)
	end)
end
