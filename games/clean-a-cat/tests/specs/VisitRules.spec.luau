--!strict
return function()
	local VisitRules = require(game:GetService("ReplicatedStorage").Shared.VisitRules)

	describe("VisitRules", function()
		it("adds 10% a friend, at most 30%", function()
			expect(VisitRules.friendShare(0)).to.equal(0)
			expect(VisitRules.friendShare(1)).to.equal(0.1)
			expect(VisitRules.friendShare(3)).to.equal(0.3)
			expect(VisitRules.friendShare(5)).to.equal(0.3)
			expect(VisitRules.friendShare(0 / 0)).to.equal(0)
			expect(VisitRules.friendExtra(40, 2)).to.equal(8)
			expect(VisitRules.friendExtra(25, 1)).to.equal(3) -- 2.5 rounds up
			expect(VisitRules.friendExtra(40, 0)).to.equal(0)
		end)

		it("tells the inside from the pavement and the street", function()
			expect(VisitRules.inside(Vector3.new(5, 0.5, -2))).to.equal(true) -- the tub
			expect(VisitRules.inside(Vector3.new(-5, 0.5, -13))).to.equal(true) -- the first mat, in the door
			expect(VisitRules.inside(Vector3.new(-5, 0.5, -21.5))).to.equal(false) -- the last mat, on the pavement
			expect(VisitRules.inside(VisitRules.OUTSIDE)).to.equal(false)
			expect(VisitRules.inside(Vector3.new(30, 0.5, 0))).to.equal(false) -- the next plot
		end)

		-- (closedAll, issue 4410) the walk-in room is bigger than the first spa: a visitor stayed in most of it
		it("closes the whole walk-in room, and the hotel once it is open", function()
			local tub, seats = Vector3.new(5, 3, 17), Vector3.new(-16.6, 3, -13.6)
			local builder, back = Vector3.new(-22.5, 3, 21), Vector3.new(24, 3, 32)
			for _, spot in { tub, seats, builder, back } do
				expect(VisitRules.inside(spot, true)).to.equal(true)
			end
			local playroom = Vector3.new(0, 3, 50)
			expect(VisitRules.inside(playroom, true, false)).to.equal(false)
			expect(VisitRules.inside(playroom, true, true)).to.equal(true)
			expect(VisitRules.inside(VisitRules.OUTSIDE, true, true)).to.equal(false)
			expect(VisitRules.inside(Vector3.new(-5, 0.5, -21.5), true, true)).to.equal(false) -- the pavement
			expect(VisitRules.inside(Vector3.new(27, 3, 10), true, true)).to.equal(false) -- beside the spa
			expect(VisitRules.inside(tub)).to.equal(false) -- switch off: as before
		end)

		-- (visitSpas, issue 4692) no invisible wall round a spa somebody has
		it("opens every spa with an owner and shuts only the empty ones", function()
			local function with(...: string): (string) -> boolean
				local on = { ... }
				return function(key: string): boolean
					return table.find(on, key) ~= nil
				end
			end
			local new, old = with("visitSpas"), with("spaVisitors")
			expect(VisitRules.barrier(new, false, true, true)).to.equal("none")
			expect(VisitRules.barrier(new, false, false, true)).to.equal("doors")
			expect(VisitRules.barrier(new, false, false, false)).to.equal("ring") -- the older plots
			-- the player's own plot never has one, whatever is on
			for _, isOn in { new, old, with() } do
				expect(VisitRules.barrier(isOn, true, true, true)).to.equal("none")
			end
			-- off: as before, a wall round every other plot, empty or not
			expect(VisitRules.barrier(with(), false, true, true)).to.equal("ring")
			expect(VisitRules.barrier(with(), false, false, true)).to.equal("ring")
			expect(VisitRules.barrier(old, false, false, true)).to.equal("none")
		end)

		it("fills the doorways of an empty spa and leaves the pavement free", function()
			local front, back = VisitRules.DOORWAYS[1], VisitRules.DOORWAYS[2]
			expect(#VisitRules.DOORWAYS).to.equal(2)
			-- jamb to jamb: the front wall stops at x -9 and -1, the back one at x 9 and 15, the lintels at y 9.5
			expect(front.position.X - front.size.X / 2 <= -9).to.equal(true)
			expect(front.position.X + front.size.X / 2 >= -1).to.equal(true)
			expect(back.position.X - back.size.X / 2 <= 9).to.equal(true)
			expect(back.position.X + back.size.X / 2 >= 15).to.equal(true)
			for _, door in VisitRules.DOORWAYS do
				expect(door.position.Y + door.size.Y / 2 >= 9.5).to.equal(true)
				expect(door.position.Y - door.size.Y / 2 <= 0.5).to.equal(true)
			end
			-- whoever is put out lands clear of the shut door
			expect(front.position.Z - front.size.Z / 2 > VisitRules.OUTSIDE.Z + 3).to.equal(true)
		end)

		it("clears the hotel only just after the owner left", function()
			local tub, playroom = Vector3.new(5, 3, 17), Vector3.new(0, 3, 50)
			expect(VisitRules.leftInside(tub, true, nil)).to.equal(true)
			expect(VisitRules.leftInside(tub, true, 600)).to.equal(true)
			expect(VisitRules.leftInside(playroom, true, 1)).to.equal(true)
			expect(VisitRules.leftInside(playroom, true, 600)).to.equal(false) -- a walk past behind it
			expect(VisitRules.leftInside(playroom, true, nil)).to.equal(false)
			expect(VisitRules.leftInside(VisitRules.OUTSIDE, true, 1)).to.equal(false)
		end)

		it("takes only a true or false setting", function()
			expect(VisitRules.cleanSetting(false)).to.equal(false)
			expect(VisitRules.cleanSetting(true)).to.equal(true)
			expect(VisitRules.cleanSetting("no")).to.equal(nil)
			expect(VisitRules.cleanSetting(0)).to.equal(nil)
		end)
	end)
end
