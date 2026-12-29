--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PhotoBeatRules = require(Shared:WaitForChild("PhotoBeatRules")) :: any
	local SpaRules = require(Shared:WaitForChild("SpaRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local function cat(tutorial: boolean): any
		return { id = 1, stage = "styled", arrivedAt = 100, photoTaken = false, tutorial = tutorial }
	end

	describe("PhotoBeatRules (photoBeat, issue 3736)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoBeatRules.FLAG]).to.equal(true)
		end)
		it("prints longer only with the switch", function()
			expect(PhotoBeatRules.printSeconds(true, 0.84)).to.equal(PhotoBeatRules.PRINT_SECONDS)
			expect(PhotoBeatRules.printSeconds(false, 0.84)).to.equal(0.84)
			expect(PhotoBeatRules.PRINT_SECONDS > 0.84).to.equal(true)
		end)
		it("prints a little sooner with cardSooner, never longer", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoBeatRules.SOONER_FLAG]).to.equal(true)
			expect(PhotoBeatRules.printSeconds(true, 0.84, true)).to.equal(
				PhotoBeatRules.SOONER_SECONDS
			)
			expect(PhotoBeatRules.printSeconds(false, 0.84, true)).to.equal(0.84)
			expect(PhotoBeatRules.printSeconds(true, 0.84, false)).to.equal(
				PhotoBeatRules.PRINT_SECONDS
			)
			expect(PhotoBeatRules.SOONER_SECONDS > 0.84).to.equal(true)
			expect(PhotoBeatRules.SOONER_SECONDS < PhotoBeatRules.PRINT_SECONDS).to.equal(true)
		end)
		it("prints shorter still with photoMove, never at once (issue 5192)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoBeatRules.MOVE_FLAG]).to.equal(true)
			local short = PhotoBeatRules.MOVE_SECONDS
			expect(PhotoBeatRules.printSeconds(true, 0.84, true, true)).to.equal(short)
			expect(PhotoBeatRules.printSeconds(false, 0.84, true, true)).to.equal(0.84)
			expect(PhotoBeatRules.printSeconds(true, 0.84, false, true)).to.equal(
				PhotoBeatRules.PRINT_SECONDS
			)
			expect(short > 0.84 and short < PhotoBeatRules.SOONER_SECONDS).to.equal(true)
		end)
		it("slides the print out of the back, all inside at first (printBack)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhotoBeatRules.BACK_FLAG]).to.equal(true)
			local wide = 0.6
			-- its outer edge is at the back face before it moves, and its inner edge never leaves the slot
			expect(PhotoBeatRules.backMiddle(wide, 0) + wide / 2).to.be.near(0, 1e-6)
			expect(PhotoBeatRules.backMiddle(wide, 1) - wide / 2 < 0).to.equal(true)
			expect(PhotoBeatRules.backMiddle(wide, 1) > 0).to.equal(true)
			expect(PhotoBeatRules.backMiddle(wide, 2)).to.equal(PhotoBeatRules.backMiddle(wide, 1))
		end)
		it("shortens the visit only for tutorial cats with the switch", function()
			expect(PhotoBeatRules.minVisit(true, true, 15)).to.equal(
				PhotoBeatRules.TUTORIAL_VISIT_SECONDS
			)
			expect(PhotoBeatRules.minVisit(true, false, 15)).to.equal(15)
			expect(PhotoBeatRules.minVisit(false, true, 15)).to.equal(15)
			expect(PhotoBeatRules.minVisit(true, true, 3)).to.equal(3)
		end)
		it("lets the server pay a tutorial cat's photo sooner, and no other", function()
			local early = cat(true)
			expect(SpaRules.askPhoto(early, 106, true)).to.equal(0)
			expect(SpaRules.photo(early, 106, true) > 0).to.equal(true)
			local normal = cat(false)
			expect(SpaRules.askPhoto(normal, 106, true)).to.equal(9)
			expect(SpaRules.photo(normal, 106, true)).to.equal(0)
			local off = cat(true)
			expect(SpaRules.askPhoto(off, 106)).to.equal(9)
			expect(SpaRules.photo(off, 106)).to.equal(0)
		end)
	end)
end
