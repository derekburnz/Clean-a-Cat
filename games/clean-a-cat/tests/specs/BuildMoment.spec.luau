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
	describe("the drop version (buildDrop)", function()
		it("has its own switch and takes 4 to 5 seconds", function()
			expect(BuildMoment.DROP_FLAG).to.equal("buildDrop")
			expect(BuildMoment.dropTotal() >= 4).to.equal(true)
			expect(BuildMoment.dropTotal() <= 5).to.equal(true)
			expect(BuildMoment.SKIP_AFTER < BuildMoment.DROP_IN).to.equal(true)
		end)
		it("starts and ends at the player's camera", function()
			local first = BuildMoment.dropAt(0)
			expect(first.camIn).to.equal(0)
			expect(first.outline).to.equal(0)
			expect(first.hammering).to.equal(false)
			expect(first.done).to.equal(false)
			local last = BuildMoment.dropAt(BuildMoment.dropTotal())
			expect(last.done).to.equal(true)
			expect(last.camOut).to.equal(1)
			expect(last.outline).to.equal(0)
		end)
		it("shows the outline before the first piece and fades it after the last", function()
			local beforeFirst = BuildMoment.DROP_IN + BuildMoment.DROP_OUTLINE
			expect(BuildMoment.dropAt(beforeFirst).outline).to.equal(1)
			expect(BuildMoment.pieceFall(beforeFirst, 1, 5)).to.equal(0)
			local workEnd = beforeFirst + BuildMoment.DROP_WORK
			expect(BuildMoment.dropAt(workEnd - 0.01).finishing).to.equal(false)
			expect(BuildMoment.dropAt(workEnd).finishing).to.equal(true)
			expect(BuildMoment.dropAt(workEnd + 0.1).outline < 1).to.equal(true)
		end)
		it("works on three different sides, in order", function()
			local from = BuildMoment.DROP_IN + BuildMoment.DROP_OUTLINE
			local per = BuildMoment.DROP_WORK / BuildMoment.DROP_SIDES
			for k = 1, BuildMoment.DROP_SIDES do
				expect(BuildMoment.dropAt(from + (k - 1) * per + per * 0.9).side).to.equal(k)
			end
			expect(BuildMoment.dropAt(from + per + 0.05).hammering).to.equal(false)
			expect(BuildMoment.dropAt(from + per * 1.9).hammering).to.equal(true)
		end)
		it("drops pieces one at a time, bottom up, all landed before the work ends", function()
			local n = 8
			local from = BuildMoment.DROP_IN + BuildMoment.DROP_OUTLINE
			local end_ = from + BuildMoment.DROP_WORK
			for i = 1, n do
				expect(BuildMoment.pieceFall(end_, i, n)).to.equal(1)
				if i > 1 then
					expect(
						BuildMoment.pieceFall(from + 0.5, i, n)
							<= BuildMoment.pieceFall(from + 0.5, i - 1, n)
					).to.equal(true)
				end
			end
			expect(BuildMoment.pieceFall(from + 0.01, n, n)).to.equal(0)
			expect(BuildMoment.pieceFall(from, 1, 1) < 1).to.equal(true)
			expect(BuildMoment.pieceFall(end_ - BuildMoment.SETTLE + 0.001, 12, 12)).to.equal(1)
		end)
		it("groups the parts into at most MAX_PIECES pieces that cover every part once", function()
			expect(#BuildMoment.groups(0)).to.equal(0)
			expect(#BuildMoment.groups(3)).to.equal(3)
			for _, count in { 1, 7, 12, 13, 50, 301 } do
				local list = BuildMoment.groups(count)
				expect(#list <= BuildMoment.MAX_PIECES).to.equal(true)
				local next = 1
				for _, span in list do
					expect(span[1]).to.equal(next)
					expect(span[2] >= span[1]).to.equal(true)
					next = span[2] + 1
				end
				expect(next).to.equal(count + 1)
			end
		end)
		it("frames the outline and the top of the drop on a phone", function()
			-- 667 by 375, vertical field of view 70: the box and a piece at the top of its drop fit
			local aspect = 667 / 375
			local vfov = 70
			for _, dims in { { 6, 5, 4 }, { 14, 8, 12 }, { 30, 14, 24 } } do
				local x, y, z = dims[1], dims[2], dims[3]
				local dropH = math.clamp(y + 6, 10, 20)
				local dist, lookUp = BuildMoment.dropFrame(x, y, z, dropH, vfov, aspect)
				local tanV = math.tan(math.rad(vfov) / 2)
				local nearDist = dist - z / 2
				expect((y + dropH) / 2 <= nearDist * tanV).to.equal(true)
				expect(math.max(x, z) / 2 <= nearDist * tanV * aspect).to.equal(true)
				expect(lookUp).to.equal((y + dropH) / 2)
			end
		end)
	end)
end
