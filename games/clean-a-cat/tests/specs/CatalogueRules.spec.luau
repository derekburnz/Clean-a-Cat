--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local ON = flags({ "builds", "buildCatalogue", "tierSlots" })
	local OFF = flags({ "builds", "tierSlots" })
	local function all(_id: string): boolean
		return true
	end
	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		error("no row " .. id)
	end

	describe("CatalogueRules", function()
		it("has a build item, a window-only row and a placement for every perk", function()
			for id in CatalogueRules.PERKS do
				local item = BuildRules.ITEMS[id]
				expect(item).to.be.ok()
				expect(item.windowOnly).to.equal(true)
				expect(item.flag).to.equal(CatalogueRules.FLAG)
				expect(table.find(BuildRules.IDS, id)).to.be.ok()
				expect(CatalogueRules.PLACES[id]).to.be.ok()
				expect(item.seconds <= 20 * 3600).to.equal(true) -- Growth: no build over 20 h
			end
		end)

		it("is out of the game, the board and the perks while the switch is off", function()
			local stations: { [string]: boolean } = { Counter4 = true, FrontGarden = true }
			expect(table.find(BuildRules.offered(OFF), "Counter1")).never.to.be.ok()
			local tips, patience = BuildRules.cataloguePerks(stations, OFF)
			expect(tips).to.equal(0)
			expect(patience).to.equal(0)
		end)

		it("follows Growth's review on #1369: no 24 h Garden, and one cheap 8 h build", function()
			local tubs = flags({ "builds", "buildCatalogue", "tubBuilds", "dirtLevels" })
			local garden = BuildRules.item("Garden", tubs)
			expect(garden and garden.seconds).to.equal(20 * 3600)
			expect(garden and garden.price).to.equal(25000)
			local before = BuildRules.item("Garden", flags({ "tubBuilds", "dirtLevels" }))
			expect(before and before.seconds).to.equal(24 * 3600)
			local tank = BuildRules.ITEMS.FishTank
			expect(tank.seconds >= 8 * 3600).to.equal(true)
			expect(tank.price <= 1000).to.equal(true)
		end)

		it("is never a builder board row", function()
			for _, id in BuildRules.boardOffered(ON) do
				expect(CatalogueRules.PERKS[id]).never.to.be.ok()
			end
		end)

		it("counts only the best Counter tier", function()
			local stations: { [string]: boolean } =
				{ Counter1 = true, Counter2 = true, Counter3 = true }
			local tips = CatalogueRules.perks(stations, all)
			expect(math.abs(tips - 0.06) < 1e-9).to.equal(true)
			local ids = CatalogueRules.counted(stations, all)
			expect(#ids).to.equal(1)
			expect(ids[1]).to.equal("Counter3")
		end)

		it("caps tips at 20% and heart bars at 30%", function()
			local stations: { [string]: boolean } = {}
			for id in CatalogueRules.PERKS do
				stations[id] = true
			end
			local tips, patience = BuildRules.cataloguePerks(stations, ON)
			expect(tips <= CatalogueRules.TIPS_CAP + 1e-9).to.equal(true)
			expect(patience <= CatalogueRules.PATIENCE_CAP + 1e-9).to.equal(true)
			-- every perk on: 8 + 1 + 2 + 3 = 14% tips, 15 + 10 = 25% longer bars, both under the caps
			expect(math.abs(tips - 0.14) < 1e-9).to.equal(true)
			expect(math.abs(patience - 0.25) < 1e-9).to.equal(true)
		end)

		it("places one piece per spot, and swaps the Counter tier in place", function()
			local placed = CatalogueRules.placements({ PottedPlants = true, Counter1 = true }, all)
			expect(#placed).to.equal(4)
			local later = CatalogueRules.placements({ Counter1 = true, Counter2 = true }, all)
			expect(#later).to.equal(1)
			expect(later[1].key).to.equal("Counter2_SpotCounterTier")
			expect(later[1].model).to.equal("CleanACat_Build_Counter2")
		end)

		it("shows the Counter as one tier slot with its perk", function()
			local rows = BuildViewRules.builds({}, {}, 0, ON)
			local count = 0
			for _, row in rows do
				if string.sub(row.id, 1, 7) == "Counter" then
					count += 1
				end
			end
			expect(count).to.equal(1)
			local wood = find(rows, "Counter1")
			expect(wood.name).to.equal("Wood Counter")
			expect(wood.say).to.equal("300 coins · 5m · +2% tips")
			local built: { [string]: boolean } = { Counter1 = true }
			local next = find(BuildViewRules.builds({}, built, 0, ON), "Counter2")
			expect(next.name).to.equal("Counter upgrade")
			expect(next.say).to.equal("Tier 1 to 2 · 1500 coins · 30m · +4% tips")
		end)

		it("says what a decor build adds", function()
			local rug = find(BuildViewRules.builds({}, {}, 0, ON), "RugSet")
			expect(rug.say).to.equal("400 coins · 10m · Looks nice")
			expect(rug.icon).to.equal("ShopBuildRugSet")
		end)
	end)
end
