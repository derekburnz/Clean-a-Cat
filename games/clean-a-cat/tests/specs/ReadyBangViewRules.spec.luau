--!strict
-- ReadyBangViewRules (issue 2339, switch walkUpStands): the one red "!" for town stands shows only for a real waiting
-- reward after the tutorial, hangs 2 studs over BangAnchor and bobs 1 stud every 2 s unless Reduced Motion is on.
return function()
	local ReadyBangViewRules =
		require(game:GetService("ReplicatedStorage").Shared.ReadyBangViewRules)

	describe("ReadyBangViewRules", function()
		it("shows only for a waiting reward, after the tutorial", function()
			expect(ReadyBangViewRules.shows(true, true)).to.equal(true)
			expect(ReadyBangViewRules.shows(false, true)).to.equal(false)
			expect(ReadyBangViewRules.shows(true, false)).to.equal(false)
		end)

		it("hangs 2 studs over the anchor and bobs 1 stud every 2 seconds", function()
			local look = ReadyBangViewRules.look(true, false)
			expect(look.over).to.equal(2)
			expect(look.bob).to.equal(1)
			expect(ReadyBangViewRules.BOB_SECONDS).to.equal(2)
			expect(ReadyBangViewRules.ANCHOR).to.equal("BangAnchor")
		end)

		it("stands still with Reduced Motion", function()
			expect(ReadyBangViewRules.look(true, true).bob).to.equal(0)
		end)

		it("keeps the advent board's first plain ! while walkUpStands is off", function()
			local look = ReadyBangViewRules.look(false, false)
			expect(look.over).to.equal(ReadyBangViewRules.OLD_OVER)
			expect(look.bob).to.equal(0)
		end)
	end)
end
