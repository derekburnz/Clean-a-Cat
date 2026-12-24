--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GiveUpClearRules = require(Shared:WaitForChild("GiveUpClearRules")) :: any

	describe("GiveUpClearRules (giveUpClear, issue 4170)", function()
		it("sends the cat back to the counter only while a place is free there", function()
			expect(GiveUpClearRules.room(0, 3)).to.equal(true)
			expect(GiveUpClearRules.room(2, 3)).to.equal(true)
			expect(GiveUpClearRules.room(3, 3)).to.equal(false)
			expect(GiveUpClearRules.room(4, 3)).to.equal(false)
			expect(GiveUpClearRules.goesHome(2, 3)).to.equal(false)
			expect(GiveUpClearRules.goesHome(3, 3)).to.equal(true)
		end)

		it("never fills the counter past its places, however many washes are given up", function()
			-- the line as the player sees it after a Give up: the cat back in front plus those waiting, or just those
			-- waiting when its owner went home (the front one then holds the next cat at the door)
			for places = 1, 6 do
				for waiting = 0, places do
					local shown = if GiveUpClearRules.goesHome(waiting, places)
						then waiting
						else waiting + 1
					expect(shown <= places).to.equal(true)
				end
			end
		end)

		it("never sends a special visitor home", function()
			expect(GiveUpClearRules.goesHome(3, 3, true)).to.equal(false)
			expect(GiveUpClearRules.goesHome(3, 3, false)).to.equal(true)
		end)

		it(
			"picks the newest of the player's own waiting owners of that cat, never a helper's",
			function()
				local owners = {
					{ kind = "Tabby" },
					{ kind = "Calico" },
					{ kind = "Tabby", helper = "h1" },
				}
				expect(GiveUpClearRules.ownerOf(owners, "Tabby")).to.equal(1)
				expect(GiveUpClearRules.ownerOf(owners, "Calico")).to.equal(2)
				expect(GiveUpClearRules.ownerOf(owners, nil)).to.equal(2)
				expect(GiveUpClearRules.ownerOf(owners, "Siamese")).to.equal(nil)
				expect(GiveUpClearRules.ownerOf({}, "Tabby")).to.equal(nil)
				-- an owner whose cat is not known still counts: better the seat is freed
				expect(GiveUpClearRules.ownerOf({ { kind = nil } }, "Tabby")).to.equal(1)
			end
		)
	end)
end
