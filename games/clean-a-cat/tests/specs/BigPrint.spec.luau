--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BigPrint = require(Client:WaitForChild("Effects"):WaitForChild("BigPrint")) :: any

	-- game views: an iPhone 14, a Galaxy A06, a small phone, an iPad mini, a desktop
	local SCREENS = { { 844, 390 }, { 705, 338 }, { 667, 375 }, { 1133, 744 }, { 1280, 720 } }
	local OUT = 0.84 -- the print's ticks with washFinal
	local TOP = 58 -- Roblox's top bar

	describe("BigPrint size", function()
		it("draws the picture at 15% of a phone's height or more, never under 56 px", function()
			expect(BigPrint.side(390) >= 390 * 0.15).to.equal(true)
			expect(BigPrint.side(338) >= 338 * 0.15).to.equal(true)
			expect(BigPrint.side(338) >= 56).to.equal(true)
			expect(BigPrint.side(100)).to.equal(BigPrint.MIN)
			expect(BigPrint.side(4000)).to.equal(BigPrint.MAX)
			expect(BigPrint.side(0 / 0)).to.equal(BigPrint.MIN)
		end)
		it("is many times the 15 x 20 px print it stands in for", function()
			local wide, tall = BigPrint.card(BigPrint.side(390))
			expect(wide >= 15 * 4 and tall >= 20 * 4).to.equal(true)
		end)
		it("frames the picture in a white edge with a wider lip under it", function()
			local side = BigPrint.side(390)
			local wide, tall, edge = BigPrint.card(side)
			expect(edge >= 4).to.equal(true)
			expect(wide).to.equal(side + edge * 2)
			expect(tall > wide).to.equal(true)
		end)
	end)

	describe("BigPrint.rest", function()
		it(
			"keeps the photo clear of the touch controls and the top bar wherever the camera is",
			function()
				for _, screen in SCREENS do
					local w, h = screen[1], screen[2]
					local wide, tall = BigPrint.card(BigPrint.side(h))
					local reach = math.sqrt(wide * wide + tall * tall) / 2 -- tilted or not
					for _, from in
						{
							{ 0, 0 },
							{ w, h },
							{ w * 0.2, h * 0.6 },
							{ w * 0.8, h * 0.9 },
							{ -50, 9999 },
							{ 0 / 0, 0 / 0 },
						}
					do
						local x, y = BigPrint.rest(w, h, from[1], from[2], wide, tall, TOP)
						-- the thumbstick's zone ends at x 200, the jump button's starts at w - 200 (the UI gate's)
						expect(x - wide / 2 >= 200).to.equal(true)
						expect(x + wide / 2 <= w - 200).to.equal(true)
						expect(x - reach >= 150 and x + reach <= w - 150).to.equal(true)
						expect(y - tall / 2 >= TOP).to.equal(true)
						expect(y + tall / 2 <= h).to.equal(true)
					end
				end
			end
		)
		it("rests between the camera and the middle, above the camera", function()
			local wide, tall = BigPrint.card(BigPrint.side(390))
			local x, y = BigPrint.rest(844, 390, 260, 250, wide, tall, TOP)
			expect(x > 260 and x < 422).to.equal(true)
			expect(y < 250).to.equal(true)
		end)
	end)

	describe("BigPrint.at", function()
		it("pops out of the camera, small, and is at its place at full size soon after", function()
			local first = BigPrint.at(0, OUT)
			expect(first.move).to.equal(0)
			expect(math.abs(first.scale - BigPrint.START) < 1e-6).to.equal(true)
			expect(first.develop).to.equal(0)
			local there = BigPrint.at(BigPrint.POP, OUT)
			expect(there.move).to.equal(1)
			expect(math.abs(there.scale - 1) < 1e-6).to.equal(true)
			expect(there.fly).to.equal(0)
		end)
		it("never grows more than a little past full size", function()
			for i = 0, 100 do
				local show = BigPrint.at(i / 100 * BigPrint.seconds(OUT), OUT)
				expect(show.scale <= 1.15 and show.scale > 0.25).to.equal(true)
			end
		end)
		it("shows the developed picture, solid and at its place, for half a second", function()
			local from = math.max(BigPrint.POP, BigPrint.DEVELOP)
			expect(OUT - from >= 0.5).to.equal(true)
			for _, t in { from, (from + OUT) / 2, OUT } do
				local show = BigPrint.at(t, OUT)
				expect(show.develop).to.equal(1)
				expect(show.fade).to.equal(0)
				expect(show.fly).to.equal(0)
				expect(show.move).to.equal(1)
			end
		end)
		it("flies into the card as the print ends and is gone a quarter second later", function()
			expect(BigPrint.at(OUT + BigPrint.FLY / 2, OUT).fly > 0).to.equal(true)
			local gone = BigPrint.at(BigPrint.seconds(OUT) + 1e-6, OUT)
			expect(gone.fly).to.equal(1)
			expect(gone.fade).to.equal(1)
			expect(math.abs(gone.scale - BigPrint.END) < 1e-6).to.equal(true)
			expect(BigPrint.seconds(OUT) - OUT <= 0.3).to.equal(true)
		end)
		it(
			"adds nothing to the print's own time, and ends before the camera's stand-in goes",
			function()
				local PhotoFx =
					require(Client:WaitForChild("Effects"):WaitForChild("PhotoFx")) :: any
				expect(BigPrint.FLY <= PhotoFx.TICK_HOLD).to.equal(true)
			end
		)
		it(
			"stays still with Reduced Motion: no pop, tilt source or flight, a fade in and out",
			function()
				for i = 0, 50 do
					local show = BigPrint.at(i / 50 * BigPrint.seconds(OUT), OUT, true)
					expect(show.scale).to.equal(1)
					expect(show.move).to.equal(1)
					expect(show.fly).to.equal(0)
					expect(show.develop).to.equal(1)
				end
				expect(BigPrint.at(0, OUT, true).fade).to.equal(1)
				expect(BigPrint.at(OUT / 2, OUT, true).fade).to.equal(0)
				expect(BigPrint.at(BigPrint.seconds(OUT) + 1e-6, OUT, true).fade).to.equal(1)
			end
		)
	end)

	describe("BigPrint.at with printGone", function()
		it("is gone before the print's end, when the recap card draws", function()
			for _, still in { false, true } do
				expect(BigPrint.at(OUT, OUT, still, true).fade).to.equal(1)
				expect(BigPrint.at(OUT - BigPrint.GONE_BY, OUT, still, true).fade).to.equal(1)
				expect(BigPrint.at(OUT + 0.5, OUT, still, true).fade).to.equal(1)
				expect(BigPrint.seconds(OUT, true) < OUT).to.equal(true)
			end
		end)
		it("never flies: it leaves at its place", function()
			for i = 0, 100 do
				local show = BigPrint.at(i / 100 * (OUT + 0.3), OUT, false, true)
				expect(show.fly).to.equal(0)
				expect(show.scale <= 1.15 and show.scale > 0.25).to.equal(true)
			end
		end)
		it("still pops and shows the developed picture, solid, before it leaves", function()
			local from = math.max(BigPrint.POP, BigPrint.DEVELOP)
			local leaves = OUT - BigPrint.LEAVE
			expect(leaves - from >= 0.3).to.equal(true)
			for _, t in { from, (from + leaves) / 2, leaves } do
				local show = BigPrint.at(t, OUT, false, true)
				expect(show.develop).to.equal(1)
				expect(show.fade).to.equal(0)
				expect(show.move).to.equal(1)
			end
			expect(BigPrint.at(0, OUT, false, true).move).to.equal(0)
		end)
	end)

	describe("BigPrint.alive with photoMove (issue 5192)", function()
		it("moves in every frame it is up, never past full size", function()
			local lastSize, lastTilt = BigPrint.alive(0, OUT)
			for i = 1, 25 do -- 30 frames a second
				local size, tilt = BigPrint.alive(math.min(i / 30, OUT), OUT)
				expect(size > lastSize and tilt > lastTilt).to.equal(true)
				expect(size <= 1 and math.abs(tilt) <= math.abs(BigPrint.TILT)).to.equal(true)
				lastSize, lastTilt = size, tilt
			end
		end)
	end)

	describe("BigPrint.kindOf", function()
		it("reads the cat from the mascot mark, the model's note or its asset name", function()
			expect(BigPrint.kindOf("CleanACat_Cat_Biscuit_Clean_Sit", true, nil)).to.equal("Suds")
			expect(BigPrint.kindOf("Anything", false, "Bathtile")).to.equal("Bathtile")
			expect(BigPrint.kindOf("CleanACat_Cat_Bathtile_Dirty_Sit", false, nil)).to.equal(
				"Bathtile"
			)
			expect(BigPrint.kindOf("PH_Cat", false, nil)).to.equal("")
			expect(BigPrint.kindOf("PH_Cat", false, 5)).to.equal("")
		end)
	end)
end
