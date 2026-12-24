--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalCardRules = require(Shared:WaitForChild("GoalCardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("GoalCardRules", function()
		it("is off by default and stands on goalTapAll (issue 3335)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GoalCardRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, GoalCardRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, GoalCardRules.NEEDS) ~= nil).to.equal(true)
			expect(GoalCardRules.on(function(flag: string)
				return flag == GoalCardRules.FLAG
			end)).to.equal(false)
		end)

		it("fills the bar by the count, and all the way for a finished goal", function()
			expect(GoalCardRules.fill("2 / 5", false)).to.equal(0.4)
			expect(GoalCardRules.fill("0 / 3", nil)).to.equal(0)
			expect(GoalCardRules.fill("9 / 3", nil)).to.equal(1)
			expect(GoalCardRules.fill(nil, false)).to.equal(0) -- a goal done in one go: an empty bar
			expect(GoalCardRules.fill(nil, true)).to.equal(1)
			expect(GoalCardRules.fill("2 / 5", true)).to.equal(1)
			expect(GoalCardRules.fill("soon", nil)).to.equal(0)
		end)

		it("gives the button its width, none for a goal that pays by itself", function()
			expect(GoalCardRules.button("go")).to.equal(GoalCardRules.GO)
			expect(GoalCardRules.button("claim")).to.equal(GoalCardRules.CLAIM)
			expect(GoalCardRules.button(nil)).to.equal(0)
			-- (questTapClaim, issue 4297) room for the coin beside the word
			expect(GoalCardRules.button("claim", true)).to.equal(GoalCardRules.CLAIM_PICTURED)
			-- a larger Roblox text size draws a wider word: the pill grows and still leaves the card's foot room
			expect(GoalCardRules.claimWide(40) <= GoalCardRules.CLAIM_PICTURED).to.equal(true)
			expect(GoalCardRules.claimWide(80)).to.equal(130)
		end)

		it("gives the bar what the count and button leave, or leaves it out", function()
			expect(GoalCardRules.bar(176, 0, 64)).to.equal(106)
			expect(GoalCardRules.bar(176, 40, 64)).to.equal(60)
			expect(GoalCardRules.bar(176, 0, 0)).to.equal(176)
			expect(GoalCardRules.bar(176, 90, 64)).to.equal(0) -- under BAR_LEAST: the count keeps the room
		end)
	end)
end
