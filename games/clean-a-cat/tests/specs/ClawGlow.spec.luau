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
	end)
end
