--!strict
return function()
	local FrameShare = require(game:GetService("ReplicatedStorage").Shared.FrameShare)

	describe("FrameShare (inkSpread, issue 4514)", function()
		it("has room until the frame's time is spent, and again next frame", function()
			local share = FrameShare.new(0.01)
			expect(share.room()).to.equal(true)
			share.took(0.006)
			expect(share.room()).to.equal(true)
			share.took(0.006)
			expect(share.room()).to.equal(false)
			share.nextFrame()
			expect(share.room()).to.equal(true)
		end)

		it("does not give time back for a clock that ran backwards", function()
			local share = FrameShare.new(0.01)
			share.took(0.01)
			share.took(-5)
			expect(share.room()).to.equal(false)
		end)

		it("takes less than a frame at 60 a second", function()
			expect(FrameShare.SECONDS < 1 / 60).to.equal(true)
		end)
	end)
end
