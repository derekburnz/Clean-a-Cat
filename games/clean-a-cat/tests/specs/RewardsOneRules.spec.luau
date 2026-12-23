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

		it("opens the tab the goal asks for first (dailyGoal, issue 4136)", function()
			-- "Claim a check in gift" with a play gift ready: Daily, not Play gifts
			local want = RewardsOneRules.goalTab("Checkin", true)
			expect(want).to.equal("Checkin")
			expect(RewardsOneRules.pick({ PlayGifts = true }, all, want)).to.equal("Checkin")
			-- "Open a play gift" with a daily gift ready: Play gifts
			expect(
				RewardsOneRules.pick(
					{ Checkin = true, PlayGifts = true },
					all,
					RewardsOneRules.goalTab("PlayGifts", true)
				)
			).to.equal("PlayGifts")
			-- switch off, no goal window, or a window that is not a Rewards tab: as before
			expect(RewardsOneRules.goalTab("Checkin", false)).to.equal(nil)
			expect(RewardsOneRules.goalTab(nil, true)).to.equal(nil)
			expect(RewardsOneRules.goalTab("Build", true)).to.equal(nil)
			expect(RewardsOneRules.pick({ PlayGifts = true }, all, nil)).to.equal("PlayGifts")
			expect(RewardsOneRules.pick({ PlayGifts = true }, all, "Build")).to.equal("PlayGifts")
			-- a goal tab that may not show does not win
			local function noPlay(window: string): boolean
				return window ~= "PlayGifts"
			end
			expect(RewardsOneRules.pick({ Advent = true }, noPlay, "PlayGifts")).to.equal("Advent")
		end)

		it("knows its tabs", function()
			expect(RewardsOneRules.isTab("PlayGifts")).to.equal(true)
			expect(RewardsOneRules.isTab("Quests")).to.equal(false)
		end)
	end)
end
