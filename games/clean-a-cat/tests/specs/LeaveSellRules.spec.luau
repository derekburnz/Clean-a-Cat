--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local HelperAwayRules = require(Shared:WaitForChild("HelperAwayRules"))
local LeaveSellRules = require(Shared:WaitForChild("LeaveSellRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WindowRules = require(Shared:WaitForChild("WindowRules"))

local function input(over: { [string]: any }): LeaveSellRules.Input
	local s: { [string]: any } = { checkin = false, ready = nil, days = 0, windowCats = 0 }
	for key, value in over do
		s[key] = value
	end
	return (s :: any) :: LeaveSellRules.Input
end

local function helpersOn(flag: string): boolean
	return flag == "helperAway" or flag == "workers"
end

return function()
	describe("LeaveSellRules", function()
		it("shows nothing that is not true", function()
			expect(#LeaveSellRules.hooks(input({}))).to.equal(0)
			-- no day taken yet: the first gift comes after a few minutes of play, not tomorrow
			expect(LeaveSellRules.reward(input({ checkin = true, days = 0 }))).to.equal(nil)
			expect(LeaveSellRules.reward(input({ checkin = false, days = 3 }))).to.equal(nil)
			expect(LeaveSellRules.reward(input({ checkin = true, days = 0 / 0 }))).to.equal(nil)
			expect(LeaveSellRules.earn(input({ windowCats = 0 / 0 }))).to.equal(nil)
			-- helpers hired but the pay for time away is off: nothing is promised
			expect(LeaveSellRules.earn(input({ helperLevels = { 3 } }))).to.equal(nil)
			expect(LeaveSellRules.earn(input({ helperLevels = { 3 } }), function()
				return false
			end)).to.equal(nil)
		end)

		it(
			"names tomorrow's day and gift from the list the Daily card and the server use",
			function()
				for _, lists in { { false, false }, { true, false }, { true, true } } do
					local plus, best = lists[1], lists[2]
					local list = CheckinRules.rewards(plus, best)
					for days = 1, CheckinRules.DAYS do
						local hook = LeaveSellRules.reward(
							input({ checkin = true, days = days, plus = plus, best = best })
						) :: LeaveSellRules.Hook
						local day = days % CheckinRules.DAYS + 1
						expect(hook.key).to.equal("reward")
						expect(hook.heading).to.equal(`DAY {day} REWARD`)
						expect(hook.icon).to.equal(CheckinViewRules.icon(list[day]))
						expect(hook.small).to.equal("Tomorrow")
						expect(#hook.big > 0).to.equal(true)
						expect(hook.line).to.equal(`Tomorrow: {hook.big}`)
					end
				end
			end
		)

		it("says a waiting gift is ready now, never tomorrow", function()
			local hook = LeaveSellRules.reward(input({ checkin = true, ready = 2, days = 1 }))
			assert(hook)
			expect(hook.heading).to.equal("DAY 2 REWARD")
			expect(hook.small).to.equal("Ready now!")
			-- the very first gift, waiting with no day taken yet
			local first = LeaveSellRules.reward(input({ checkin = true, ready = 1, days = 0 }))
			assert(first)
			expect(first.heading).to.equal("DAY 1 REWARD")
		end)

		it("says a coin day as its coins, grown by the week count", function()
			local hook =
				LeaveSellRules.reward(input({ checkin = true, days = 7, plus = true, week = 2 }))
			assert(hook)
			expect(hook.heading).to.equal("DAY 1 REWARD")
			expect(hook.big).to.equal("300 coins")
			local plain = LeaveSellRules.reward(input({ checkin = true, days = 2 }))
			assert(plain)
			expect(plain.big).to.equal("100 coins")
		end)

		it("shows the helpers' coins an hour exactly as the server pays an hour away", function()
			local levels = { 3, 2 }
			local hook =
				LeaveSellRules.earn(input({ helperLevels = levels, windowCats = 4 }), helpersOn)
			assert(hook)
			local hour = HelperAwayRules.coins(levels, 3600)
			expect(hour > 0).to.equal(true)
			expect(LeaveSellRules.helperRate(input({ helperLevels = levels }), helpersOn)).to.equal(
				hour
			)
			expect(hook.heading).to.equal("EARNS OFFLINE")
			expect(hook.big).to.equal(`+{Wallet.format(hour)}`)
			expect(hook.small).to.equal("an hour")
			expect(hook.note).to.equal(`up to {Wallet.format(HelperAwayRules.most(levels))} a day`)
			expect(hook.line).to.equal(`+{Wallet.format(hour)} an hour`)
		end)

		it("with no helper shows the window cats' one hour jar and says it is one hour", function()
			local hook = LeaveSellRules.earn(input({ windowCats = 4 }), helpersOn)
			assert(hook)
			local jar = WindowRules.tips(4, WindowRules.JAR_SECONDS, true)
			expect(hook.big).to.equal(`+{Wallet.format(jar)}`)
			expect(hook.note).to.equal("for 1 hour away")
		end)

		it("puts the reward first and what is earned second", function()
			local hooks = LeaveSellRules.hooks(
				input({ checkin = true, days = 1, helperLevels = { 1 } }),
				helpersOn
			)
			expect(#hooks).to.equal(2)
			expect(hooks[1].key).to.equal("reward")
			expect(hooks[2].key).to.equal("earn")
		end)

		it("gives a computer big cards beside the menu and no banner", function()
			local layout = LeaveSellRules.layout(1920, 1080, 58)
			local cards = layout.cards
			assert(cards)
			expect(layout.banner).to.equal(nil)
			expect(cards.left.w).to.equal(LeaveSellRules.MAX_SIDE_PX)
			-- clear of the menu in the middle, and of the top bar
			local menuLeft = (1920 - LeaveSellRules.MENU_PX) / 2
			expect(cards.left.x + cards.left.w <= menuLeft).to.equal(true)
			expect(cards.right.x >= menuLeft + LeaveSellRules.MENU_PX).to.equal(true)
			expect(cards.left.y >= 58).to.equal(true)
			expect(cards.left.y + cards.left.h <= 1080).to.equal(true)
		end)

		it(
			"gives a phone the banner in the top bar strip, clear of Roblox's buttons and a notch",
			function()
				for _, size in { { 844, 390 }, { 705, 338 }, { 667, 375 } } do
					local layout = LeaveSellRules.layout(size[1], size[2], 58)
					local banner = layout.banner
					assert(banner)
					expect(banner.x >= LeaveSellRules.EDGE_PX + LeaveSellRules.BUTTONS_PX).to.equal(
						true
					)
					expect(banner.x + banner.w <= size[1] - LeaveSellRules.EDGE_PX).to.equal(true)
					expect(banner.y >= 0).to.equal(true)
					expect(banner.y + banner.h <= 58).to.equal(true)
					-- the cards wait behind the menu, inside the screen
					local cards = layout.cards
					assert(cards)
					expect(cards.left.x >= LeaveSellRules.EDGE_PX).to.equal(true)
					expect(cards.right.x + cards.right.w <= size[1] - LeaveSellRules.EDGE_PX).to.equal(
						true
					)
					expect(cards.left.x + cards.left.w < cards.right.x).to.equal(true)
				end
			end
		)

		it(
			"gives a narrow strip a narrow card with the banner, and too narrow a strip the banner alone",
			function()
				local tablet = LeaveSellRules.layout(1180, 820, 58)
				assert(tablet.cards)
				assert(tablet.banner)
				expect(tablet.cards.left.w >= LeaveSellRules.MIN_SIDE_PX).to.equal(true)
				local small = LeaveSellRules.layout(1024, 600, 58)
				expect(small.cards).to.equal(nil)
				assert(small.banner)
				local none = LeaveSellRules.layout(0 / 0, 600, 58)
				expect(none.cards).to.equal(nil)
				expect(none.banner).to.equal(nil)
			end
		)

		it("shows the cards or the banner, never both, with leaveOnce (issue 3706)", function()
			for _, size in
				{
					{ 1180, 820 },
					{ 1280, 720 },
					{ 1920, 1080 },
					{ 1024, 600 },
					{ 844, 390 },
					{ 667, 375 },
				}
			do
				local layout = LeaveSellRules.layout(size[1], size[2], 58, true)
				expect(layout.cards ~= nil and layout.banner ~= nil).to.equal(false)
				expect(layout.cards ~= nil or layout.banner ~= nil).to.equal(true)
			end
			local tablet = LeaveSellRules.layout(1180, 820, 58, true)
			assert(tablet.cards)
			expect(tablet.banner).to.equal(nil)
			local phone = LeaveSellRules.layout(844, 390, 58, true)
			expect(phone.cards).to.equal(nil)
			assert(phone.banner)
		end)

		it("splits every screen in two halves clear of Roblox's buttons (issue 4580)", function()
			for _, s in { { 844, 390, 47 }, { 705, 338, 0 }, { 667, 375, 0 }, { 1024, 600, 0 } } do
				for _, bar in { 0, 184, 300, 9000 } do
					local at = LeaveSellRules.halves(s[1], s[2], 58, s[3], s[3], bar)
					assert(at)
					expect(at.beside).to.equal(false)
					expect(at.left.x >= s[3] + LeaveSellRules.BAR_PX).to.equal(true)
					expect(at.left.x + at.left.w < at.split).to.equal(true)
					expect(at.right.x > at.split).to.equal(true)
					expect(at.right.x + at.right.w <= s[1] - s[3]).to.equal(true)
					expect(at.left.w > 120).to.equal(true)
					expect(at.left.w).to.equal(at.right.w)
					expect(at.right.y + at.right.h <= LeaveSellRules.MENU_TOP_PX).to.equal(true)
					expect(#at.pics).to.equal(if s[3] > 0 then 4 else 0)
				end
			end
			for _, s in { { 1180, 820 }, { 1920, 1080 } } do
				local at = LeaveSellRules.halves(s[1], s[2], 58, 0, 0, 184)
				assert(at)
				expect(at.beside).to.equal(true)
				expect(at.split).to.equal(s[1] / 2)
				local menuLeft = (s[1] - LeaveSellRules.MENU_PX) / 2
				expect(at.left.x + at.left.w <= menuLeft).to.equal(true)
				expect(at.right.x >= s[1] - menuLeft).to.equal(true)
			end
			expect(LeaveSellRules.halves(0 / 0, 390, 58, 0, 0, 184)).to.equal(nil)
		end)

		it("says when and what on a half (issue 4580)", function()
			local reward = LeaveSellRules.reward(input({ checkin = true, days = 1 }))
			assert(reward)
			local over, under = LeaveSellRules.halfWords(reward)
			expect(over).to.equal("DAY 2 TOMORROW")
			expect(under).to.equal(reward.big)
			local ready = LeaveSellRules.reward(input({ checkin = true, days = 6, ready = 7 }))
			assert(ready)
			expect((LeaveSellRules.halfWords(ready))).to.equal("DAY 7 READY NOW!")
			local earn = LeaveSellRules.earn(input({ windowCats = 4 }))
			assert(earn)
			local top, coins = LeaveSellRules.halfWords(earn)
			expect(top).to.equal("EARNS OFFLINE")
			expect(coins).to.equal(`{earn.big} an hour`)
		end)

		it("names the gift first on the banner with leaveOnce (issue 3706)", function()
			local function once(flag: string): boolean
				return flag == LeaveSellRules.ONCE_FLAG
			end
			local now =
				LeaveSellRules.reward(input({ checkin = true, ready = 1, days = 0 }), once) :: LeaveSellRules.Hook
			expect(now.line).to.equal(`{now.big}, ready now!`)
			local later =
				LeaveSellRules.reward(input({ checkin = true, days = 2 }), once) :: LeaveSellRules.Hook
			expect(later.line).to.equal(`{later.big} tomorrow`)
			local old =
				LeaveSellRules.reward(input({ checkin = true, ready = 1, days = 0 })) :: LeaveSellRules.Hook
			expect(old.line).to.equal(`Ready now!: {old.big}`)
		end)

		it("says when over the gift on a banner too narrow for one line (leaveFit)", function()
			local function once(flag: string): boolean
				return flag == LeaveSellRules.ONCE_FLAG
			end
			local now =
				LeaveSellRules.reward(input({ checkin = true, ready = 1, days = 0 }), once) :: LeaveSellRules.Hook
			local heading, line = LeaveSellRules.bannerWords(now, 100, 120)
			expect(heading).to.equal(now.heading)
			expect(line).to.equal(now.line)
			heading, line = LeaveSellRules.bannerWords(now, 130, 120)
			expect(heading).to.equal("READY NOW!")
			expect(line).to.equal(now.big)
			local later =
				LeaveSellRules.reward(input({ checkin = true, days = 2 }), once) :: LeaveSellRules.Hook
			heading = LeaveSellRules.bannerWords(later, 130, 120)
			expect(heading).to.equal("TOMORROW")
		end)

		it("fits words to their box, never under the floor", function()
			expect(LeaveSellRules.fitSize(500, 100, 250, 76, 14, 1)).to.equal(50)
			expect(LeaveSellRules.fitSize(500, 100, 250, 40, 14, 1)).to.equal(40)
			expect(LeaveSellRules.fitSize(5000, 100, 250, 76, 14, 1)).to.equal(14)
			expect(LeaveSellRules.fitSize(0, 100, 250, 76, 14)).to.equal(14)
			expect(LeaveSellRules.fitSize(500, 100, 250, 76, 14) < 50).to.equal(true)
		end)
	end)
end
