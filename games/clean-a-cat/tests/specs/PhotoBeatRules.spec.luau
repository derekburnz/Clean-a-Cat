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
