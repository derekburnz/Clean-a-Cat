--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestClaimRules = require(Shared:WaitForChild("QuestClaimRules"))

local function goal(id: string, ready: boolean?, reward: string?): GoalAutoRules.Goal
	return { id = id, ready = ready, reward = reward or "+25" }
end

return function()
	describe("GoalAutoRules", function()
		it("is off by default and stands on guideClaim (issue 3334)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GoalAutoRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, GoalAutoRules.FLAG) ~= nil).to.equal(true)
			expect(GoalAutoRules.NEEDS).to.equal(GuideRules.CLAIM_FLAG)
			expect(GoalAutoRules.on(function(flag: string)
				return flag == GoalAutoRules.FLAG
			end)).to.equal(false)
			expect(GoalAutoRules.on(function(flag: string)
				return flag ~= QuestClaimRules.FLAG
			end)).to.equal(true)
		end)

		it(
			"leaves the claim to the player's tap with questTapClaim, coins still flying (issue 4297)",
			function()
				local function all(flag: string): boolean
					return flag ~= "mainQuestNow" -- (issue 4722) with it the server pays: MainQuestPayRules.spec
				end
				expect(GoalAutoRules.on(all)).to.equal(false)
				expect(GoalAutoRules.flies(all)).to.equal(true)
				-- goalAutoClaim off: a tap still finds the goal quickly and flies the coins
				local function tapOnly(flag: string): boolean
					return flag ~= GoalAutoRules.FLAG and flag ~= "mainQuestNow"
				end
				expect(GoalAutoRules.flies(tapOnly)).to.equal(true)
				expect(GoalAutoRules.checkEvery(tapOnly)).to.equal(GoalAutoRules.CHECK)
				-- neither: as before
				expect(GoalAutoRules.flies(function(flag: string)
					return flag ~= GoalAutoRules.FLAG and flag ~= QuestClaimRules.FLAG
				end)).to.equal(false)
			end
		)

		it("looks for finished goals sooner with the switch on", function()
			expect(GoalAutoRules.checkEvery(function(_flag: string)
				return true
			end) <= 0.5).to.equal(true)
			expect(GoalAutoRules.checkEvery(function(_flag: string)
				return false
			end)).to.equal(2)
			expect(GoalAutoRules.BEAT <= 0.5).to.equal(true)
		end)

		it("reads the coins out of the reward words", function()
			expect(GoalAutoRules.amount("+25")).to.equal(25)
			expect(GoalAutoRules.amount("+1200")).to.equal(1200)
			expect(GoalAutoRules.amount("")).to.equal(0)
		end)

		it("counts a pay only when a done goal moves on", function()
			expect(GoalAutoRules.paid(goal("hireJo", true), goal("wash3", false))).to.equal(25)
			-- the next goal is done already too: the first still paid
			expect(GoalAutoRules.paid(goal("hireJo", true), goal("hireSam", true))).to.equal(25)
			-- a repeating goal starts again under the same id
			expect(GoalAutoRules.paid(goal("washMore", true, "+40"), goal("washMore", false))).to.equal(
				40
			)
		end)

		it("counts no pay at join, for a count going up or the card going away", function()
			expect(GoalAutoRules.paid(nil, goal("wash3", true))).to.equal(0)
			expect(GoalAutoRules.paid(goal("wash3", false), goal("wash3", false))).to.equal(0)
			expect(GoalAutoRules.paid(goal("wash3", false), goal("wash3", true))).to.equal(0)
			expect(GoalAutoRules.paid(goal("wash3", true), goal("wash3", true))).to.equal(0)
			expect(GoalAutoRules.paid(goal("wash3", true), nil)).to.equal(0)
		end)

		it("flies a few coins for a small pay and never a crowd for a big one", function()
			expect(GoalAutoRules.coins(0)).to.equal(0)
			expect(GoalAutoRules.coins(5)).to.equal(GoalAutoRules.COINS_LEAST)
			expect(GoalAutoRules.coins(50)).to.equal(5)
			expect(GoalAutoRules.coins(5000)).to.equal(GoalAutoRules.COINS_MOST)
		end)

		it("moves each coin from the card to the balance and hides it after", function()
			local along, bow, seen = GoalAutoRules.at(0, 1)
			expect(along).to.equal(0)
			expect(seen).to.equal(0)
			expect(bow).to.equal(0)
			local half = GoalAutoRules.SECONDS / 2
			along, bow, seen = GoalAutoRules.at(half, 1)
			expect(along > 0 and along < 0.5).to.equal(true) -- eased in: under half way at half time
			expect(seen).to.equal(1)
			expect(bow > 0).to.equal(true)
			local _, bow2 = GoalAutoRules.at(half + GoalAutoRules.GAP, 2)
			expect(bow2 < 0).to.equal(true) -- the second coin bows the other way
			along, _, seen = GoalAutoRules.at(GoalAutoRules.total(3), 3)
			expect(along).to.equal(1)
			expect(seen).to.equal(0)
			-- the last coin has not left when the first does
			local _, _, late = GoalAutoRules.at(0.01, 3)
			expect(late).to.equal(0)
		end)
	end)
end
