--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local HelperAwayRules = require(Shared:WaitForChild("HelperAwayRules"))
local PauseSummaryRules = require(Shared:WaitForChild("PauseSummaryRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WindowRules = require(Shared:WaitForChild("WindowRules"))

local function input(over: { [string]: any }): PauseSummaryRules.Input
	local s: { [string]: any } = { windowCats = 0, checkin = false, ready = nil, days = 0 }
	for key, value in over do
		s[key] = value
	end
	return (s :: any) :: PauseSummaryRules.Input
end

local function keys(rows: { PauseSummaryRules.Row }): string
	local out = {}
	for _, row in rows do
		table.insert(out, row.key)
	end
	return table.concat(out, ",")
end

return function()
	describe("PauseSummaryRules", function()
		it("shows nothing that is not true", function()
			expect(#PauseSummaryRules.rows(input({}))).to.equal(0)
			expect(#PauseSummaryRules.rows(input({ checkin = true, days = 0 }))).to.equal(0)
			expect(#PauseSummaryRules.rows(input({ windowCats = 0 / 0 }))).to.equal(0)
		end)

		it("says what the window cats tip while away, up to the one hour jar", function()
			local rows = PauseSummaryRules.rows(input({ windowCats = 2 }))
			local expected = WindowRules.tips(2, WindowRules.JAR_SECONDS, true)
			expect(expected > 0).to.equal(true)
			expect(PauseSummaryRules.awayCoins(2)).to.equal(expected)
			expect(rows[1].key).to.equal("away")
			expect(rows[1].big).to.equal(`+{expected}`)
			expect(PauseSummaryRules.rows(input({ windowCats = 4 }))[1].big).to.equal("+1,440")
		end)

		it("shows the helpers' most for a day away only with helperAway on (issue 2785)", function()
			local function on(flag: string): boolean
				return flag == "helperAway" or flag == "workers"
			end
			local function off(_flag: string): boolean
				return false
			end
			local most = HelperAwayRules.most({ 1 })
			expect(most > 0).to.equal(true)
			local rows = PauseSummaryRules.rows(input({ windowCats = 2, helperLevels = { 1 } }), on)
			expect(keys(rows)).to.equal("away,helpers")
			expect(rows[2].icon).to.equal("Helpers")
			expect(rows[2].big).to.equal(`+{Wallet.format(most)}`)
			expect(keys(PauseSummaryRules.rows(input({ helperLevels = { 1 } }), off))).to.equal("")
			expect(keys(PauseSummaryRules.rows(input({ helperLevels = {} }), on))).to.equal("")
		end)

		it("names tomorrow's gift, or the one waiting now, and the days so far", function()
			local rows = PauseSummaryRules.rows(input({ checkin = true, days = 2 }))
			expect(keys(rows)).to.equal("gift,days")
			expect(rows[1].small).to.equal(`day 3: {CheckinRules.REWARDS[3].text}`)
			expect(rows[2].dots).to.equal(2)
			expect(rows[2].big).to.equal("2 of 7")
			local waiting = PauseSummaryRules.rows(input({ checkin = true, ready = 3, days = 2 }))
			expect(waiting[1].big).to.equal("Gift ready!")
		end)

		it("shows the first open quest with its progress", function()
			local rows = PauseSummaryRules.rows(input({
				quests = {
					{ id = "x", text = "Done one", goal = 1, progress = 1, done = true },
					{ id = "y", text = "Wash 5 cats", goal = 5, progress = 2, done = false },
				},
			}))
			expect(keys(rows)).to.equal("quest")
			expect(rows[1].big).to.equal("Wash 5 cats")
			expect(rows[1].small).to.equal("2 / 5")
			expect(rows[1].fill).to.equal(0.4)
		end)

		it("keeps at most four rows", function()
			local rows = PauseSummaryRules.rows(input({
				windowCats = 4,
				checkin = true,
				days = 7,
				quests = {
					{ id = "y", text = "Wash 5 cats", goal = 5, progress = 0, done = false },
				},
			}))
			expect(keys(rows)).to.equal("away,gift,days,quest")
			expect(#rows <= PauseSummaryRules.MAX_ROWS).to.equal(true)
		end)

		it("never hurries or blames", function()
			local rows = PauseSummaryRules.rows(input({
				windowCats = 4,
				checkin = true,
				days = 3,
				quests = {
					{ id = "y", text = "Wash 5 cats", goal = 5, progress = 0, done = false },
				},
			}))
			for _, row in rows do
				for _, word in
					{ "hurry", "miss", "lose", "only", "last chance", "don't leave", "stay" }
				do
					expect(string.find(string.lower(row.big .. " " .. row.small), word, 1, true)).to.equal(
						nil
					)
				end
			end
		end)

		it("puts the cards beside the menu, or leaves them out when there is no room", function()
			expect(PauseSummaryRules.sideWidth(1920)).to.equal(PauseSummaryRules.MAX_SIDE_PX)
			expect(PauseSummaryRules.sideWidth(1366)).to.equal(221)
			expect(PauseSummaryRules.sideWidth(1280)).to.equal(178)
			expect(PauseSummaryRules.sideWidth(1180)).to.equal(nil)
			expect(PauseSummaryRules.sideWidth(844)).to.equal(nil)
			expect(PauseSummaryRules.sideWidth(0 / 0)).to.equal(nil)
		end)

		it("fits the phone chips across the screen and caps them (issue 2721)", function()
			local w = PauseSummaryRules.chipWidth(844, 4, 56)
			expect(4 * w + 3 * PauseSummaryRules.GAP_PX <= 844 - 112).to.equal(true)
			expect(PauseSummaryRules.chipWidth(2000, 1, 56)).to.equal(PauseSummaryRules.MAX_CHIP_PX)
			expect(PauseSummaryRules.chipWidth(844, 0, 56)).to.equal(0)
			expect(PauseSummaryRules.chipWidth(0 / 0, 2, 56)).to.equal(0)
		end)

		it("drops the gift days chip first on a narrow phone, keeps all on a wide one", function()
			local rows = PauseSummaryRules.rows({
				windowCats = 4,
				checkin = true,
				days = 2,
				quests = {
					{ id = "wash5", text = "Wash 5 cats", goal = 5, progress = 2, done = false },
				},
			})
			expect(#rows).to.equal(4)
			expect(#PauseSummaryRules.phoneRows(rows, 1180, 48)).to.equal(4)
			local small = PauseSummaryRules.phoneRows(rows, 667, 48)
			expect(#small).to.equal(3)
			for _, r in small do
				expect(r.key).never.to.equal("days")
			end
			expect(#PauseSummaryRules.phoneRows(rows, 200, 48)).to.equal(1)
		end)

		it("shows a quest's count on its phone chip, other rows their big words", function()
			local rows = PauseSummaryRules.rows({
				windowCats = 4,
				checkin = true,
				days = 2,
				quests = {
					{ id = "wash5", text = "Wash 5 cats", goal = 5, progress = 2, done = false },
				},
			})
			for _, r in rows do
				expect(PauseSummaryRules.chipText(r)).to.equal(
					if r.key == "quest" then "2 / 5" else r.big
				)
			end
		end)
	end)
end
