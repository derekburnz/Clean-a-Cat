--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AskRules = require(Shared:WaitForChild("AskRules"))
	local PopupHoldRules = require(Shared:WaitForChild("PopupHoldRules"))

	describe("PopupHoldRules", function()
		it("holds everything during a wash and for a calm moment after it", function()
			local s = PopupHoldRules.new()
			expect(PopupHoldRules.held(s, 0)).to.equal(false)
			PopupHoldRules.see(s, 10, true, false) -- the wash starts
			for t = 10, 100, 10 do
				expect(PopupHoldRules.held(s, t)).to.equal(true)
			end
			PopupHoldRules.see(s, 100, false, false) -- the wash ends
			expect(PopupHoldRules.held(s, 100 + PopupHoldRules.AFTER_WASH - 0.1)).to.equal(true)
			expect(PopupHoldRules.held(s, 100 + PopupHoldRules.AFTER_WASH)).to.equal(false)
		end)

		it("shows one pop-up at a time, with a gap after the reward popup", function()
			local s = PopupHoldRules.new()
			PopupHoldRules.see(s, 0, false, true) -- the reward popup is up
			expect(PopupHoldRules.held(s, 1)).to.equal(true)
			expect(PopupHoldRules.washHeld(s, 1)).to.equal(false) -- not a wash: the popup itself may show
			PopupHoldRules.see(s, 5, false, false)
			expect(PopupHoldRules.held(s, 5 + PopupHoldRules.POP_GAP - 0.1)).to.equal(true)
			expect(PopupHoldRules.held(s, 5 + PopupHoldRules.POP_GAP)).to.equal(false)
		end)

		it("opens no menu by itself in the first session", function()
			expect(PopupHoldRules.firstSession(1)).to.equal(true)
			expect(PopupHoldRules.firstSession(nil)).to.equal(true)
			expect(PopupHoldRules.firstSession(2)).to.equal(false)
			expect(PopupHoldRules.mayAsk("checkin", 1)).to.equal(false)
			expect(PopupHoldRules.mayAsk("checkin", nil)).to.equal(false)
			expect(PopupHoldRules.mayAsk("checkin", 2)).to.equal(true)
			expect(PopupHoldRules.mayAsk("gift", 1)).to.equal(true) -- a bubble, not a menu
		end)

		it("knows every self opening ask", function()
			for id in PopupHoldRules.SELF_OPENING do
				expect(AskRules.known(id)).to.equal(true)
			end
		end)
	end)
end
