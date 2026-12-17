--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuildScene = require(Client:WaitForChild("Effects"):WaitForChild("BuildScene")) :: any

	describe("the build scene", function()
		it("is short and can be skipped before the pieces fall", function()
			expect(BuildScene.total() <= 5.5).to.equal(true)
			expect(BuildScene.SKIP_AFTER < BuildScene.IN + BuildScene.HOLD_GHOST).to.equal(true)
		end)
		it("starts at the player's view with nothing working", function()
			local beat = BuildScene.at(0)
			expect(beat.camIn).to.equal(0)
			expect(beat.working).to.equal(false)
			expect(beat.finishing).to.equal(false)
			expect(beat.done).to.equal(false)
		end)
		it("works with the camera in, then finishes, then gives the camera back", function()
			local mid = BuildScene.at(BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK / 2)
			expect(mid.camIn).to.equal(1)
			expect(mid.working).to.equal(true)
			expect(mid.camOut).to.equal(0)
			local last = BuildScene.at(BuildScene.total())
			expect(last.done).to.equal(true)
			expect(last.camOut).to.equal(1)
			expect(last.finishing).to.equal(true)
		end)
		it("drops every piece, bottom first, and lands the last before the work ends", function()
			local n = 12
			local workEnd = BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK
			for i = 1, n do
				local p = BuildScene.pieceFall(BuildScene.IN, i, n)
				expect(p).to.equal(0)
				local landed = BuildScene.pieceFall(workEnd - BuildScene.SETTLE + 0.01, i, n)
				expect(landed).to.equal(1)
			end
			local mid = BuildScene.IN + BuildScene.HOLD_GHOST + 0.5
			local first = BuildScene.pieceFall(mid, 1, n)
			local last = BuildScene.pieceFall(mid, n, n)
			expect(first >= last).to.equal(true)
		end)
		it("bounces a landed piece a little and then lets it rest", function()
			local from = BuildScene.IN + BuildScene.HOLD_GHOST
			local _, up = BuildScene.pieceFall(from + BuildScene.FALL + BuildScene.BOUNCE / 2, 1, 1)
			expect(up > 0 and up <= BuildScene.BOUNCE_UP).to.equal(true)
			local _, rest =
				BuildScene.pieceFall(from + BuildScene.FALL + BuildScene.BOUNCE + 0.05, 1, 1)
			expect(rest).to.equal(0)
		end)
		it("fades the ghost as the pieces land", function()
			expect(BuildScene.ghostFade(0, 10)).to.equal(BuildScene.GHOST_SEE)
			expect(BuildScene.ghostFade(10, 10)).to.equal(1)
			expect(BuildScene.ghostFade(5, 10) > BuildScene.GHOST_SEE).to.equal(true)
			expect(BuildScene.ghostFade(0, 0)).to.equal(1)
		end)
	end)

	describe("the ghosts", function()
		it("makes the new ready builds and takes away the gone ones", function()
			local add, drop = BuildScene.diff(
				{ SecondTub = true, Counter1 = true },
				{ Counter1 = true, Rinser1 = true }
			)
			expect(#add).to.equal(1)
			expect(add[1]).to.equal("Rinser1")
			expect(#drop).to.equal(1)
			expect(drop[1]).to.equal("SecondTub")
		end)
	end)

	describe("the Spa Level scene", function()
		it(
			"lifts the old front, drops the new one, then sparkles and gives the camera back",
			function()
				local lifting = BuildScene.levelAt(BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT / 2)
				expect(lifting.lift > 0 and lifting.lift < 1).to.equal(true)
				expect(lifting.dropping).to.equal(false)
				local dropping =
					BuildScene.levelAt(BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT + 0.5)
				expect(dropping.dropping).to.equal(true)
				expect(dropping.sparkles).to.equal(0)
				local done = BuildScene.levelAt(BuildScene.levelTotal())
				expect(done.done).to.equal(true)
				expect(done.camOut).to.equal(1)
				expect(done.sparkles).to.equal(BuildScene.LEVEL_SPARKLES)
				expect(done.roof).to.equal(true)
			end
		)
		it("lands every group before the drop ends", function()
			local dropEnd = BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT + BuildScene.LEVEL_DROP
			for i = 1, BuildScene.LEVEL_GROUPS do
				expect(BuildScene.levelFall(dropEnd, i, BuildScene.LEVEL_GROUPS)).to.equal(1)
				expect(BuildScene.levelFall(BuildScene.LEVEL_IN, i, BuildScene.LEVEL_GROUPS)).to.equal(
					0
				)
			end
		end)
		it("frames a wide front further out on a tall phone than on a wide screen", function()
			local wide = BuildScene.levelFrame(50, 22, 70, 16 / 9)
			local tall = BuildScene.levelFrame(50, 22, 70, 0.56)
			expect(tall > wide).to.equal(true)
			expect(wide >= 25).to.equal(true)
		end)
		it("picks the pieces a level gains and the front it replaces", function()
			local gained, lost = BuildScene.levelPieces({
				"Plot_Show_Tier2_Outside_Decor",
				"Plot_Show_Tier3_Outside_Decor",
				"Plot_Show_TierOnly2_Front",
				"Plot_Show_TierOnly3_Front",
				"Plot_Walls",
			}, 3)
			table.sort(gained)
			expect(#gained).to.equal(2)
			expect(gained[1]).to.equal("Plot_Show_Tier3_Outside_Decor")
			expect(gained[2]).to.equal("Plot_Show_TierOnly3_Front")
			expect(#lost).to.equal(1)
			expect(lost[1]).to.equal("Plot_Show_TierOnly2_Front")
		end)
		it("boxes a build's pieces round their world corners (builderKit, issue 3349)", function()
			local none = BuildScene.boxAround({})
			expect(none).to.equal(nil)
			local c, size = BuildScene.boxAround({
				{ cf = CFrame.new(0, 1, 0), size = Vector3.new(2, 2, 2) },
				{ cf = CFrame.new(4, 1, 0) * CFrame.Angles(0, math.pi / 2, 0), size = Vector3.new(2, 2, 6) },
			})
			expect((c :: Vector3).Y).to.be.near(1, 1e-4)
			expect((size :: Vector3).X).to.be.near(8, 1e-4) -- -1 to 7: the turned piece lies along X
			expect((size :: Vector3).Z).to.be.near(2, 1e-4)
		end)
	end)
end
