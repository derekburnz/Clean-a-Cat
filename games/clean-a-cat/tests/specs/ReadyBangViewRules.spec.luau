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

		it("softMarks: about half the size, a slow small bob, seen from less far", function()
			local plain = ReadyBangViewRules.look(true, false, true)
			local soft = ReadyBangViewRules.look(true, false, true, true)
			expect(plain.soft).to.equal(false)
			expect(plain.studs).to.equal(ReadyBangViewRules.STUDS)
			expect(plain.distance).to.equal(ReadyBangViewRules.MAX_DISTANCE)
			expect(soft.soft).to.equal(true)
			expect(soft.studs <= plain.studs * 0.6).to.equal(true)
			expect(soft.bob <= plain.bob * 0.5).to.equal(true)
			expect(soft.seconds > plain.seconds).to.equal(true)
			expect(soft.distance < plain.distance).to.equal(true)
			expect(soft.over < plain.over).to.equal(true)
			expect(ReadyBangViewRules.look(true, true, false, true).bob).to.equal(0)
		end)

		it("softMarks: shows only while the player is outside their own spa", function()
			local spa = Vector3.new(100, 0, 100)
			local inSpa = Vector3.new(110, 3, 100)
			local inTown = Vector3.new(100 + ReadyBangViewRules.SPA_RADIUS + 5, 3, 100)
			expect(ReadyBangViewRules.outside(inSpa, spa)).to.equal(false)
			expect(ReadyBangViewRules.outside(inTown, spa)).to.equal(true)
			expect(ReadyBangViewRules.outside(inSpa, nil)).to.equal(true)
			expect(ReadyBangViewRules.outside(nil, spa)).to.equal(false)
			-- (doorMarks, issue 3518) the own roof decides in place of SPA_RADIUS
			expect(ReadyBangViewRules.outside(inSpa, spa, false)).to.equal(true)
			expect(ReadyBangViewRules.outside(inSpa, spa, true)).to.equal(false)
			expect(ReadyBangViewRules.outside(nil, spa, false)).to.equal(false)
			expect(ReadyBangViewRules.shows(true, true, true, false)).to.equal(false)
			expect(ReadyBangViewRules.shows(true, true, true, true)).to.equal(true)
			expect(ReadyBangViewRules.shows(false, true, true, true)).to.equal(false)
			expect(ReadyBangViewRules.shows(true, false, true, true)).to.equal(false)
			-- off: as it shipped, wherever the player stands
			expect(ReadyBangViewRules.shows(true, true, false, false)).to.equal(true)
		end)

		it("keeps the advent board's first plain ! while walkUpStands is off", function()
			local look = ReadyBangViewRules.look(false, false)
			expect(look.over).to.equal(ReadyBangViewRules.OLD_OVER)
			expect(look.bob).to.equal(0)
		end)
	end)
end
