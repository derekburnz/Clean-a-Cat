--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local WinterFx = require(Client:WaitForChild("Effects"):WaitForChild("WinterFx")) :: any

	describe("WinterFx.running", function()
		it("needs the switch and the event both", function()
			expect(WinterFx.running(true, true)).to.equal(true)
			expect(WinterFx.running(false, true)).to.equal(false)
			expect(WinterFx.running(true, false)).to.equal(false)
			expect(WinterFx.running(true, nil)).to.equal(false)
			expect(WinterFx.running(true, "yes")).to.equal(false)
			expect(WinterFx.running(true, nil, true)).to.equal(true)
			expect(WinterFx.running(false, nil, true)).to.equal(false)
			expect(WinterFx.running(true, false, false)).to.equal(false)
		end)
	end)

	describe("WinterFx.snowRate", function()
		it("stops the flakes for Reduced Motion and halves them for less sparkle", function()
			expect(WinterFx.snowRate("high", false, true)).to.equal(0)
			expect(WinterFx.snowRate("high", false, false)).to.equal(WinterFx.SNOW_RATE.high)
			expect(WinterFx.snowRate("high", true, false)).to.equal(WinterFx.SNOW_RATE.high / 2)
			expect(WinterFx.snowRate("unknown", false, false)).to.equal(WinterFx.SNOW_RATE.low)
		end)
	end)

	describe("WinterFx.twinkleAt", function()
		it("stays between full bright and the depth", function()
			for i = 0, 40 do
				local v = WinterFx.twinkleAt(i * 0.1, 0.3)
				expect(v >= 0 and v <= WinterFx.TWINKLE_DEPTH + 1e-9).to.equal(true)
			end
		end)
		it("puts bulbs with different seeds out of step", function()
			expect(WinterFx.twinkleAt(1, 0) ~= WinterFx.twinkleAt(1, 0.5)).to.equal(true)
		end)
	end)

	describe("WinterFx bells", function()
		it("bursts only on a rise", function()
			expect(WinterFx.gained(10, 13)).to.equal(true)
			expect(WinterFx.gained(13, 13)).to.equal(false)
			expect(WinterFx.gained(13, 0)).to.equal(false)
			expect(WinterFx.gained(nil, 3)).to.equal(false)
		end)
		it("plays at most once each gap", function()
			expect(WinterFx.burstReady(10, 10 + WinterFx.BURST_GAP - 0.1)).to.equal(false)
			expect(WinterFx.burstReady(10, 10 + WinterFx.BURST_GAP)).to.equal(true)
		end)
	end)

	describe("WinterFx.ringDue", function()
		it("rings after enough steps and not too often", function()
			expect(WinterFx.ringDue(WinterFx.RING_STUDS, 0, 5)).to.equal(true)
			expect(WinterFx.ringDue(WinterFx.RING_STUDS - 0.1, 0, 5)).to.equal(false)
			expect(WinterFx.ringDue(WinterFx.RING_STUDS, 5, 5 + WinterFx.RING_GAP / 2)).to.equal(
				false
			)
		end)
	end)
	-- specs have no CFrame: plain numbers that multiply stand in for frames (a pet's place times the bell's rest)
	describe("WinterFx.swingBell", function()
		local function turn(degrees: number): number
			return 1 + degrees / 100 -- no tilt leaves the frame as it is
		end
		it("keeps the bell on the pet as it walks", function()
			local rest, at = 3, 2
			local pet = {
				GetPivot = function()
					return at
				end,
			}
			local bell = { Parent = pet, CFrame = at * rest }
			-- the pet walks on between two writes, carrying the bell as Model:PivotTo does
			local function walk()
				at *= 1.1
				bell.CFrame *= 1.1
			end
			for _ = 1, 5 do
				WinterFx.swingBell(pet, bell, rest, turn, walk)
				expect(math.abs(bell.CFrame / (at * rest) - 1) < 1e-6).to.equal(true)
			end
		end)
		it("stops when the pet is gone", function()
			local waits = 0
			local bell = { CFrame = 6 }
			WinterFx.swingBell({}, bell, 3, turn, function()
				waits += 1
			end)
			expect(waits).to.equal(0)
			expect(bell.CFrame).to.equal(6)
		end)
	end)

	describe("WinterFx.swayAt", function()
		it("stays within the sway and moves over time", function()
			local most = math.rad(WinterFx.SWAY_DEGREES) + 1e-9
			for i = 0, 30 do
				expect(math.abs(WinterFx.swayAt(i * 0.1, 0.2)) <= most).to.equal(true)
			end
			expect(WinterFx.swayAt(0, 0.25) ~= WinterFx.swayAt(WinterFx.SWAY_SECONDS / 2, 0.25)).to.equal(
				true
			)
		end)
	end)
end
