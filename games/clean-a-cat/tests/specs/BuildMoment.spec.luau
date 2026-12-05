--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuildMoment = require(Client:WaitForChild("Effects"):WaitForChild("BuildMoment")) :: any

	describe("the moment", function()
		it("is short: under 4 seconds, and a tap can skip it early", function()
			expect(BuildMoment.total() <= 4).to.equal(true)
			expect(BuildMoment.SKIP_AFTER < BuildMoment.IN).to.equal(true)
		end)
		it("starts at the player's camera with the build hidden and nobody hammering", function()
			local beat = BuildMoment.at(0)
			expect(beat.camIn).to.equal(0)
			expect(beat.camOut).to.equal(0)
			expect(beat.shown).to.equal(0)
			expect(beat.hammering).to.equal(false)
			expect(beat.done).to.equal(false)
		end)
		it(
			"hammers with the camera at the build, then shows the build before the camera leaves",
			function()
				local mid = BuildMoment.at(BuildMoment.IN + BuildMoment.HAMMER * 0.5)
				expect(mid.camIn).to.equal(1)
				expect(mid.hammering).to.equal(true)
				expect(mid.shown).to.equal(0)
				expect(mid.camOut).to.equal(0)
				local last = BuildMoment.at(BuildMoment.IN + BuildMoment.HAMMER)
				expect(last.shown).to.equal(1)
				expect(last.hammering).to.equal(false)
				expect(last.camOut).to.equal(0)
			end
		)
		it("ends with the camera back and the build shown", function()
			local beat = BuildMoment.at(BuildMoment.total())
			expect(beat.done).to.equal(true)
			expect(beat.camOut).to.equal(1)
			expect(beat.shown).to.equal(1)
			expect(BuildMoment.at(BuildMoment.total() - 0.01).done).to.equal(false)
		end)
		it("the build only ever fades in", function()
			local before = 0
			for i = 0, 40 do
				local shown = BuildMoment.at(i * BuildMoment.total() / 40).shown
				expect(shown >= before).to.equal(true)
				before = shown
			end
		end)
	end)

	describe("standOff", function()
		it("puts the builder outside the build and the camera behind him", function()
			local builder, camera = BuildMoment.standOff(6, 5, 4)
			expect(builder > 3).to.equal(true)
			expect(camera > builder).to.equal(true)
		end)
		it("sees a big room from further back and higher, within limits", function()
			local _, smallOut, smallUp = BuildMoment.standOff(4, 4, 4)
			local _, bigOut, bigUp = BuildMoment.standOff(30, 14, 24)
			expect(bigOut > smallOut).to.equal(true)
			expect(bigUp > smallUp).to.equal(true)
			local _, hugeOut, hugeUp = BuildMoment.standOff(400, 200, 400)
			expect(hugeOut).to.equal(40)
			expect(hugeUp).to.equal(16)
		end)
	end)
	describe("buildShow", function()
		it("plays from further away than before and has its own switch", function()
			expect(BuildMoment.SHOW_RANGE > BuildMoment.RANGE).to.equal(true)
			expect(BuildMoment.SHOW_FLAG).to.equal("buildShow")
		end)
	end)
end
