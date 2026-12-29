--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local LeaveLoudRules = require(Shared:WaitForChild("LeaveLoudRules"))
local LeaveSellRules = require(Shared:WaitForChild("LeaveSellRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))

local function input(over: { [string]: any }): LeaveLoudRules.Input
	local s: { [string]: any } = { checkin = false, ready = nil, days = 0, windowCats = 0 }
	for key, value in over do
		s[key] = value
	end
	return (s :: any) :: LeaveLoudRules.Input
end

local function helpersOn(flag: string): boolean
	return flag == "helperAway" or flag == "workers"
end

local function quest(progress: number, goal: number, done: boolean?): LeaveLoudRules.Quest
	return {
		id = "wash5",
		text = "Wash 5 customer cats",
		goal = goal,
		progress = progress,
		coins = 50,
		done = done == true,
	}
end

return function()
	describe("LeaveLoudRules", function()
		it("shows nothing that is not true", function()
			expect(#LeaveLoudRules.hooks(input({}))).to.equal(0)
			-- the first gift of a new save is not here yet
			expect(LeaveLoudRules.tomorrow(input({ checkin = true, days = 0 }))).to.equal(nil)
			expect(LeaveLoudRules.tomorrow(input({ checkin = false, days = 3 }))).to.equal(nil)
			expect(LeaveLoudRules.tomorrow(input({ checkin = true, days = 0 / 0 }))).to.equal(nil)
			expect(LeaveLoudRules.stay(input({ checkin = true, days = 3 }))).to.equal(nil)
			expect(LeaveLoudRules.stay(input({ playSeconds = 0 / 0 }))).to.equal(nil)
			-- helpers hired but their pay for time away is off
			expect(LeaveLoudRules.stay(input({ helperLevels = { 3 } }))).to.equal(nil)
		end)

		it("promises tomorrow the next gift of the list the server pays", function()
			for _, lists in { { false, false }, { true, false }, { true, true } } do
				local list = CheckinRules.rewards(lists[1], lists[2])
				for days = 1, CheckinRules.DAYS do
					local hook = LeaveLoudRules.tomorrow(
						input({ checkin = true, days = days, plus = lists[1], best = lists[2] })
					) :: LeaveLoudRules.Hook
					expect(hook.heading).to.equal("TOMORROW")
					expect(hook.icon).to.equal(
						CheckinViewRules.icon(list[days % CheckinRules.DAYS + 1])
					)
					expect(hook.big).to.equal(`FREE {hook.line}`)
				end
			end
		end)

		it("never says tomorrow while today's gift waits: that one comes first", function()
			local both = LeaveLoudRules.hooks(
				input({ checkin = true, ready = 1, days = 0, plus = true, best = true })
			)
			expect(#both).to.equal(2)
			expect(both[1].heading).to.equal("DAY~2 GIFT")
			expect(both[1].top).to.equal("DAY 2: FREE")
			expect(both[1].small).to.equal("After today's gift")
			expect(both[2].key).to.equal("stay")
			expect(both[2].heading).to.equal("FREE NOW")
			-- (dayTwoSure, issue 5297) a new save's next day is paid without today's claim, and only that one
			local function sure(flag: string): boolean
				return flag == CheckinRules.SURE_FLAG
			end
			local new = input({ checkin = true, ready = 1, days = 0, plus = true, best = true })
			expect((LeaveLoudRules.tomorrow(new, sure) :: LeaveLoudRules.Hook).heading).to.equal(
				"TOMORROW"
			)
			expect((LeaveLoudRules.hooks(new, sure)[2]).heading).to.equal("FREE NOW")
			for ready, days in { [1] = 7, [2] = 0, [3] = 2 } do
				local hook = LeaveLoudRules.tomorrow(
					input({ checkin = true, ready = ready, days = days, plus = true, best = true }),
					sure
				) :: LeaveLoudRules.Hook
				expect(hook.small).to.equal("After today's gift")
			end
			-- the last day waits: the next is day 1 of a new card
			local last = LeaveLoudRules.tomorrow(
				input({ checkin = true, ready = 7, days = 6, plus = true, best = true })
			) :: LeaveLoudRules.Hook
			expect(last.heading).to.equal("DAY~1 GIFT")
		end)

		it("names each kind of gift, with its coins beside it", function()
			local rich = CheckinRules.RICH_REWARDS
			expect((LeaveLoudRules.gift(rich[2], 1))).to.equal("EPIC PET")
			local name, coins = LeaveLoudRules.gift(rich[7], 1.5)
			expect(name).to.equal("LEGENDARY PET")
			expect(coins).to.equal(3000)
			expect((LeaveLoudRules.gift(rich[4], 1))).to.equal("2 STAR CRATES")
			expect((LeaveLoudRules.gift(CheckinRules.BEST_REWARDS[2], 1))).to.equal("10 SUPPLIES")
			local plain, extra = LeaveLoudRules.gift(CheckinRules.PLUS_REWARDS[1], 2)
			expect(plain).to.equal("300 COINS")
			expect(extra).to.equal(0)
		end)

		it("counts a play gift's minutes from its own clock", function()
			local first = PlayGiftRules.steps()[1]
			local soon =
				LeaveLoudRules.stay(input({ playSeconds = first.at - 61, playGot = 0 })) :: LeaveLoudRules.Hook
			expect(soon.heading).to.equal("FREE IN 2~MIN")
			expect(soon.top).to.equal("FREE IN 2 MIN")
			local now =
				LeaveLoudRules.stay(input({ playSeconds = first.at, playGot = 0 })) :: LeaveLoudRules.Hook
			expect(now.heading).to.equal("FREE NOW")
			local two = LeaveLoudRules.stay(
				input({ playSeconds = PlayGiftRules.steps()[2].at, playGot = 0 })
			) :: LeaveLoudRules.Hook
			expect(two.big).to.equal("2~GIFTS!")
			-- all taken: nothing is promised
			expect(LeaveLoudRules.stay(input({
				playSeconds = 9000,
				playGot = #PlayGiftRules.steps(),
			}))).to.equal(nil)
			-- too far off, and a build skip, are no reason to stay
			for index, step in PlayGiftRules.steps() do
				local far = LeaveLoudRules.stay(input({
					playSeconds = step.at - LeaveLoudRules.SOON_SECONDS - 1,
					playGot = index - 1,
				}))
				expect(far).to.equal(nil)
				if step.reward.credit then
					expect(LeaveLoudRules.stay(input({
						playSeconds = step.at,
						playGot = index - 1,
					}))).to.equal(nil)
				end
			end
		end)

		it("shows the quest nearest its end only once it is almost done", function()
			expect(LeaveLoudRules.stay(input({ quests = { quest(2, 5) } }))).to.equal(nil)
			expect(LeaveLoudRules.stay(input({ quests = { quest(5, 5, true) } }))).to.equal(nil)
			local hook = LeaveLoudRules.stay(
				input({ quests = { quest(3, 5), quest(9, 10), quest(4, 5) } })
			) :: LeaveLoudRules.Hook
			expect(hook.big).to.equal("9~/~10")
			expect(hook.note).to.equal("Pays 50 coins")
		end)

		it("says the coins earned offline alone, or as the last line of a reason", function()
			local alone =
				LeaveLoudRules.stay(input({ helperLevels = { 3 } }), helpersOn) :: LeaveLoudRules.Hook
			local sell =
				LeaveSellRules.earn(input({ helperLevels = { 3 } }), helpersOn) :: LeaveSellRules.Hook
			expect(alone.key).to.equal("earn")
			expect(alone.big).to.equal(sell.big)
			local with = LeaveLoudRules.stay(
				input({ helperLevels = { 3 }, playSeconds = 1e5, playGot = 0 }),
				helpersOn
			) :: LeaveLoudRules.Hook
			expect(with.key).to.equal("stay")
			expect(with.note).to.equal(`Offline: {sell.line}`)
			-- the window cats' jar holds one hour: never "an hour"
			local jar = LeaveLoudRules.stay(
				input({ windowCats = 4, playSeconds = 1e5, playGot = 0 }),
				helpersOn
			) :: LeaveLoudRules.Hook
			expect(string.find(jar.note :: string, "an hour", 1, true)).to.equal(nil)
		end)

		it("breaks words over lines, never at a ~", function()
			expect(#LeaveLoudRules.breaks("FREE EPIC PET!", 1)).to.equal(1)
			expect(#LeaveLoudRules.breaks("FREE EPIC PET!", 2)).to.equal(3)
			expect(#LeaveLoudRules.breaks("FREE EPIC PET!", 3)).to.equal(4)
			expect(#LeaveLoudRules.breaks("4~/~5", 3)).to.equal(1)
			expect(LeaveLoudRules.plain("4~/~5")).to.equal("4 / 5")
		end)

		it("keeps every piece clear of Roblox's menu and buttons, on any screen", function()
			for _, size in
				{
					{ 667, 375, 0 },
					{ 705, 338, 0 },
					{ 844, 390, 47 },
					{ 1024, 768, 0 },
					{ 1143, 800, 0 },
					{ 1144, 800, 0 },
					{ 1180, 820, 0 },
					{ 1366, 1024, 0 },
					{ 1530, 958, 0 },
					{ 1920, 1080, 0 },
					{ 3440, 1440, 0 },
				}
			do
				local w, h, inset = size[1], size[2], size[3]
				local at =
					LeaveLoudRules.layout(w, h, 58, inset, inset, 252) :: LeaveLoudRules.Layout
				local menu = (w - LeaveSellRules.MENU_PX) / 2
				expect(at.beside).to.equal(menu >= LeaveLoudRules.SIDE_MIN_PX)
				for i, side in { at.left, at.right } do
					local rects = { side.pic, side.heading, side.big }
					if at.beside then
						table.insert(rects, side.small :: LeaveLoudRules.Rect)
						table.insert(rects, side.note :: LeaveLoudRules.Rect)
					end
					for _, r in rects do
						expect(r.w > 0 and r.h > 0).to.equal(true)
						if at.beside then
							local from = if i == 1 then 0 else w - menu
							expect(r.x >= from and r.x + r.w <= from + menu).to.equal(true)
							expect(r.y >= 58 and r.y + r.h <= h).to.equal(true)
						else
							local from = if i == 1 then inset + 252 else at.split
							local to = if i == 1 then at.split else w - inset
							expect(r.x >= from and r.x + r.w <= to).to.equal(true)
							expect(r.y + r.h <= LeaveSellRules.MENU_TOP_PX).to.equal(true)
						end
					end
				end
			end
			expect(LeaveLoudRules.layout(0, 0, 58, 0, 0, 0)).to.equal(nil)
		end)

		it("fills most of a computer's side with the gift", function()
			for _, size in { { 1180, 820 }, { 1366, 1024 }, { 1530, 958 }, { 1920, 1080 } } do
				local at =
					LeaveLoudRules.layout(size[1], size[2], 58, 0, 0, 252) :: LeaveLoudRules.Layout
				local side = (size[1] - LeaveSellRules.MENU_PX) / 2
				expect(at.left.pic.w >= side * 0.65).to.equal(true)
			end
		end)

		it("ends the right half's rays at the line", function()
			local rays = LeaveLoudRules.rays(1700, 400, 1920, 1080, 960)
			expect(#rays > 40).to.equal(true)
			for _, bar in rays do
				local turn = math.rad(bar.turn)
				local reach = math.abs(math.cos(turn)) * bar.w / 2
					+ math.abs(math.sin(turn)) * bar.h / 2
				if math.cos(turn) < -0.001 then
					expect(bar.x - reach >= 959).to.equal(true)
				end
			end
			expect(#LeaveLoudRules.rays(200, 400, 1920, 1080)).to.equal(
				LeaveLoudRules.RAYS * LeaveLoudRules.FAN
			)
		end)
	end)
end
