--!strict
-- Switch spaEarly (issue 4765): Spa Level 2 for 250 coins with the Second Tub alone, and the Cat Hotel for 400.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildSideRules = require(Shared:WaitForChild("BuildSideRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
	local TierBarRules = require(Shared:WaitForChild("TierBarRules"))

	type IsOn = (string) -> boolean
	-- the game as live has it
	local GAME = {
		"builds",
		"tubBuilds",
		"dirtLevels",
		"noVipRoom",
		"buildCatalogue",
		"bigSteps",
		"tierSlots",
		"doorSign",
		"rinser",
		"waitSeats",
		"catHotel",
		"expansionDoor",
		"hotelQuick",
		"spaQuick",
		"buildPieces",
		BuildViewRules.STEP_FLAG,
		BuildLineRules.FLAG,
		BuildLineRules.EARLY_FLAG,
		SpaTierRules.FLAG,
	}
	local function with(more: { string }): IsOn
		local on: { [string]: boolean } = {}
		for _, name in GAME do
			on[name] = true
		end
		for _, name in more do
			on[name] = true
		end
		return function(name: string): boolean
			return on[name] == true
		end
	end
	local OFF = with({})
	local ON = with({ SpaTierRules.EARLY_FLAG })
	local NOW = with({ SpaTierRules.EARLY_FLAG, BuildRules.ALL_NOW_FLAG })

	local function state(coins: number, built: { string }): BuildRules.State
		local stations: { [string]: boolean } = {}
		for _, id in built do
			stations[id] = true
		end
		return { coins = coins, stations = stations, builds = {} }
	end
	local function item(id: string, isOn: IsOn): BuildRules.Item
		return BuildRules.item(id, isOn) :: BuildRules.Item
	end
	local function needs(id: string, isOn: IsOn): string
		return table.concat(item(id, isOn).needs or {}, ",")
	end
	local function rows(built: { string }, isOn: IsOn): { BuildViewRules.Row }
		return BuildViewRules.builds({}, state(0, built).stations, 0, isOn)
	end
	local function find(list: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in list do
			if row.id == id then
				return row
			end
		end
		error(`no row {id}`)
	end
	local function places(built: { string }, isOn: IsOn): { [string]: number }
		local list = rows(built, isOn)
		local out: { [string]: number } = {}
		for index, row in BuildViewRules.arrange(list, BuildViewRules.order(list, isOn), isOn) do
			out[row.id] = index
		end
		return out
	end

	it("is a switch that is off by default", function()
		expect(table.find(LiveFlags.KEYS, SpaTierRules.EARLY_FLAG) ~= nil).to.equal(true)
		expect(LiveFlags.OFF_BY_DEFAULT[SpaTierRules.EARLY_FLAG]).to.equal(true)
	end)

	describe("what the server takes", function()
		it("starts Spa Level 2 with 250 coins and only the Second Tub", function()
			local ok, why = BuildRules.canStart(state(249, { "SecondTub" }), "SpaTier2", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Needs 250 coins")
			ok, why = BuildRules.canStart(state(250, { "Counter1", "WaitSeats1" }), "SpaTier2", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Build the Second Tub first")
			local s = state(250, { "SecondTub" })
			expect(BuildRules.start(s, "SpaTier2", 1000, ON)).to.equal(250)
			expect(s.coins).to.equal(0)
			expect(s.builds.room.endsAt).to.equal(1030) -- spaQuick's 30 seconds stay
			-- buildInstant: it stands at once, for the same price
			local now = state(250, { "SecondTub" })
			expect(BuildRules.start(now, "SpaTier2", 1000, NOW)).to.equal(250)
			expect(now.stations.SpaTier2).to.equal(true)
			expect(now.builds.room).to.equal(nil)
		end)

		it("sells the Cat Hotel for 400, after Spa Level 2 only", function()
			local ok, why = BuildRules.canStart(state(9999, { "SecondTub" }), "CatHotel", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Reach Spa Tier 2 first")
			local two = { "SecondTub", "SpaTier2" }
			ok, why = BuildRules.canStart(state(399, two), "CatHotel", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Needs 400 coins")
			local s = state(400, two)
			expect(BuildRules.start(s, "CatHotel", 1000, ON)).to.equal(400)
			expect(s.builds.room.endsAt).to.equal(1010) -- hotelQuick's 10 seconds stay
			local now = state(400, two)
			expect(BuildRules.start(now, "CatHotel", 1000, NOW)).to.equal(400)
			expect(now.stations.CatHotel).to.equal(true)
		end)

		it("changes nothing with the switch off", function()
			expect(item("SpaTier2", OFF).price).to.equal(2500)
			expect(needs("SpaTier2", OFF)).to.equal("SecondTub,Counter1,WaitSeats1")
			expect(item("CatHotel", OFF).price).to.equal(1500)
			expect((BuildRules.canStart(state(9999, { "SecondTub" }), "SpaTier2", OFF))).to.equal(
				false
			)
			-- asked for with the switch on first, the off item is still the old one (each has its own copy)
			expect(item("SpaTier2", ON).price).to.equal(250)
			expect(item("SpaTier2", OFF).price).to.equal(2500)
			expect(item("SpaTier2", OFF).seconds).to.equal(30)
			expect(item("CatHotel", ON).seconds).to.equal(10)
		end)

		it("leaves every other build as it was, Spa Level 3 too", function()
			for _, id in BuildRules.IDS do
				if id ~= "SpaTier2" and id ~= "CatHotel" then
					local a, b = item(id, OFF), item(id, ON)
					expect(b.price).to.equal(a.price)
					expect(b.seconds).to.equal(a.seconds)
					expect(b.requires).to.equal(a.requires)
					expect(b.tier).to.equal(a.tier)
					expect(needs(id, ON)).to.equal(needs(id, OFF))
				end
			end
			expect(item("SpaTier3", ON).price).to.equal(20000)
			-- it still leads through the counter and the chairs: their second steps need the first
			expect(item("Counter2", ON).requires).to.equal("Counter1")
			expect(item("WaitSeats2", ON).requires).to.equal("WaitSeats1")
			expect((BuildRules.canStart(state(9999, {}), "Counter1", ON))).to.equal(true)
		end)

		it("lets spaTiersFree win, and pays nothing back", function()
			local FREE = with({ SpaTierRules.EARLY_FLAG, SpaTierRules.FREE_FLAG })
			expect(item("SpaTier2", FREE).price).to.equal(0)
			expect(item("CatHotel", FREE).price).to.equal(400)
			local coins = BuildRules.oldRefund({ SpaTier2 = true, CatHotel = true }, {}, ON)
			expect(coins).to.equal(0)
		end)
	end)

	describe("what the Build window says", function()
		it("asks for the Second Tub alone, then shows 250", function()
			local up = find(rows({}, ON), "SpaTier2")
			expect(up.state).to.equal("locked")
			expect(#(up.pieces or {})).to.equal(1)
			expect((up.pieces :: any)[1].name).to.equal("Second Tub")
			local done, total = TierBarRules.progress(up, true)
			expect(done).to.equal(0)
			expect(total).to.equal(1)
			up = find(rows({ "SecondTub" }, ON), "SpaTier2")
			expect(up.state).to.equal("buy")
			expect(up.price).to.equal(250)
			done, total = TierBarRules.progress(up, true)
			expect(done).to.equal(1)
			expect(total).to.equal(1)
			expect(#BuildSideRules.pieces(up)).to.equal(1)
			expect(find(rows({ "SecondTub", "SpaTier2" }, ON), "CatHotel").price).to.equal(400)
			-- off: three pieces, as today
			local old = find(rows({ "SecondTub" }, OFF), "SpaTier2")
			expect(old.state).to.equal("locked")
			expect(#(old.pieces or {})).to.equal(3)
			local all = find(rows({ "SecondTub", "Counter1", "WaitSeats1" }, OFF), "SpaTier2")
			expect(all.price).to.equal(2500)
			expect(#BuildSideRules.pieces(all)).to.equal(3)
		end)

		it("names the step to build now in Spa Level 3's list", function()
			local function names(built: { string }): string
				local out: { string } = {}
				for _, piece in find(rows(built, ON), "SpaTier3").pieces or {} do
					table.insert(out, `{piece.name}{if piece.done then "+" else ""}`)
				end
				return table.concat(out, ",", 1, 3)
			end
			local two = { "SecondTub", "SpaTier2" }
			expect(names(two)).to.equal("Third Tub,Wood Counter,Waiting Chairs")
			table.insert(two, "Counter1")
			expect(names(two)).to.equal("Third Tub,Painted Counter,Waiting Chairs")
			table.insert(two, "Counter2")
			expect(names(two)).to.equal("Third Tub,Painted Counter+,Waiting Chairs")
		end)

		it("lists the Cat Hotel first once Spa Level 2 stands", function()
			local one = places({ "SecondTub" }, ON)
			expect(one.SpaTier2).to.equal(1)
			-- the counter and the chairs can be bought: above everything that waits for Spa Level 2
			expect(one.WaitSeats1 < one.CatHotel).to.equal(true)
			expect(one.Counter1 < one.CatHotel).to.equal(true)
			local two = places({ "SecondTub", "SpaTier2" }, ON)
			expect(two.CatHotel).to.equal(1)
			expect(two.ThirdTub).to.equal(2)
			expect(two.Counter1).to.equal(3)
			expect(two.WaitSeats1).to.equal(4)
			expect(two.SpaTier3).to.equal(5)
			-- off: the counter and the chairs stand above Spa Level 2, as today
			local off = places({ "SecondTub" }, OFF)
			expect(off.Counter1).to.equal(1)
			expect(off.WaitSeats1).to.equal(2)
			expect(off.SpaTier2).to.equal(3)
		end)
	end)
end
