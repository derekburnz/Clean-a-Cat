--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsOneRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RewardsOneRules"))

local function all(_window: string): boolean
	return true
end

return function()
	describe("RewardsOneRules", function()
		it("lights the button when any shown tab has a reward ready", function()
			expect(RewardsOneRules.lit({}, all)).to.equal(false)
			expect(RewardsOneRules.lit({ PlayGifts = true }, all)).to.equal(true)
			expect(RewardsOneRules.lit({ Advent = true }, all)).to.equal(true)
			expect(RewardsOneRules.lit({ Quests = true }, all)).to.equal(false)
		end)

		it("ignores a tab that may not show", function()
			local function noAdvent(window: string): boolean
				return window ~= "Advent"
			end
			expect(RewardsOneRules.lit({ Advent = true }, noAdvent)).to.equal(false)
			expect(RewardsOneRules.pick({ Advent = true }, noAdvent)).to.equal("Checkin")
		end)

		it("opens the first tab with a reward ready, else Daily", function()
			expect(RewardsOneRules.pick({}, all)).to.equal("Checkin")
			expect(RewardsOneRules.pick({ PlayGifts = true }, all)).to.equal("PlayGifts")
			expect(RewardsOneRules.pick({ PlayGifts = true, Advent = true }, all)).to.equal(
				"Advent"
			)
			expect(RewardsOneRules.pick({ PlayGifts = true, Checkin = true }, all)).to.equal(
				"Checkin"
			)
		end)

		it("knows its tabs", function()
			expect(RewardsOneRules.isTab("PlayGifts")).to.equal(true)
			expect(RewardsOneRules.isTab("Quests")).to.equal(false)
		end)
	end)
end
