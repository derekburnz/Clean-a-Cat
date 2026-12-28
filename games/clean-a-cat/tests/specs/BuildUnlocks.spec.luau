--!strict
-- Switches toolLocks (issue 2212) and buildPieces (issue 2213): the Build window shows the later bow tiers locked
-- with what opens them, and numbers the next spa tier's pieces with one picture each.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row?
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		return nil
	end
	local function none(): boolean
		return false
	end

	describe("the switches", function()
		it("are both off by default", function()
			for _, key in { BuildViewRules.LOCKS_FLAG, BuildViewRules.PIECES_FLAG } do
				expect(table.find(LiveFlags.KEYS, key) ~= nil).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[key]).to.equal(true)
			end
		end)
	end)

	describe("toolLocks", function()
		local BASE = { "toolsBoard", "bowTiers", "tierSlots", "buildBits" }
		local withLocks = table.clone(BASE)
		table.insert(withLocks, BuildViewRules.LOCKS_FLAG)
		local ON = flags(withLocks)

		it("lists no later tier with the switch off", function()
			local rows = BuildViewRules.upgrades(flags(BASE), none, "Ribbon")
			expect(find(rows, "Satin")).to.equal(nil)
			expect(find(rows, "Golden")).to.equal(nil)
		end)

		it("lists every tier after the next one, locked behind the bow before it", function()
			local rows = BuildViewRules.upgrades(ON, none, "Ribbon")
			expect((find(rows, "Silk") :: BuildViewRules.Row).state).to.equal("buy")
			local satin = find(rows, "Satin") :: BuildViewRules.Row
			expect(satin.state).to.equal("locked")
			expect(satin.action).to.equal(nil)
			expect(satin.price).to.equal(nil)
			expect(satin.lockIcon).to.equal(BuildViewRules.bowIcon("Silk"))
			expect(satin.tier).to.equal(3)
			expect(satin.name).to.equal("Satin bow")
			expect(BuildViewRules.doesOf(satin)).to.equal("+7 coins on every cat you wash")
			expect(#(satin.bits or {})).to.equal(1)
			local golden = find(rows, "Golden") :: BuildViewRules.Row
			expect(golden.lockIcon).to.equal(BuildViewRules.bowIcon("Satin"))
			expect(golden.tier).to.equal(4)
		end)

		it("shows nothing locked once the best bow is bought", function()
			for _, row in BuildViewRules.upgrades(ON, none, "Golden") do
				expect(row.state ~= "locked").to.equal(true)
			end
		end)
	end)

	describe("buildPieces", function()
		local GAME = {
			"builds",
			"tubBuilds",
			"dirtLevels",
			"buildCatalogue",
			"tierSlots",
			"doorSign",
			"rinser",
			"waitSeats",
			"catHotel",
			"expansionDoor",
			BuildLineRules.FLAG,
			SpaTierRules.FLAG,
		}
		local withPieces = table.clone(GAME)
		table.insert(withPieces, BuildViewRules.PIECES_FLAG)
		local function rows(on: { string }, built: { string }): { BuildViewRules.Row }
			local stations: { [string]: boolean } = {}
			for _, id in built do
				stations[id] = true
			end
			return BuildViewRules.builds({}, stations, 0, flags(on))
		end

		it("numbers nothing with the switch off", function()
			for _, row in rows(GAME, {}) do
				expect(row.piece).to.equal(nil)
				expect(row.pieces).to.equal(nil)
			end
		end)

		it("numbers the next tier's pieces and shows them all on the tier up", function()
			local list = rows(withPieces, { "Counter1" })
			expect((find(list, "SecondTub") :: BuildViewRules.Row).piece).to.equal(1)
			expect((find(list, "WaitSeats1") :: BuildViewRules.Row).piece).to.equal(3)
			local up = find(list, "SpaTier2") :: BuildViewRules.Row
			expect(up.piece).to.equal(nil)
			local pieces = up.pieces or {}
			expect(#pieces).to.equal(3)
			expect(pieces[1].number).to.equal(1)
			expect(pieces[1].icon).to.equal(BuildViewRules.buildIcon("SecondTub"))
			expect(pieces[1].done).to.equal(false)
			expect(pieces[2].done).to.equal(true)
		end)

		it("drops the pieces once the tier up can be bought, and moves to the next tier", function()
			local up =
				find(rows(withPieces, { "SecondTub", "Counter1", "WaitSeats1" }), "SpaTier2") :: BuildViewRules.Row
			expect(up.state).to.equal("buy")
			expect(up.pieces).to.equal(nil)
			local list = rows(withPieces, { "SecondTub", "Counter1", "WaitSeats1", "SpaTier2" })
			local three = find(list, "SpaTier3") :: BuildViewRules.Row
			-- (issue 4872) the Brush Table is not in the game with these switches, so it is no line to tick
			expect(#(three.pieces or {})).to.equal(3)
			expect((find(list, "ThirdTub") :: BuildViewRules.Row).piece).to.equal(1)
		end)

		it("draws a row again when a piece is built", function()
			local before = rows(withPieces, {})
			local up = find(before, "SpaTier2") :: BuildViewRules.Row
			local other = table.clone(up)
			other.pieces = { { number = 1, icon = "X", done = true } }
			expect(BuildViewRules.sameShape({ up }, { other })).to.equal(false)
			expect(BuildViewRules.sameShape({ up }, { table.clone(up) })).to.equal(true)
		end)
	end)
end
