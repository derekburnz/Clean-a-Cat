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

		it(
			"counts the quests done on the bar, only for a short list with questBar on (issue 4760)",
			function()
				local function on()
					return true
				end
				local function steps(place: number?, total: number?, ready: boolean?)
					local found = GoalCardRules.steps(place, total, ready, on)
					return if found then found.done else nil
				end
				expect(LiveFlags.OFF_BY_DEFAULT[GoalCardRules.BAR_FLAG]).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[GoalCardRules.GREEN_FLAG]).to.equal(true)
				expect(steps(1, 10, false)).to.equal(0)
				expect(steps(1, 10, true)).to.equal(1)
				expect(steps(5, 10, nil)).to.equal(4)
				expect(steps(10, 10, false)).to.equal(9)
				expect(steps(10, 10, true)).to.equal(10)
				expect(steps(3, 26, false)).to.equal(nil) -- the old, long list
				expect(steps(nil, nil, false)).to.equal(nil)
				expect(GoalCardRules.steps(1, 10, false, function(flag: string)
					return flag ~= GoalCardRules.BAR_FLAG
				end)).to.equal(nil)
				local fifth = GoalCardRules.steps(5, 10, false, on) :: GoalCardRules.Steps
				expect(GoalCardRules.part(fifth, 4)).to.equal("done")
				expect(GoalCardRules.part(fifth, 5)).to.equal("now")
				expect(GoalCardRules.part(fifth, 6)).to.equal("left")
				local paid = GoalCardRules.steps(5, 10, true, on) :: GoalCardRules.Steps
				expect(GoalCardRules.part(paid, 5)).to.equal("done")
				expect(GoalCardRules.part(paid, 6)).to.equal("left") -- the next quest is not on the card yet
			end
		)

		it("sizes the words by the screen alone, two rows high (issue 4760)", function()
			expect(GoalCardRules.stepsBody(19, 1)).to.equal(54) -- a PC: 22 px words
			expect(GoalCardRules.stepsBody(14, 0.6375)).to.equal(54) -- a phone, its card at 0.85 of 0.75
			expect(GoalCardRules.stepsBody(19, 0.6375) > 54).to.equal(true) -- textFloorTrue off: larger words, more room
			expect(GoalCardRules.stepsBody(1, 1) >= GoalCardRules.TILE).to.equal(true)
			expect(GoalCardRules.stepsButton(true)).to.equal(GoalCardRules.GO)
			expect(
				GoalCardRules.stepsButton(false)
					>= GoalCardRules.claimWide(66, GoalCardRules.PAD_KEY)
			).to.equal(true)
			expect(GoalCardRules.count("1 / 2")).to.equal("1/2")
			expect(GoalCardRules.count(nil)).to.equal("")
		end)
	end)
end
