--!strict
return function()
	local TownPropRules = require(game:GetService("ReplicatedStorage").Shared.TownPropRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local TownMapRules = require(game:GetService("ReplicatedStorage").Shared.TownMapRules)

	describe("TownPropRules (townRing, issue 2127)", function()
		it("puts every station on the map behind a switch that starts off", function()
			for _, prop in TownPropRules.PROPS do
				expect(table.find(TownMapRules.STATIONS, prop.station)).to.be.ok()
				expect(table.find(LiveFlags.KEYS, prop.flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[prop.flag]).to.equal(true)
			end
			expect(#TownPropRules.PROPS).to.equal(#TownMapRules.STATIONS)
		end)

		it("stands nothing off the ring and only the props whose switch is on", function()
			local function all(_key: string): boolean
				return true
			end
			local function boardsOnly(key: string): boolean
				return key == "townBoards"
			end
			expect(#TownPropRules.wanted(false, all)).to.equal(0)
			expect(#TownPropRules.wanted(true, all)).to.equal(#TownPropRules.PROPS)
			local some = TownPropRules.wanted(true, boardsOnly)
			expect(#some).to.equal(1)
			expect(some[1].station).to.equal("Leaderboards")
		end)

		it("starts a new customer up the path nearest their pavement, at its height", function()
			local joins = { [1] = Vector3.new(58, 0.4, 100), [2] = Vector3.new(116, 0.4, 0) }
			local ins = { [1] = Vector3.new(167, 0.4, 289), [2] = Vector3.new(334, 0.4, 0) }
			local entry, join = TownPropRules.entry(Vector3.new(110, 1, 10), joins, ins)
			expect(join).to.equal(Vector3.new(116, 1, 0))
			expect(entry).to.equal(Vector3.new(116 + TownPropRules.PATH_LEAD, 1, 0))
		end)

		it("skips a path missing an end and gives nothing with no paths", function()
			local joins = { [1] = Vector3.new(58, 0, 100), [2] = Vector3.new(116, 0, 0) }
			local ins = { [1] = Vector3.new(167, 0, 289) }
			local _, join = TownPropRules.entry(Vector3.new(110, 0, 10), joins, ins)
			expect(join).to.equal(Vector3.new(58, 0, 100))
			local none = TownPropRules.entry(Vector3.new(0, 0, 0), {}, {})
			expect(none).to.equal(nil)
		end)
	end)
end
