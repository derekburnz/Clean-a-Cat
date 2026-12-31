--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GiveUpRules = require(Shared:WaitForChild("GiveUpRules")) :: any

	describe("GiveUpRules (giveUp, issue 3363)", function()
		it("lets a customer's cat in mid wash go back, and nothing else", function()
			local cat = { kind = "Tabby", stage = "dirty" }
			expect(GiveUpRules.allowed(cat)).to.equal(true)
			expect(GiveUpRules.allowed({ kind = "Tabby", stage = "styled" })).to.equal(true)
			expect(GiveUpRules.allowed({ kind = nil, stage = "dirty" })).to.equal(false)
			expect(GiveUpRules.allowed({ kind = "Tabby", stage = "done" })).to.equal(false)
			expect(GiveUpRules.allowed({ kind = "Tabby", stage = "styled", photoTaken = true })).to.equal(
				false
			)
			expect(GiveUpRules.allowed({ kind = "Suds", stage = "dirty", mascot = true })).to.equal(
				false
			)
			expect(GiveUpRules.allowed({ kind = "Tabby", stage = "dirty", stray = true })).to.equal(
				false
			)
			expect(GiveUpRules.allowed({ kind = "Tabby", stage = "dirty", tutorial = true })).to.equal(
				false
			)
		end)

		it(
			"shows only with the switch on, the first minutes over, mid wash, for a customer's cat",
			function()
				expect(GiveUpRules.shows(true, true, true, false, false)).to.equal(true)
				expect(GiveUpRules.shows(false, true, true, false, false)).to.equal(false)
				expect(GiveUpRules.shows(true, false, true, false, false)).to.equal(false)
				expect(GiveUpRules.shows(true, true, false, false, false)).to.equal(false)
				expect(GiveUpRules.shows(true, true, true, true, false)).to.equal(false)
				expect(GiveUpRules.shows(true, true, true, false, true)).to.equal(false)
			end
		)

		it("has the corner on a touch screen too while walking is paused (washTidy)", function()
			for _, scale in { 0.75, 1, 1.3 } do
				expect(GiveUpRules.left(true, scale, true)).to.equal(GiveUpRules.left(false, scale))
				expect(GiveUpRules.left(true, scale, false)).to.equal(GiveUpRules.left(true, scale))
			end
		end)

		it("asks first and gives up on a second tap inside the time", function()
			local confirmed, at = GiveUpRules.tap(nil, 10)
			expect(confirmed).to.equal(false)
			expect(at).to.equal(10)
			local again, left = GiveUpRules.tap(at, 10 + GiveUpRules.CONFIRM_SECONDS)
			expect(again).to.equal(true)
			expect(left).to.equal(nil)
			local late, restart = GiveUpRules.tap(at, 10 + GiveUpRules.CONFIRM_SECONDS + 0.1)
			expect(late).to.equal(false)
			expect(restart).to.equal(10 + GiveUpRules.CONFIRM_SECONDS + 0.1)
			expect(GiveUpRules.word(false)).to.equal("Give up")
			expect(GiveUpRules.word(true)).to.equal("Sure?")
		end)

		it(
			"stands in the corner, right of the thumbstick on a touch screen, and is never under a tap",
			function()
				for _, scale in { 0.75, 1, 1.3 } do
					expect(GiveUpRules.left(false, scale) <= 20).to.equal(true)
					expect(
						GiveUpRules.left(true, scale) >= GiveUpRules.ZONE_WIDE + GiveUpRules.CLEAR
					).to.equal(true)
					expect(GiveUpRules.height(scale) >= 44).to.equal(true)
				end
			end
		)

		it(
			"lets one of a new spa's first customers go once the first minutes are over (giveUpSure)",
			function()
				local cat = { kind = "Tabby", stage = "dirty", tutorial = true }
				expect(GiveUpRules.allowed(cat, false)).to.equal(false)
				expect(GiveUpRules.allowed(cat, true)).to.equal(true)
				-- never the kitten or a stray, tutorial done or not
				expect(GiveUpRules.allowed({ kind = "Suds", stage = "dirty", mascot = true }, true)).to.equal(
					false
				)
				expect(GiveUpRules.allowed({ kind = "Tabby", stage = "dirty", stray = true }, true)).to.equal(
					false
				)
			end
		)

		it("answers every ask that names a cat (giveUpSure, issue 4169)", function()
			-- the cat named sits in the tub: it goes when it may, and stays when it may not
			expect(GiveUpRules.answer(5, 5, nil, true)).to.equal("wash")
			expect(GiveUpRules.answer(5, 5, nil, false)).to.equal("none")
			-- the server's cat is at the door, in the arms, another cat or none: the device's cat is cleared
			expect(GiveUpRules.answer(5, 5, "door", true)).to.equal("clear")
			expect(GiveUpRules.answer(5, 5, "arms", true)).to.equal("clear")
			expect(GiveUpRules.answer(5, 6, nil, true)).to.equal("clear")
			expect(GiveUpRules.answer(5, nil, nil, false)).to.equal("clear")
			-- a device that names no cat is treated as before the switch
			expect(GiveUpRules.answer(nil, 5, nil, true)).to.equal("wash")
			expect(GiveUpRules.answer(nil, 5, "door", true)).to.equal("none")
			expect(GiveUpRules.answer(nil, nil, nil, false)).to.equal("none")
		end)

		it(
			"asks again past the remote's rate limit while the cat is still there (giveUpSure)",
			function()
				expect(GiveUpRules.RESEND_SECONDS > 2).to.equal(true) -- RequestGiveUp: 1 each 2 seconds
				expect(GiveUpRules.RESEND_TRIES >= 1).to.equal(true)
				expect(GiveUpRules.asksAgain(true, true, 2)).to.equal(true)
				expect(GiveUpRules.asksAgain(true, true, 0)).to.equal(false)
				expect(GiveUpRules.asksAgain(false, true, 2)).to.equal(false) -- the cat left: answered
				expect(GiveUpRules.asksAgain(true, false, 2)).to.equal(false)
			end
		)

		it("comes back at the photo for a player who is stuck (giveUpPhoto, issue 5400)", function()
			expect(GiveUpRules.PHOTO_FLAG).to.equal("giveUpPhoto")
			expect(GiveUpRules.PHOTO_SECONDS > 5).to.equal(true) -- past the tip's own wait (CalmTipsRules.WAIT)
			expect(GiveUpRules.PHOTO_SECONDS <= 15).to.equal(true)
		end)
	end)
end
