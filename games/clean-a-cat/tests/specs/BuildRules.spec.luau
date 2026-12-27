--!strict
return function()
	local BuildRules = require(game:GetService("ReplicatedStorage").Shared.BuildRules)

	local function state(coins: number): BuildRules.State
		return { coins = coins, stations = {}, builds = {} }
	end

	describe("BuildRules.start and finish", function()
		it("takes the price, sets the end time and finishes once the time has passed", function()
			local s = state(100)
			expect(BuildRules.start(s, "BrushTable", 1000)).to.equal(40)
			expect(s.coins).to.equal(60)
			expect(s.builds.station.endsAt).to.equal(1000 + BuildRules.ITEMS.BrushTable.seconds)
			expect(#BuildRules.finish(s, 1005)).to.equal(0)
			local done = BuildRules.finish(s, 5000) -- came back late: nothing is lost
			expect(done[1]).to.equal("BrushTable")
			expect(s.stations.BrushTable).to.equal(true)
			expect(s.builds.station).to.equal(nil)
			expect(BuildRules.start(s, "BrushTable", 6000)).to.equal(0) -- already built
		end)

		it("builds a room and a station at the same time but one per slot", function()
			local s = state(1000)
			s.stations.BrushTable = true
			s.stations.Dryer = true
			expect(BuildRules.start(s, "VipRoom", 0) > 0).to.equal(true)
			local t: BuildRules.State = { coins = 1000, stations = {}, builds = {} }
			expect(BuildRules.start(t, "BrushTable", 0) > 0).to.equal(true)
			local ok, reason = BuildRules.canStart(t, "Dryer")
			expect(ok).to.equal(false) -- the station slot is busy
			expect(reason).to.be.ok()
		end)

		it("refuses too few coins, NaN coins, an unknown item and a missing first build", function()
			expect(BuildRules.start(state(39), "BrushTable", 0)).to.equal(0)
			expect(BuildRules.start(state(0 / 0), "BrushTable", 0)).to.equal(0)
			expect(BuildRules.start(state(1000), "Rocket", 0)).to.equal(0)
			expect(BuildRules.start(state(1000), "Dryer", 0)).to.equal(0)
		end)
	end)

	describe("BuildRules.wingParks (hotelWing, issue 1987)", function()
		local function only(...: string): (flag: string) -> boolean
			local on: { [string]: boolean } = {}
			for _, flag in { ... } do
				on[flag] = true
			end
			return function(flag: string): boolean
				return on[flag] == true
			end
		end

		it("parks the Garden only with the switch on, on a plot the wing fits", function()
			expect(BuildRules.wingParks("Garden", only("hotelWing"), true)).to.equal(true)
			expect(BuildRules.wingParks("Garden", only("hotelWing"), false)).to.equal(false)
			expect(BuildRules.wingParks("Garden", only(), true)).to.equal(false)
			expect(BuildRules.wingParks("SecondTub", only("hotelWing"), true)).to.equal(false)
			expect(BuildRules.wingParks("CatHotel", only("hotelWing"), true)).to.equal(false)
		end)

		it("leaves a built Garden's place in `shown`, so its bonus stays", function()
			local with = only("hotelWing", "tubBuilds")
			local without = only("tubBuilds")
			expect(BuildRules.shown("Garden", with)).to.equal(BuildRules.shown("Garden", without))
		end)
	end)

	describe("BuildRules tables", function()
		it("lists every id in ITEMS with a real slot and a requirement that exists", function()
			for _, id in BuildRules.IDS do
				local item = BuildRules.ITEMS[id]
				expect(item).to.be.ok()
				expect(table.find(BuildRules.SLOTS, item.slot)).to.be.ok()
				if item.requires then
					expect(BuildRules.ITEMS[item.requires]).to.be.ok()
				end
			end
		end)

		it("offers the Bubble Bath and Pawdicure only with their switches on (#267)", function()
			local function on(flag: string): boolean
				-- every switch but the tubs' (below), noVipRoom, catHotel and buildCatalogue (CatalogueRules.spec)
				return flag ~= "tubBuilds"
					and flag ~= "noVipRoom"
					and flag ~= "catHotel"
					and flag ~= "buildCatalogue"
			end
			local function off(_flag: string): boolean
				return false
			end
			expect(table.concat(BuildRules.offered(off), ",")).to.equal("BrushTable,Dryer,VipRoom")
			expect(table.concat(BuildRules.offered(on), ",")).to.equal(
				"BrushTable,Dryer,BubbleBath,Pawdicure,VipRoom"
			)
			expect(BuildRules.ITEMS.BubbleBath.requires).to.equal("Dryer")
			expect(BuildRules.ITEMS.Pawdicure.requires).to.equal("BubbleBath")
		end)

		it("builds the Bubble Bath only after the Dryer, in the station slot", function()
			local s: BuildRules.State =
				{ coins = 10000, stations = { BrushTable = true }, builds = {} }
			expect(BuildRules.canStart(s, "BubbleBath")).to.equal(false)
			s.stations.Dryer = true
			expect(BuildRules.start(s, "BubbleBath", 0)).to.equal(BuildRules.ITEMS.BubbleBath.price)
			expect(s.builds.station.item).to.equal("BubbleBath")
		end)

		it("adds pay bonuses only for built stations", function()
			local allOn = function(flag: string): boolean
				return flag ~= "tubBuilds" -- with the tubs on the old stations stop paying (below)
			end
			expect(BuildRules.payBonus({}, allOn)).to.equal(0)
			expect(BuildRules.payBonus({ BrushTable = true, Dryer = true }, allOn)).to.equal(
				BuildRules.ITEMS.BrushTable.payBonus + BuildRules.ITEMS.Dryer.payBonus
			)
		end)

		it("pays nothing for a built station whose switch is off", function()
			local built = { Dryer = true, BubbleBath = true, Pawdicure = true }
			local function only(name: string)
				return function(flag: string)
					return flag == name
				end
			end
			local dryer = BuildRules.ITEMS.Dryer.payBonus
			expect(BuildRules.payBonus(built, only(""))).to.equal(dryer)
			expect(BuildRules.payBonus(built, only("bubbleBath"))).to.equal(
				dryer + BuildRules.ITEMS.BubbleBath.payBonus
			)
			expect(BuildRules.payBonus(built, only("pawdicure"))).to.equal(
				dryer + BuildRules.ITEMS.Pawdicure.payBonus
			)
		end)
	end)

	describe("BuildRules.cleanBuilds", function()
		it("keeps well formed builds in their own slot only", function()
			local builds = BuildRules.cleanBuilds({
				station = { item = "Dryer", endsAt = 50 },
				room = { item = "BrushTable", endsAt = 50 }, -- wrong slot
				spare = { item = "VipRoom", endsAt = 50 }, -- no such slot
			})
			expect(builds.station.item).to.equal("Dryer")
			expect(builds.room).to.equal(nil)
			expect(builds.spare).to.equal(nil)
			expect(BuildRules.cleanBuilds({ room = { item = "VipRoom", endsAt = 0 / 0 } }).room).to.equal(
				nil
			)
			expect(next(BuildRules.cleanBuilds("junk"))).to.equal(nil)
		end)
	end)

	describe("BuildRules.longRunningAt", function()
		it("is true only while a long build is still running", function()
			local s = state(1000)
			s.stations.BrushTable = true
			s.stations.Dryer = true
			expect(BuildRules.longRunningAt(s, 0)).to.equal(false)
			BuildRules.start(s, "VipRoom", 0)
			local ends = BuildRules.ITEMS.VipRoom.seconds
			expect(BuildRules.longRunningAt(s, ends - 1)).to.equal(true)
			expect(BuildRules.longRunningAt(s, ends)).to.equal(false)
		end)

		it("does not count a short build", function()
			local s = state(1000)
			BuildRules.start(s, "BrushTable", 0)
			expect(BuildRules.longRunningAt(s, 1)).to.equal(false)
		end)
	end)
	describe("BuildRules tubs, VIP Room and Garden (tubBuilds)", function()
		local function onWith(flags: { string }): (string) -> boolean
			return function(flag: string): boolean
				return table.find(flags, flag) ~= nil
			end
		end
		local all = onWith({ "tubBuilds", "dirtLevels", "bubbleBath", "pawdicure" })
		local off = onWith({ "bubbleBath", "pawdicure" })

		it(
			"offers the tubs in place of the old stations only with tubBuilds and dirtLevels on",
			function()
				local offered = BuildRules.offered(all)
				expect(table.find(offered, "SecondTub")).to.be.ok()
				expect(table.find(offered, "Garden")).to.be.ok()
				expect(table.find(offered, "VipRoom")).to.be.ok()
				expect(table.find(offered, "BrushTable")).to.equal(nil)
				expect(table.find(offered, "Pawdicure")).to.equal(nil)
				local before = BuildRules.offered(off)
				expect(table.find(before, "SecondTub")).to.equal(nil)
				expect(table.find(before, "Garden")).to.equal(nil)
				expect(table.find(before, "BrushTable")).to.be.ok()
				-- tubBuilds without dirtLevels: the old stations stay and the tubs wait
				local half = BuildRules.offered(onWith({ "tubBuilds" }))
				expect(table.find(half, "BrushTable")).to.be.ok()
				expect(table.find(half, "SecondTub")).to.equal(nil)
			end
		)

		it("builds the tubs in order, one build at a time", function()
			local s = state(100000)
			expect(BuildRules.start(s, "ThirdTub", 0, all)).to.equal(0) -- the Second Tub first
			expect(BuildRules.start(s, "SecondTub", 0, all)).to.equal(60)
			expect(s.builds.station.endsAt).to.equal(15)
			-- one builder: the Garden waits though it is a room
			local ok = BuildRules.canStart(s, "Garden", all)
			expect(ok).to.equal(false)
			BuildRules.finish(s, 15)
			expect(BuildRules.start(s, "Garden", 15, all)).to.equal(6000)
			expect(s.builds.room.endsAt).to.equal(15 + 4 * 3600)
			-- with the switch off, a room and a station still build together
			expect(BuildRules.canStart(s, "ThirdTub", off)).to.equal(true)
		end)

		it("builds a room and a tub at once with the Second Builder", function()
			local s = state(100000)
			expect(BuildRules.start(s, "SecondTub", 0, all, 2)).to.equal(60)
			expect(BuildRules.start(s, "Garden", 0, all, 2)).to.equal(6000)
			-- each slot still builds one thing: the Third Tub waits for the Second
			BuildRules.finish(s, 15)
			expect(BuildRules.canStart(s, "ThirdTub", all, 2)).to.equal(true)
			expect(BuildRules.start(s, "ThirdTub", 15, all, 2)).to.equal(1000)
			expect(BuildRules.canStart(s, "FourthTub", all, 2)).to.equal(false)
		end)

		it(
			"gives the VIP Room its new price and time and no first build under tubBuilds",
			function()
				local vip = BuildRules.item("VipRoom", all) :: BuildRules.Item
				expect(vip.price).to.equal(15000)
				expect(vip.seconds).to.equal(12 * 3600)
				expect(vip.requires).to.equal(nil)
				expect((BuildRules.item("VipRoom", off) :: BuildRules.Item).price).to.equal(100)
				local s = state(15000)
				expect(BuildRules.start(s, "VipRoom", 0, all)).to.equal(15000)
				expect(BuildRules.longRunningAt(s, 11 * 3600, all)).to.equal(true)
			end
		)

		it("grows the bench, shortens the refill and pays the hand bonus per built tub", function()
			local stations: { [string]: boolean } = {}
			expect(BuildRules.benchSize(stations, all)).to.equal(3)
			expect(BuildRules.refillSeconds(stations, all)).to.equal(6)
			expect(BuildRules.handBonus(stations, all)).to.equal(0)
			stations.SecondTub = true
			stations.ThirdTub = true
			stations.FourthTub = true
			expect(BuildRules.benchSize(stations, all)).to.equal(6)
			expect(BuildRules.refillSeconds(stations, all)).to.equal(3)
			expect(BuildRules.handBonus(stations, all)).to.equal(6)
			expect(BuildRules.payBonus(stations, all)).to.equal(0) -- never in the pay every cat gets
			-- the switch off takes it all away
			expect(BuildRules.benchSize(stations, off)).to.equal(3)
			expect(BuildRules.handBonus(stations, off)).to.equal(0)
		end)

		it("stops the old stations paying once they leave the board", function()
			local stations = { BrushTable = true, Dryer = true }
			expect(BuildRules.payBonus(stations, off)).to.equal(7)
			expect(BuildRules.payBonus(stations, all)).to.equal(0)
		end)

		it(
			"brings the VIP Room's visitors; the Garden is decor since the tip jar went (issue 2311)",
			function()
				expect((BuildRules :: any).jar).to.equal(nil)
				expect(BuildRules.hasVip({ VipRoom = true }, all)).to.equal(true)
				expect(BuildRules.hasVip({ VipRoom = true }, off)).to.equal(false)
			end
		)

		it(
			"never offers more rows than the board has keys for, the bell included (#574)",
			function()
				local flags = BuildRules.itemFlags()
				for mask = 0, 2 ^ #flags - 1 do
					local function isOn(flag: string): boolean
						local at = table.find(flags, flag)
						return at ~= nil and (mask // 2 ^ (at - 1)) % 2 == 1
					end
					expect(#BuildRules.boardOffered(isOn) + 1 <= BuildRules.MAX_ROWS).to.equal(true)
				end
			end
		)

		it("lists every switch the items depend on once", function()
			local flags = BuildRules.itemFlags()
			expect(table.find(flags, "tubBuilds")).to.be.ok()
			expect(table.find(flags, "dirtLevels")).to.be.ok()
			local seen: { [string]: boolean } = {}
			for _, flag in flags do
				expect(seen[flag]).to.equal(nil)
				seen[flag] = true
			end
		end)
		it("reads a running build's time left for its sign", function()
			expect(BuildRules.leftText(0)).to.equal("Done")
			expect(BuildRules.leftText(-5)).to.equal("Done")
			expect(BuildRules.leftText(40)).to.equal("40s left")
			expect(BuildRules.leftText(59.2)).to.equal("1m left")
			expect(BuildRules.leftText(61)).to.equal("2m left")
			expect(BuildRules.leftText(3600)).to.equal("1h 0m left")
			expect(BuildRules.leftText(23 * 3600 + 59 * 60 + 44)).to.equal("24h 0m left")
			expect(BuildRules.leftText(2 * 3600 + 14 * 60 + 10)).to.equal("2h 15m left")
		end)

		it("ships the Build window's reach behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, BuildRules.WINDOW_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildRules.WINDOW_FLAG]).to.equal(true)
		end)
	end)
	describe("BuildRules.oldRefund", function()
		local function switches(on: { [string]: boolean }): (string) -> boolean
			return function(flag: string): boolean
				return on[flag] == true
			end
		end
		local both = switches({ builds = true, tubBuilds = true, dirtLevels = true })

		it(
			"pays back the lower of the untuned and the tuned price under oldRefundLow (issue 2971)",
			function()
				local vip = switches({
					builds = true,
					tubBuilds = true,
					noVipRoom = true,
					oldRefundLow = true,
				})
				local coins, ids = BuildRules.oldRefund({ VipRoom = true }, {}, vip)
				expect(#ids).to.equal(1)
				expect(coins).to.equal(
					math.min(
						BuildRules.ITEMS.VipRoom.price,
						(BuildRules.item("VipRoom", vip) :: any).price
					)
				)
				expect(coins).to.equal(100) -- the 100 a pre-tubBuilds VIP Room cost
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlags.OFF_BY_DEFAULT[BuildRules.REFUND_LOW_FLAG]).to.equal(true)
			end
		)

		it(
			"pays back each old station built, once, only while tubBuilds and dirtLevels are both on",
			function()
				local stations =
					{ BrushTable = true, Dryer = true, SecondTub = true, VipRoom = true }
				local coins, ids = BuildRules.oldRefund(stations, {}, both)
				expect(coins).to.equal(
					BuildRules.ITEMS.BrushTable.price + BuildRules.ITEMS.Dryer.price
				)
				expect(#ids).to.equal(2)
				local refunded = {}
				for _, id in ids do
					refunded[id] = true
				end
				local again, none = BuildRules.oldRefund(stations, refunded, both)
				expect(again).to.equal(0)
				expect(#none).to.equal(0)
				local onlyTubs = switches({ builds = true, tubBuilds = true })
				local off, offIds = BuildRules.oldRefund(stations, {}, onlyTubs)
				expect(off).to.equal(0)
				expect(#offIds).to.equal(0)
			end
		)

		it(
			"never pays for an item that is out only because its own switch or builds is off",
			function()
				local stations = { BrushTable = true, BubbleBath = true, Pawdicure = true }
				local noTubs = switches({ builds = true, dirtLevels = true })
				local coins, ids = BuildRules.oldRefund(stations, {}, noTubs)
				expect(coins).to.equal(0)
				expect(#ids).to.equal(0)
				local nothingOn = switches({})
				local none = BuildRules.oldRefund(stations, {}, nothingOn)
				expect(none).to.equal(0)
			end
		)

		it(
			"takes the VIP Room out under noVipRoom and pays back what it cost (issue 1063)",
			function()
				local noVip = switches({ builds = true, tubBuilds = true, noVipRoom = true })
				expect(BuildRules.shown("VipRoom", noVip)).to.equal(false)
				expect(table.find(BuildRules.offered(noVip), "VipRoom")).to.equal(nil)
				expect(BuildRules.hasVip({ VipRoom = true }, noVip)).to.equal(false)
				expect(table.find(BuildRules.itemFlags(), "noVipRoom")).to.be.ok()
				local coins, ids = BuildRules.oldRefund({ VipRoom = true }, {}, noVip)
				expect(coins).to.equal(15000) -- its tubBuilds price, not the old board's 100
				expect(ids[1]).to.equal("VipRoom")
				local tubs = switches({ builds = true, tubBuilds = true })
				expect(BuildRules.shown("VipRoom", tubs)).to.equal(true)
				expect(BuildRules.hasVip({ VipRoom = true }, tubs)).to.equal(true)
				expect(BuildRules.oldRefund({ VipRoom = true }, {}, tubs)).to.equal(0)
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(table.find(LiveFlags.KEYS, "noVipRoom")).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT.noVipRoom).to.equal(true)
			end
		)

		it("ends a VIP Room still building under noVipRoom, so the builder is free", function()
			local noVip = switches({ builds = true, tubBuilds = true, noVipRoom = true })
			local s: BuildRules.State = {
				coins = 0,
				stations = {},
				builds = { room = { item = "VipRoom", endsAt = 99999 } },
			}
			local ended = BuildRules.endTakenOut(s, noVip)
			expect(ended[1]).to.equal("VipRoom")
			expect(s.builds.room).to.equal(nil)
			expect(s.stations.VipRoom).to.equal(true)
			local keep: BuildRules.State = {
				coins = 0,
				stations = {},
				builds = { room = { item = "VipRoom", endsAt = 99999 } },
			}
			local tubs = switches({ builds = true, tubBuilds = true })
			expect(#BuildRules.endTakenOut(keep, tubs)).to.equal(0)
			expect(keep.builds.room).to.be.ok()
		end)

		it("takes Hotel Rooms 3 and 4 out while expeditions run (roomsGone, issue 4441)", function()
			local flags = {
				builds = true,
				catHotel = true,
				expansionDoor = true,
				hotelExpeditions = true,
				roomsGone = true,
			}
			local gone = switches(flags)
			local rooms = { "HotelRoom3", "HotelRoom4" }
			for _, id in rooms do
				expect(BuildRules.shown(id, gone)).to.equal(false)
				expect(table.find(BuildRules.offered(gone), id)).to.equal(nil)
			end
			expect(table.find(BuildRules.offered(gone), "CatHotel")).to.be.ok()
			-- what both cost, once
			local built = { CatHotel = true, HotelRoom3 = true, HotelRoom4 = true }
			local coins, ids = BuildRules.oldRefund(built, {}, gone)
			expect(coins).to.equal(3000 + 8000)
			expect(#ids).to.equal(2)
			local paid = { HotelRoom3 = true, HotelRoom4 = true }
			expect(BuildRules.oldRefund(built, paid, gone)).to.equal(0)
			-- one still building ends, so the builder is free and it is paid back too
			local s: BuildRules.State = {
				coins = 0,
				stations = {},
				builds = { room = { item = "HotelRoom3", endsAt = 99999 } },
			}
			expect(BuildRules.endTakenOut(s, gone)[1]).to.equal("HotelRoom3")
			expect(s.builds.room).to.equal(nil)
			-- the Cat Hotel's row says what it opens now
			local BuildViewRules =
				require(game:GetService("ReplicatedStorage").Shared.BuildViewRules)
			local function hotelLine(isOn: (string) -> boolean): string?
				for _, row in BuildViewRules.builds({}, {}, 0, isOn) do
					if row.id == "CatHotel" then
						return BuildViewRules.doesOf(row)
					end
				end
				return nil
			end
			expect(hotelLine(gone)).to.equal(BuildViewRules.HOTEL_TRIPS_DOES)
			-- with the switch off, or stays still booked (no expeditions), nothing changes
			for _, off in { "roomsGone", "hotelExpeditions" } do
				local some = table.clone(flags) :: { [string]: boolean }
				some[off] = false
				for _, id in rooms do
					expect(BuildRules.shown(id, switches(some))).to.equal(true)
				end
				expect(BuildRules.oldRefund(built, {}, switches(some))).to.equal(0)
			end
		end)

		it("covers the Bubble Bath and Pawdicure at their board prices", function()
			local coins = BuildRules.oldRefund({ BubbleBath = true, Pawdicure = true }, {}, both)
			expect(coins).to.equal(
				BuildRules.ITEMS.BubbleBath.price + BuildRules.ITEMS.Pawdicure.price
			)
		end)
	end)

	describe("tubNow (issue 3729)", function()
		local function on(flag: string): boolean
			return flag == "tubNow" or flag == "buildCatalogue" or flag == "tubLook"
		end
		local function off(flag: string): boolean
			return flag == "buildCatalogue" or flag == "tubLook"
		end

		it("marks only the tub look steps instant, and only with the switch on", function()
			expect(BuildRules.instant("TubLook2", on)).to.equal(true)
			expect(BuildRules.instant("TubLook2", off)).to.equal(false)
			expect(BuildRules.instant("Counter1", on)).to.equal(false)
			expect((BuildRules.item("TubLook3", on) :: BuildRules.Item).seconds).to.equal(0)
			expect((BuildRules.item("TubLook3", off) :: BuildRules.Item).seconds > 0).to.equal(true)
		end)

		it("builds a tub look on purchase without touching a running build", function()
			local s: BuildRules.State = {
				coins = 10000,
				stations = {},
				builds = { station = { item = "Counter1", endsAt = 99999 } },
			}
			local spent = BuildRules.start(s, "TubLook1", 0, on)
			expect(spent).to.equal(BuildRules.ITEMS.TubLook1.price)
			expect(s.stations.TubLook1).to.equal(true)
			expect(s.builds.station.item).to.equal("Counter1")
		end)

		it("ends a tub look that was building", function()
			local s: BuildRules.State = {
				coins = 0,
				stations = { TubLook1 = true },
				builds = { station = { item = "TubLook2", endsAt = 99999 } },
			}
			expect(#BuildRules.endInstant(s, off)).to.equal(0)
			local ended = BuildRules.endInstant(s, on)
			expect(ended[1]).to.equal("TubLook2")
			expect(s.stations.TubLook2).to.equal(true)
			expect(s.builds.station).to.equal(nil)
		end)
	end)
	describe("buildInstant (issue 4733)", function()
		local KEY = BuildRules.ALL_NOW_FLAG
		-- every switch on, so every build of the game is offered
		local function on(_flag: string): boolean
			return true
		end
		local function off(flag: string): boolean
			return flag ~= KEY and flag ~= BuildRules.NOW_FLAG
		end
		local function everything(): BuildRules.State
			return { coins = 1e9, stations = {}, builds = {} }
		end

		it("is off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(KEY).to.equal("buildInstant")
			expect(LiveFlags.OFF_BY_DEFAULT[KEY]).to.equal(true)
			expect(BuildRules.allNow(nil)).to.equal(false)
			expect(BuildRules.allNow(off)).to.equal(false)
		end)

		it("makes every build take no time at its old price", function()
			for _, id in BuildRules.IDS do
				expect(BuildRules.instant(id, on)).to.equal(true)
				expect(BuildRules.instant(id, off)).to.equal(false)
				local now, before = BuildRules.item(id, on), BuildRules.item(id, off)
				if now and before then
					expect(now.seconds).to.equal(0)
					expect(before.seconds > 0).to.equal(true)
					expect(now.price).to.equal(before.price)
				end
			end
			expect(BuildRules.instant("NoSuchBuild", on)).to.equal(false)
		end)

		it("builds everything on offer, one after another with no wait, paid once each", function()
			local s = everything()
			local bought, paid = 0, 0
			local more = true
			while more do
				more = false
				for _, id in BuildRules.offered(on) do
					local spent = BuildRules.start(s, id, 0, on)
					if spent > 0 then
						more = true
						bought += 1
						paid += spent
						expect(s.stations[id]).to.equal(true)
						expect(next(s.builds)).to.equal(nil)
						expect(BuildRules.start(s, id, 0, on)).to.equal(0) -- a second tap buys nothing
					end
				end
			end
			expect(bought >= 20).to.equal(true)
			expect(s.coins).to.equal(1e9 - paid)
		end)

		it("still wants the coins and the build before it", function()
			local poor: BuildRules.State = { coins = 1, stations = {}, builds = {} }
			expect(BuildRules.start(poor, "SecondTub", 0, on)).to.equal(0)
			expect(poor.coins).to.equal(1)
			expect(poor.stations.SecondTub).to.equal(nil)
			expect(BuildRules.start(everything(), "TubLook2", 0, on)).to.equal(0)
		end)

		it("ends every build that was running, once, and never sells one that runs", function()
			local s: BuildRules.State = {
				coins = 1e6,
				stations = {},
				builds = {
					station = { item = "SecondTub", endsAt = 99999 },
					room = { item = "CatHotel", endsAt = 99999 },
				},
			}
			expect(BuildRules.start(s, "SecondTub", 0, on)).to.equal(0) -- paid for already
			expect(s.coins).to.equal(1e6)
			local ended = BuildRules.endInstant(s, on)
			expect(#ended).to.equal(2)
			expect(s.stations.SecondTub).to.equal(true)
			expect(s.stations.CatHotel).to.equal(true)
			expect(next(s.builds)).to.equal(nil)
			expect(#BuildRules.endInstant(s, on)).to.equal(0)
		end)
	end)
	describe("hotelQuick (issue 4188)", function()
		local FinishRules = require(game:GetService("ReplicatedStorage").Shared.FinishRules)
		local function off(_flag: string): boolean
			return false
		end
		local function quick(flag: string): boolean
			return flag == BuildRules.HOTEL_QUICK_FLAG
		end
		-- every switch but buildInstant, with which no build has a time
		local function all(flag: string): boolean
			return flag ~= BuildRules.ALL_NOW_FLAG
		end

		it("builds the Cat Hotel in 10 seconds with the switch on, and only the hotel", function()
			expect(BuildRules.HOTEL_QUICK_SECONDS).to.equal(10)
			expect((BuildRules.item("CatHotel", off) :: BuildRules.Item).seconds).to.equal(20 * 60)
			expect((BuildRules.item("CatHotel", nil) :: BuildRules.Item).seconds).to.equal(20 * 60)
			local hotel = BuildRules.item("CatHotel", quick) :: BuildRules.Item
			expect(hotel.seconds).to.equal(10)
			expect(hotel.price).to.equal(1500)
			expect((BuildRules.item("CatHotel", all) :: BuildRules.Item).seconds).to.equal(10)
			expect((BuildRules.item("HotelRoom3", all) :: BuildRules.Item).seconds).to.equal(
				30 * 60
			)
			expect((BuildRules.item("HotelRoom4", all) :: BuildRules.Item).seconds).to.equal(3600)
		end)

		it("never shows a Finish now price on the 10 second build", function()
			expect(FinishRules.tier(BuildRules.HOTEL_QUICK_SECONDS, off)).to.equal(nil)
			expect(FinishRules.tier(BuildRules.HOTEL_QUICK_SECONDS, all)).to.equal(nil)
		end)

		it("ends a hotel build that was running with the old time 10 seconds from now", function()
			local s: BuildRules.State = {
				coins = 0,
				stations = {},
				builds = {
					room = { item = "CatHotel", endsAt = 1000 + 20 * 60 },
					station = { item = "Counter1", endsAt = 1000 + 5 * 60 },
				},
			}
			expect(BuildRules.shortenQuick(s, 1100, off)).to.equal(false)
			expect(s.builds.room.endsAt).to.equal(1000 + 20 * 60)
			expect(BuildRules.shortenQuick(s, 1100, quick)).to.equal(true)
			expect(s.builds.room.endsAt).to.equal(1110)
			expect(s.builds.station.endsAt).to.equal(1000 + 5 * 60) -- another build keeps its time
			expect(BuildRules.shortenQuick(s, 1105, quick)).to.equal(false) -- never later, never twice
			expect(s.builds.room.endsAt).to.equal(1110)
			expect(#BuildRules.finish(s, 1109)).to.equal(0)
			expect(BuildRules.finish(s, 1110)[1]).to.equal("CatHotel")
			expect(s.stations.CatHotel).to.equal(true)
		end)

		it(
			"moves the Second Builder's hotel build too, and leaves one that is nearly done",
			function()
				local s: BuildRules.State = {
					coins = 0,
					stations = {},
					builds = { [BuildRules.EXTRA] = { item = "CatHotel", endsAt = 5000 } },
				}
				expect(BuildRules.shortenQuick(s, 1000, quick)).to.equal(true)
				expect(s.builds[BuildRules.EXTRA].endsAt).to.equal(1010)
				local near: BuildRules.State = {
					coins = 0,
					stations = {},
					builds = { room = { item = "CatHotel", endsAt = 1004 } },
				}
				expect(BuildRules.shortenQuick(near, 1000, quick)).to.equal(false)
				expect(near.builds.room.endsAt).to.equal(1004)
			end
		)

		it("starts a new hotel build with the short time", function()
			local s: BuildRules.State = { coins = 1500, stations = {}, builds = {} }
			expect(BuildRules.start(s, "CatHotel", 1000, function(flag: string): boolean
				return flag == "catHotel"
					or flag == "expansionDoor"
					or flag == BuildRules.HOTEL_QUICK_FLAG
			end)).to.equal(1500)
			expect(s.builds.room.endsAt).to.equal(1010)
		end)
	end)
	describe("spaQuick (issue 4289)", function()
		local FinishRules = require(game:GetService("ReplicatedStorage").Shared.FinishRules)
		local function quick(flag: string): boolean
			return flag == BuildRules.SPA_QUICK_FLAG
		end
		-- every switch but buildInstant, with which no build has a time
		local function all(flag: string): boolean
			return flag ~= BuildRules.ALL_NOW_FLAG
		end
		local function without(flag: string): boolean
			return flag ~= BuildRules.SPA_QUICK_FLAG and flag ~= BuildRules.ALL_NOW_FLAG
		end

		it("builds Spa Level 2 in 30 seconds with the switch on, and only Spa Level 2", function()
			expect((BuildRules.item("SpaTier2", nil) :: BuildRules.Item).seconds).to.equal(5 * 60)
			expect((BuildRules.item("SpaTier2", without) :: BuildRules.Item).seconds).to.equal(
				5 * 60
			)
			local up = BuildRules.item("SpaTier2", quick) :: BuildRules.Item
			expect(up.seconds).to.equal(30)
			expect(up.price).to.equal(2500)
			expect((BuildRules.item("SpaTier2", all) :: BuildRules.Item).seconds).to.equal(30)
			expect((BuildRules.item("SpaTier3", all) :: BuildRules.Item).seconds).to.equal(3600)
			expect((BuildRules.item("CatHotel", quick) :: BuildRules.Item).seconds).to.equal(
				20 * 60
			)
		end)

		it("shows no Finish now price on it while buildProgress is on", function()
			expect(FinishRules.tier(BuildRules.SPA_QUICK_SECONDS, all)).to.equal(nil)
		end)

		it("starts a new Spa Level 2 build with the short time", function()
			local s: BuildRules.State = {
				coins = 2500,
				stations = { SecondTub = true, Counter1 = true, WaitSeats1 = true },
				builds = {},
			}
			expect(BuildRules.start(s, "SpaTier2", 1000, all) ~= nil).to.equal(true)
			expect(s.builds.room.endsAt).to.equal(1030)
		end)

		it(
			"ends one that was running with the old time 30 seconds from now, each by its own switch",
			function()
				local s: BuildRules.State = {
					coins = 0,
					stations = {},
					builds = {
						room = { item = "SpaTier2", endsAt = 1300 },
						[BuildRules.EXTRA] = { item = "CatHotel", endsAt = 2200 },
					},
				}
				expect(BuildRules.shortenQuick(s, 1000, function(_flag: string): boolean
					return false
				end)).to.equal(false)
				expect(BuildRules.shortenQuick(s, 1000, quick)).to.equal(true)
				expect(s.builds.room.endsAt).to.equal(1030)
				expect(s.builds[BuildRules.EXTRA].endsAt).to.equal(2200)
				expect(BuildRules.shortenQuick(s, 1010, quick)).to.equal(false) -- never later, never twice
				expect(s.builds.room.endsAt).to.equal(1030)
				expect(BuildRules.finish(s, 1030)[1]).to.equal("SpaTier2")
			end
		)
	end)
	describe("anyTwoBuilds (issue 4049)", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		-- the tubs and the Build catalogue: station builds a new spa can start
		local BASE = { "tubBuilds", "dirtLevels", "buildCatalogue" }
		local function flags(extra: string?): (string) -> boolean
			return function(flag: string): boolean
				return table.find(BASE, flag) ~= nil or flag == extra
			end
		end
		local on = flags(BuildRules.ANY_TWO_FLAG)
		local without = flags(nil)
		local function state(): BuildRules.State
			return { coins = 1e9, stations = {}, builds = {} }
		end
		-- two builds of one kind that a new spa can start, whatever the tuning says
		local function pair(kind: string): (string, string)
			local found: { string } = {}
			for _, id in BuildRules.offered(on) do
				local item = BuildRules.item(id, on) :: BuildRules.Item
				if
					item.slot == kind
					and not BuildRules.instant(id, on)
					and BuildRules.canStart(state(), id, on, 2)
				then
					table.insert(found, id)
				end
			end
			assert(#found >= 2, `two {kind} builds a new spa can start`)
			return found[1], found[2]
		end

		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuildRules.ANY_TWO_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildRules.ANY_TWO_FLAG]).to.equal(true)
		end)
		it("knows the Second Builder's slot", function()
			expect(table.find(BuildRules.SLOTS, BuildRules.EXTRA)).to.be.ok()
			for _, item in BuildRules.ITEMS do
				expect(item.slot).never.to.equal(BuildRules.EXTRA) -- no build is of that kind
			end
		end)
		it("runs two builds of one kind with the pass, the second in the extra slot", function()
			local a, b = pair("station")
			local s = state()
			expect(BuildRules.start(s, a, 0, on, 2) >= 0).to.equal(true)
			expect(BuildRules.canStart(s, b, on, 2)).to.equal(true)
			BuildRules.start(s, b, 0, on, 2)
			expect(s.builds.station.item).to.equal(a)
			expect(s.builds[BuildRules.EXTRA].item).to.equal(b)
			expect(BuildRules.count(s.builds)).to.equal(2)
			local build, slot = BuildRules.buildOf(s.builds, b)
			expect(build).to.be.ok()
			expect(slot).to.equal(BuildRules.EXTRA)
		end)
		it("never starts a build that already runs a second time", function()
			local a = pair("station")
			local s = state()
			BuildRules.start(s, a, 0, on, 2)
			local coins = s.coins
			local ok, why = BuildRules.canStart(s, a, on, 2)
			expect(ok).to.equal(false)
			expect(why).to.be.ok()
			expect(BuildRules.start(s, a, 0, on, 2)).to.equal(0)
			expect(s.builds[BuildRules.EXTRA]).to.equal(nil)
			expect(s.coins).to.equal(coins)
		end)
		it("refuses the second build of a kind without the pass or with the switch off", function()
			local a, b = pair("station")
			local s = state()
			BuildRules.start(s, a, 0, on, 1)
			expect(BuildRules.canStart(s, b, on, 1)).to.equal(false)
			expect(BuildRules.canStart(s, b, without, 2)).to.equal(false)
			expect(BuildRules.start(s, b, 0, without, 2)).to.equal(0)
			expect(s.builds[BuildRules.EXTRA]).to.equal(nil)
		end)
		it("never runs a third build", function()
			local a, b = pair("station")
			local s = state()
			BuildRules.start(s, a, 0, on, 2)
			BuildRules.start(s, b, 0, on, 2)
			local ok, why = BuildRules.canStart(s, "Garden", on, 2)
			expect(ok).to.equal(false)
			expect(string.find(why :: string, "Wait for", 1, true)).to.be.ok()
			-- a room and a station build leave no builder for a third either
			local t = state()
			BuildRules.start(t, a, 0, on, 2)
			BuildRules.start(t, "Garden", 0, on, 2)
			expect(t.builds.room.item).to.equal("Garden")
			expect(BuildRules.canStart(t, b, on, 2)).to.equal(false)
		end)
		it("still puts a build of another kind in its own slot", function()
			local a = pair("station")
			local s = state()
			BuildRules.start(s, a, 0, on, 2)
			BuildRules.start(s, "Garden", 0, on, 2)
			expect(s.builds.room.item).to.equal("Garden")
			expect(s.builds[BuildRules.EXTRA]).to.equal(nil)
		end)
		it("finishes the extra build, also with the switch off", function()
			local a, b = pair("station")
			local s = state()
			BuildRules.start(s, a, 0, on, 2)
			BuildRules.start(s, b, 0, on, 2)
			-- the switch went off, the save was loaded again
			s.builds = BuildRules.cleanBuilds(s.builds)
			expect(s.builds[BuildRules.EXTRA].item).to.equal(b)
			local done = BuildRules.finish(s, 1e9)
			expect(#done).to.equal(2)
			expect(s.stations[a]).to.equal(true)
			expect(s.stations[b]).to.equal(true)
			expect(next(s.builds)).to.equal(nil)
		end)
		it("holds one builder back while an extra build is left running", function()
			local a, b = pair("station")
			local s = state()
			s.builds[BuildRules.EXTRA] = { item = a, endsAt = 100 }
			expect(BuildRules.canStart(s, b, on, 1)).to.equal(false)
			expect(BuildRules.canStart(s, b, on, 2)).to.equal(true) -- it takes the station slot
		end)
		it(
			"keeps a known build of any kind in the extra slot and parks one it does not know",
			function()
				local builds = BuildRules.cleanBuilds({
					extra = { item = "Garden", endsAt = 50 },
				})
				expect(builds.extra.item).to.equal("Garden")
				expect(BuildRules.cleanBuilds({ extra = { item = "Nope", endsAt = 50 } }).extra).to.equal(
					nil
				)
				expect(BuildRules.isStranger("extra", { item = "Nope", endsAt = 50 })).to.equal(
					true
				)
				expect(BuildRules.isStranger("extra", { item = "Garden", endsAt = 50 })).to.equal(
					false
				)
			end
		)
	end)
end
