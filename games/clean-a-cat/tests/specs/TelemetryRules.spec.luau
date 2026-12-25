--!strict
return function()
	local TelemetryRules = require(game:GetService("ReplicatedStorage").Shared.TelemetryRules)

	describe("TelemetryRules", function()
		it("takes lower case names only", function()
			expect(TelemetryRules.validName("shop_opened")).to.equal(true)
			expect(TelemetryRules.validName("ShopOpened")).to.equal(false)
			expect(TelemetryRules.validName("")).to.equal(false)
		end)

		it("refuses a 4th custom field, which Roblox would drop", function()
			local fields, reason = TelemetryRules.fields({ "a", "b", "c", "d" })
			expect(fields).to.equal(nil)
			expect(reason).to.be.a("string")
		end)

		it("names the fields CustomField01 to 03 and cleans them", function()
			local fields = TelemetryRules.fields({ "phone", "tier<2>" }) :: any
			expect(fields.CustomField01).to.equal("phone")
			expect(fields.CustomField02).to.equal("tier2")
			expect(fields.CustomField03).to.equal(nil)
		end)
	end)

	describe("TelemetryRules onboarding funnel", function()
		it("logs each step once per save", function()
			local logged: { [string]: boolean } = {}
			expect(TelemetryRules.markOnce(logged, "onboarding_v1:3")).to.equal(true)
			expect(TelemetryRules.markOnce(logged, "onboarding_v1:3")).to.equal(false)
			expect(TelemetryRules.markOnce(logged, "onboarding_v1:4")).to.equal(true)
			expect(logged["onboarding_v1:3"]).to.equal(true)
		end)

		it("numbers the steps in order and has a valid name for each", function()
			expect(TelemetryRules.stepNumber("joined")).to.equal(1)
			expect(TelemetryRules.stepNumber("first_move")).to.equal(3)
			expect(TelemetryRules.stepNumber("first_scrub")).to.equal(4)
			expect(TelemetryRules.stepNumber("first_upgrade")).to.equal(8)
			expect(TelemetryRules.stepNumber("first_long_build_started")).to.equal(10)
			expect(#TelemetryRules.ONBOARDING_STEPS).to.equal(10)
			expect(TelemetryRules.stepNumber("first_win")).to.equal(nil)
			expect(TelemetryRules.validName(TelemetryRules.ONBOARDING)).to.equal(true)
			for _, name in TelemetryRules.ONBOARDING_STEPS do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
			for _, name in TelemetryRules.CLIENT_STEPS do
				expect(TelemetryRules.stepNumber(name)).to.be.ok()
			end
		end)

		it("keeps saves from before the switch out of the funnel", function()
			expect(TelemetryRules.inFunnel({}, 1, 0)).to.equal(true) -- a brand new save joins
			expect(TelemetryRules.inFunnel({}, 1, 120)).to.equal(false) -- an older save does not
			expect(TelemetryRules.inFunnel({}, 3, 0)).to.equal(false) -- no joined, no later steps
			expect(TelemetryRules.inFunnel({ ["onboarding_v1:1"] = true }, 3, 500)).to.equal(true)
		end)

		it("finds the highest step logged, for left_at", function()
			expect(TelemetryRules.lastStep({})).to.equal(0)
			local step, name =
				TelemetryRules.lastStep({ ["onboarding_v1:1"] = true, ["onboarding_v1:5"] = true })
			expect(step).to.equal(5)
			expect(name).to.equal("first_reveal")
		end)

		it("counts day 2 as the next UTC day after the first join", function()
			local day = TelemetryRules.DAY_SECONDS
			local joined = 10 * day + 23 * 3600 -- late on day 10
			expect(TelemetryRules.isDay2(joined, joined + 3600)).to.equal(true) -- an hour later, day 11
			expect(TelemetryRules.isDay2(joined, joined + 600)).to.equal(false) -- still day 10
			expect(TelemetryRules.isDay2(joined, joined + 2 * day)).to.equal(false) -- day 12
		end)
	end)

	describe("TelemetryRules playtime funnel", function()
		it(
			"has a valid name for the funnel and every mark, moved first and the rest in time order",
			function()
				expect(TelemetryRules.validName(TelemetryRules.PLAYTIME)).to.equal(true)
				expect(TelemetryRules.PLAYTIME_MARKS[1].name).to.equal("moved")
				expect(TelemetryRules.PLAYTIME_MARKS[1].seconds).to.equal(nil)
				local last = 0
				for step, mark in TelemetryRules.PLAYTIME_MARKS do
					expect(TelemetryRules.validName(mark.name)).to.equal(true)
					local seconds = mark.seconds
					if step > 1 then
						expect(seconds ~= nil and seconds > last).to.equal(true)
						last = seconds or last
					end
				end
				expect(last).to.equal(3600)
			end
		)

		it("lists the marks a session has passed and not logged, never moved", function()
			expect(#TelemetryRules.playtimeDue(10, {})).to.equal(0)
			local due = TelemetryRules.playtimeDue(65, {})
			expect(#due).to.equal(2)
			expect(due[1]).to.equal(2) -- sec_30
			expect(due[2]).to.equal(3) -- min_1
			local later = TelemetryRules.playtimeDue(65, { [2] = true })
			expect(#later).to.equal(1)
			expect(later[1]).to.equal(3)
			expect(#TelemetryRules.playtimeDue(99999, {})).to.equal(
				#TelemetryRules.PLAYTIME_MARKS - 1
			)
		end)
	end)

	describe("TelemetryRules client side events", function()
		it("takes only the listed names and details", function()
			expect(TelemetryRules.clientEvent("hint_shown", "pick")).to.equal(true)
			expect(TelemetryRules.clientEvent("hint_followed_10s", "wash")).to.equal(true)
			expect(TelemetryRules.clientEvent("window_opened", "CatIndex")).to.equal(true)
			expect(TelemetryRules.clientEvent("window_opened", "Shop")).to.equal(false)
			expect(TelemetryRules.clientEvent("hint_shown", "Settings")).to.equal(false)
			expect(TelemetryRules.clientEvent("left_at", "pick")).to.equal(false)
			expect(TelemetryRules.clientEvent("hint_shown", 1)).to.equal(false)
			expect(TelemetryRules.clientEvent(nil, "pick")).to.equal(false)
			for name in TelemetryRules.CLIENT_EVENTS do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)
	end)
	describe("TelemetryRules onboarding_v2 (issue 2061)", function()
		it("has 30 valid steps from joined to helper_hired, each once", function()
			local steps = TelemetryRules.ONBOARDING_V2_STEPS
			expect(#steps).to.equal(30)
			expect(steps[1]).to.equal("joined")
			expect(steps[30]).to.equal("helper_hired")
			local seen: { [string]: boolean } = {}
			for _, name in steps do
				expect(TelemetryRules.validName(name)).to.equal(true)
				expect(seen[name]).to.equal(nil)
				seen[name] = true
			end
			for _, name in TelemetryRules.WASH_STEPS do
				expect(TelemetryRules.v2StepNumber(name)).to.be.a("number")
			end
		end)

		it("takes in only a brand new save, then the saves that logged joined", function()
			local logged: { [string]: boolean } = {}
			expect(TelemetryRules.inFunnelV2(logged, 1, 0)).to.equal(true)
			expect(TelemetryRules.inFunnelV2(logged, 1, 40)).to.equal(false)
			expect(TelemetryRules.inFunnelV2(logged, 5, 40)).to.equal(false)
			logged["onboarding_v2:1"] = true
			expect(TelemetryRules.inFunnelV2(logged, 5, 40)).to.equal(true)
		end)

		it("names the last step reached", function()
			local step, name = TelemetryRules.lastStepV2({})
			expect(step).to.equal(0)
			expect(name).to.equal("none")
			step, name = TelemetryRules.lastStepV2({
				["onboarding_v2:1"] = true,
				["onboarding_v2:4"] = true,
			})
			expect(step).to.equal(4)
			expect(name).to.equal("box_opened")
		end)

		it("sorts devices into fixed words", function()
			expect(TelemetryRules.deviceFrom("Touch", 390, false, false)).to.equal("phone")
			expect(TelemetryRules.deviceFrom("Touch", 820, false, false)).to.equal("tablet")
			expect(TelemetryRules.deviceFrom("KeyboardAndMouse", 1080, false, false)).to.equal(
				"computer"
			)
			expect(TelemetryRules.deviceFrom("Gamepad", 1080, true, false)).to.equal("console")
			expect(TelemetryRules.deviceFrom("Touch", 390, false, true)).to.equal("vr")
			for _, device in { "phone", "tablet", "computer", "console", "vr" } do
				expect(table.find(TelemetryRules.DEVICES, device)).to.be.a("number")
			end
		end)

		it("marks playtime_v2 every 15 s to 2 minutes, then every 30 s to 5 minutes", function()
			local marks = TelemetryRules.PLAYTIME_V2_MARKS
			expect(marks[1].name).to.equal("moved")
			expect(marks[2].seconds).to.equal(15)
			expect(marks[9].seconds).to.equal(120)
			expect(marks[10].seconds).to.equal(150)
			expect(marks[#marks].seconds).to.equal(300)
			expect(#marks).to.equal(15)
			local due = TelemetryRules.marksDue(marks, 31, { [2] = true })
			expect(#due).to.equal(1)
			expect(due[1]).to.equal(3)
		end)

		it("calls a player stuck after 30 s with no step, in the first 5 minutes only", function()
			expect(TelemetryRules.isStuck(60, 29)).to.equal(false)
			expect(TelemetryRules.isStuck(60, 30)).to.equal(true)
			expect(TelemetryRules.isStuck(301, 60)).to.equal(false)
		end)

		it("names the launch funnel tabs with valid, short step names (issue 2153)", function()
			local tabs = {
				{ TelemetryRules.WASH, TelemetryRules.WASH_TRY_STEPS },
				{ TelemetryRules.SHOP, TelemetryRules.SHOP_STEPS },
				{ TelemetryRules.STARTER, TelemetryRules.STARTER_STEPS },
				{ TelemetryRules.RETURN, TelemetryRules.RETURN_STEPS },
			}
			for _, tab in tabs do
				expect(TelemetryRules.validName(tab[1] :: string)).to.equal(true)
				for _, name in tab[2] :: { string } do
					expect(TelemetryRules.validName(name)).to.equal(true)
				end
			end
			for _, step in TelemetryRules.SHOP_REPORT_STEPS do
				expect(table.find(TelemetryRules.SHOP_STEPS, step)).to.be.a("number")
			end
			for _, detail in TelemetryRules.SHOP_REPORTS do
				expect(TelemetryRules.SHOP_REPORT_STEPS[detail]).to.be.ok()
			end
		end)

		it("counts UTC days from the first join for return_v1", function()
			local day = TelemetryRules.DAY_SECONDS
			expect(TelemetryRules.dayOffset(10 * day + 100, 10 * day + 200)).to.equal(0)
			expect(TelemetryRules.dayOffset(10 * day + 86000, 11 * day + 10)).to.equal(1)
			expect(TelemetryRules.dayOffset(10 * day, 16 * day + 5)).to.equal(
				TelemetryRules.RETURN_DAYS.day_7
			)
		end)

		it("counts a session for the day it began on, and a first session for none", function()
			local day = TelemetryRules.DAY_SECONDS
			local joined = 10 * day + 86000 -- minutes before midnight UTC
			-- the first session, also when its save loads on the other side of midnight (a long load)
			expect(TelemetryRules.visitDay(joined, joined, true)).to.equal(0)
			expect(TelemetryRules.visitDay(joined, 11 * day + 10, true)).to.equal(0)
			-- back later the same day, then on the next one
			expect(TelemetryRules.visitDay(joined, joined + 60, false)).to.equal(0)
			expect(TelemetryRules.visitDay(joined, 11 * day + 10, false)).to.equal(1)
			expect(TelemetryRules.visitDay(joined, joined - day, false)).to.equal(0) -- a clock behind
		end)

		it(
			"logs a funnel try step only when it is later, and later steps only after step 1",
			function()
				expect(TelemetryRules.later(0, 1)).to.equal(true)
				expect(TelemetryRules.later(3, 3)).to.equal(false)
				expect(TelemetryRules.later(3, 2)).to.equal(false)
				expect(TelemetryRules.tabEntered({}, "starter_v1", 1)).to.equal(true)
				expect(TelemetryRules.tabEntered({}, "starter_v1", 2)).to.equal(false)
				expect(TelemetryRules.tabEntered({ ["starter_v1:1"] = true }, "starter_v1", 2)).to.equal(
					true
				)
			end
		)

		it("names wash_v2 and return_v2 in order with valid, short names (issue 2155)", function()
			for _, tab in
				{
					{ TelemetryRules.WASH_V2, TelemetryRules.WASH_V2_STEPS },
					{ TelemetryRules.RETURN_V2, TelemetryRules.RETURN_V2_STEPS },
				}
			do
				expect(TelemetryRules.validName(tab[1] :: string)).to.equal(true)
				for _, name in tab[2] :: { string } do
					expect(TelemetryRules.validName(name)).to.equal(true)
				end
			end
			expect(TelemetryRules.WASH_V2).never.to.equal(TelemetryRules.WASH)
			expect(TelemetryRules.RETURN_V2).never.to.equal(TelemetryRules.RETURN)
			local wash = TelemetryRules.WASH_V2_STEPS
			local function at(name: string): number
				return table.find(wash, name) or 0
			end
			-- the server's steps in the order SpaService checks them, the client's between them
			local order = {
				"picked",
				"in_tub",
				"scrubbed",
				"foamed",
				"rinsed",
				"brushed",
				"bow_tied",
				"photo_taken",
				"paid",
				"recap_closed",
			}
			for index, name in order do
				expect(at(name)).to.equal(index)
			end
			for _, report in TelemetryRules.WASH_V2_REPORTS do
				local after = TelemetryRules.WASH_V2_CLIENT_AFTER[report]
				expect(after).to.be.ok()
				expect(at(after) < at(report)).to.equal(true)
			end
			-- return_v2 is return_v1 with build_collected after the day 2 check in
			local ret = TelemetryRules.RETURN_V2_STEPS
			expect(#ret).to.equal(#TelemetryRules.RETURN_STEPS + 1)
			expect(table.find(ret, "build_collected")).to.equal(4)
			for name in TelemetryRules.RETURN_DAYS do
				expect(table.find(ret, name)).to.be.a("number")
			end
			expect(table.find(TelemetryRules.STARTER_STEPS, "info_viewed")).to.equal(3)
			expect(table.find(TelemetryRules.CLIENT_STEPS_TABS, "starter_info")).to.be.a("number")
		end)

		it("finds the last step a once per save tab logged", function()
			expect(TelemetryRules.lastLogged({}, "starter_v1", 5)).to.equal(0)
			expect(
				TelemetryRules.lastLogged(
					{ ["starter_v1:1"] = true, ["starter_v1:2"] = true },
					"starter_v1",
					5
				)
			).to.equal(2)
			expect(TelemetryRules.lastLogged({ ["return_v1:4"] = true }, "starter_v1", 5)).to.equal(
				0
			)
		end)
	end)

	describe(
		"TelemetryRules onboarding_v3 and playtime_v3 (cleanFunnels, issues 2356 and 2304)",
		function()
			-- The frozen list: Roblox funnel steps cannot be renamed once live has logged them, so any change here means a
			-- new funnel name (onboarding_v4), never an edit of this snapshot.
			local SNAPSHOT = {
				"joined",
				"loaded",
				"truck_arrived",
				"box_landed",
				"box_opened",
				"kitten_out",
				"suds_picked_up",
				"suds_in_tub",
				"suds_first_scrub",
				"suds_mud_off",
				"suds_brushed",
				"suds_photo",
				"suds_named",
				"spa_opened",
				"customer_at_door",
				"cat_taken",
				"cat_in_tub",
				"cat_mud_off",
				"cat_foamed",
				"cat_rinsed",
				"cat_brushed",
				"cat_bow",
				"cat_photo",
				"first_coins",
				"first_recap_closed",
				"helper_hired",
				"play_gift_opened",
				"first_tool_bought",
				"second_tub",
				"checkin_claimed",
				"visitor_cat_washed",
				"crate_opened",
				"pet_with_helper",
				"waiting_chairs",
				"wood_counter",
				"index_reward",
				"jo_level_2",
				"spa_tier_2_started",
				"spa_tier_2",
				"third_tub_started",
				"cat_hotel",
				"sam_hired",
				"pets_fused",
				"spa_tier_3_started",
				"spa_tier_3",
				"fourth_tub_started",
				"garden_started",
			}

			local function names(): { string }
				local out = {}
				for _, rule in TelemetryRules.ONBOARDING_V3_STEPS do
					table.insert(out, rule.name)
				end
				return out
			end

			it(
				"matches the frozen step list, each name valid and once, under Roblox's 100",
				function()
					expect(names()).to.deepEqual(SNAPSHOT)
					expect(TelemetryRules.ONBOARDING_V3_COUNT).to.equal(47)
					expect(TelemetryRules.ONBOARDING_V3_COUNT < 60).to.equal(true)
					local seen: { [string]: boolean } = {}
					for step, name in SNAPSHOT do
						expect(TelemetryRules.validName(name)).to.equal(true)
						expect(seen[name]).to.equal(nil)
						seen[name] = true
						expect(TelemetryRules.v3StepNumber(name)).to.equal(step)
					end
					expect(TelemetryRules.ONBOARDING_V3_STEPS[TelemetryRules.V3_TUTORIAL].name).to.equal(
						"first_recap_closed"
					)
				end
			)

			it("gives every fact step a check and every moment step a moment", function()
				local facts = TelemetryRules.v3Facts({
					suds = 0,
					stars = 0,
					tools = {},
					bows = {},
					stations = {},
					workers = {},
					pets = {},
					funnel = {},
				}, {}, true, { box = 1, done = 2 })
				for _, rule in TelemetryRules.ONBOARDING_V3_STEPS do
					if rule.kind == "fact" then
						if rule.name ~= "joined" then
							expect(facts[rule.name]).to.equal(false)
						end
					else
						expect(rule.moment).to.be.a("string")
					end
				end
			end)

			it("logs joined, then fills every step up to the furthest fact that holds", function()
				expect(TelemetryRules.v3Due(0, { joined = true })).to.deepEqual({ 1 })
				-- the box opened with no client report: loaded, truck_arrived and box_landed are filled in with it
				expect(TelemetryRules.v3Due(1, { joined = true, box_opened = true })).to.deepEqual({
					2,
					3,
					4,
					5,
				})
				expect(TelemetryRules.v3Due(5, { box_opened = true })).to.deepEqual({})
			end)

			it("counts a moment only where the save stands", function()
				-- the truck before loaded: loaded is filled in
				expect(TelemetryRules.v3Due(1, {}, "truck_arrived", true)).to.deepEqual({ 2, 3 })
				-- loaded late, after truck_arrived: nothing
				expect(TelemetryRules.v3Due(3, {}, "loaded", true)).to.deepEqual({})
				-- the kitten's scrub at his step, and the first customer's at theirs
				expect(TelemetryRules.v3Due(9, {}, "scrubbed", false)).to.deepEqual({ 10 })
				expect(TelemetryRules.v3Due(17, {}, "scrubbed", false)).to.deepEqual({ 18 })
				-- a server moment passes client steps no device reported (no foam bar): cat_brushed fills 19 and 20
				expect(TelemetryRules.v3Due(18, {}, "brushed", false)).to.deepEqual({ 19, 20, 21 })
				-- a moment never passes a fact step: a second cat's scrub after first_coins counts nowhere
				expect(TelemetryRules.v3Due(25, {}, "scrubbed", false)).to.deepEqual({})
				expect(TelemetryRules.v3Due(7, {}, "scrubbed", false)).to.deepEqual({})
				-- the same recap moment is spa_opened for Suds and first_recap_closed for the first customer
				expect(TelemetryRules.v3Due(13, {}, "recap_closed", true)).to.deepEqual({ 14 })
				expect(TelemetryRules.v3Due(24, {}, "recap_closed", true)).to.deepEqual({ 25 })
			end)

			it("never lets a client report pass a server step", function()
				-- at spa_opened, a made up foam report cannot skip the server's customer steps
				expect(TelemetryRules.v3Due(14, {}, "foamed", true)).to.deepEqual({})
				-- after the server's scrub it counts
				expect(TelemetryRules.v3Due(18, {}, "foamed", true)).to.deepEqual({ 19 })
				-- a client cannot claim a server moment's name either
				expect(TelemetryRules.v3Due(9, {}, "scrubbed", true)).to.deepEqual({})
			end)

			it("reads the path facts off the save, in tuning 11c's order", function()
				local facts = TelemetryRules.v3Facts(
					{
						suds = 2,
						stars = 3,
						tools = { BubbleSoap = true },
						bows = {},
						stations = { SecondTub = true },
						workers = { Jo = { level = 1 } },
						pets = {},
						funnel = {},
					},
					{ hireJo = true, playGift = true, secondTub = true },
					nil,
					{
						box = 1,
						done = 2,
					}
				)
				expect(facts.suds_named).to.equal(true)
				expect(facts.suds_in_tub).to.equal(true)
				expect(facts.first_coins).to.equal(true)
				expect(facts.second_tub).to.equal(true)
				expect(facts.crate_opened).to.equal(false)
				expect(TelemetryRules.v3Due(25, facts)).to.deepEqual({ 26, 27, 28, 29 })
				-- the box still waits (SudsBox true): he is not in the tub
				local boxed = TelemetryRules.v3Facts({
					suds = 1,
					stars = 0,
					tools = {},
					bows = {},
					stations = {},
					workers = {},
					pets = {},
					funnel = { [TelemetryRules.V3_VISITOR] = true },
				}, {}, false, { box = 1, done = 2 })
				expect(boxed.box_opened).to.equal(true)
				expect(boxed.suds_in_tub).to.equal(false)
				expect(boxed.visitor_cat_washed).to.equal(true)
			end)

			it(
				"keeps an early gift or pet from marking the first wash as done (issue 4359)",
				function()
					-- "Open the spa!" tapped, the daily gift and a free pet taken, no cat washed yet
					local facts = { suds_named = true, checkin_claimed = true, crate_opened = true }
					expect(TelemetryRules.v3Due(14, facts)).to.deepEqual({})
					expect(TelemetryRules.v3Due(14, facts, "customer_at_door", false)).to.deepEqual({
						15,
					})
					expect(TelemetryRules.v3Due(17, facts, "scrubbed", false)).to.deepEqual({ 18 })
					-- the first wash paid: they count at once
					facts.first_coins = true
					local due = TelemetryRules.v3Due(23, facts)
					expect(due[1]).to.equal(24)
					expect(due[#due]).to.equal(TelemetryRules.v3StepNumber("crate_opened"))
				end
			)

			it("names the last onboarding_v3 step reached", function()
				local step, name = TelemetryRules.lastStepV3({})
				expect(step).to.equal(0)
				expect(name).to.equal("none")
				step, name = TelemetryRules.lastStepV3({
					["onboarding_v3:1"] = true,
					["onboarding_v3:14"] = true,
					["onboarding_v2:20"] = true,
				})
				expect(step).to.equal(14)
				expect(name).to.equal("spa_opened")
			end)

			it("logs playtime_v3 in order: joined, moved, then the play time marks", function()
				local marks = TelemetryRules.PLAYTIME_V3_MARKS
				expect(#marks).to.equal(16)
				expect(marks[1].name).to.equal("joined")
				expect(marks[TelemetryRules.PLAYTIME_V3_MOVED].name).to.equal("moved")
				expect(marks[#marks].name).to.equal("played_12h")
				for _, mark in marks do
					expect(TelemetryRules.validName(mark.name)).to.equal(true)
				end
				expect(TelemetryRules.playtimeV3Due(0, 0, false)).to.deepEqual({ 1 })
				-- 70 seconds in with no input yet: held at joined
				expect(TelemetryRules.playtimeV3Due(1, 70, false)).to.deepEqual({})
				expect(TelemetryRules.playtimeV3Due(1, 70, true)).to.deepEqual({ 2, 3, 4 })
				expect(TelemetryRules.playtimeV3Due(16, 99999, true)).to.deepEqual({})
			end)
		end
	)
end
