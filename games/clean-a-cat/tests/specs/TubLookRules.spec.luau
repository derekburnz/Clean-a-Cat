--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))

return function()
	local function all(_name: string): boolean
		return true
	end
	local function none(_name: string): boolean
		return false
	end
	local function with(flags: { string }): (flag: string) -> boolean
		return function(flag: string): boolean
			return table.find(flags, flag) ~= nil
		end
	end

	describe("TubLookRules (switch tubLook, issue 1864)", function()
		it("starts as tin and takes the best step built", function()
			expect(TubLookRules.look({})).to.equal("Tin")
			expect(TubLookRules.look({ SecondTub = true })).to.equal("Tin")
			expect(TubLookRules.look({ TubLook1 = true })).to.equal("Wood")
			expect(TubLookRules.look({ TubLook1 = true, TubLook2 = true })).to.equal("Porcelain")
			expect(TubLookRules.look({ TubLook1 = true, TubLook2 = true, TubLook3 = true })).to.equal(
				"Marble"
			)
			-- a later step counts even with one missing
			expect(TubLookRules.look({ TubLook4 = true })).to.equal("Gold")
		end)

		it("names each look's model and always gives a tub", function()
			expect(TubLookRules.asset("Tin", all)).to.equal("CleanACat_Station_Tub_Tin")
			expect(TubLookRules.asset("Wood", all)).to.equal("CleanACat_Station_Tub_Wood")
			expect(TubLookRules.asset("Porcelain", all)).to.equal("CleanACat_Station_Tub")
			expect(TubLookRules.asset("Marble", all)).to.equal("CleanACat_Station_Tub_Marble")
			expect(TubLookRules.asset("Gold", all)).to.equal("CleanACat_Station_Tub_Gold")
			-- a model that is not in the game, no look at all and a made up look: the plain tub
			expect(TubLookRules.asset("Gold", none)).to.equal("CleanACat_Station_Tub")
			expect(TubLookRules.asset(nil, all)).to.equal("CleanACat_Station_Tub")
			expect(TubLookRules.asset(7, all)).to.equal("CleanACat_Station_Tub")
			expect(TubLookRules.asset("Diamond", all)).to.equal("CleanACat_Station_Tub")
		end)

		it("has one look for each step of the line", function()
			expect(#TubLookRules.LOOKS).to.equal(#TubLookRules.IDS)
			local line = BuildLineRules.lineOf("TubLook1")
			expect(line).to.be.ok()
			for step, id in TubLookRules.IDS do
				local found, at = BuildLineRules.lineOf(id)
				expect(found).to.equal(line)
				expect(at).to.equal(step)
				expect(BuildRules.ITEMS[id]).to.be.ok()
			end
		end)

		it("pays more for every wash with each step, the best step only", function()
			local function pay(stations: { [string]: boolean }, rarity: string?): number
				return CatalogueRules.pay(stations, all, rarity)
			end
			expect(pay({}, "Common")).to.equal(0)
			expect(pay({ TubLook1 = true }, "Common")).to.be.near(0.1, 1e-9)
			expect(pay({ TubLook1 = true, TubLook2 = true }, "Common")).to.be.near(0.15, 1e-9)
			expect(pay({ TubLook1 = true, TubLook2 = true, TubLook3 = true }, "Rare")).to.be.near(
				0.2,
				1e-9
			)
			expect(
				pay(
					{ TubLook1 = true, TubLook2 = true, TubLook3 = true, TubLook4 = true },
					"Common"
				)
			).to.be.near(0.3, 1e-9)
			-- a cat with no rarity (the kitten) is paid the tub look too
			expect(pay({ TubLook1 = true }, nil)).to.be.near(0.1, 1e-9)
			-- a step that is not in the game pays nothing
			expect(CatalogueRules.pay({ TubLook1 = true }, none, "Common")).to.equal(0)
		end)

		it("is offered only with its switch, in order, at Design's prices", function()
			local off = with({ "tubBuilds", "dirtLevels", "buildCatalogue", "buildLines" })
			expect(BuildRules.shown("TubLook1", off)).to.equal(false)
			local on =
				with({ "tubBuilds", "dirtLevels", "buildCatalogue", "buildLines", "tubLook" })
			local prices = { 800, 4000, 12000, 40000 }
			for step, id in TubLookRules.IDS do
				expect(BuildRules.shown(id, on)).to.equal(true)
				local item = BuildRules.item(id, on) :: BuildRules.Item
				expect(item.price).to.equal(prices[step])
			end
		end)

		it("shows one row on the Build board: its next step, its picture and its coins", function()
			local on = with({
				"builds",
				"tubBuilds",
				"dirtLevels",
				"buildCatalogue",
				"buildLines",
				"buildBits",
				"spaTiers",
				"tubLook",
			})
			local function row(built: { [string]: boolean }): BuildViewRules.Row?
				local found: BuildViewRules.Row? = nil
				for _, entry in BuildViewRules.builds({}, built, 5000, on) do
					if string.sub(entry.id, 1, 7) == "TubLook" then
						expect(found).to.equal(nil) -- one row for the line
						found = entry
					end
				end
				return found
			end
			-- a tier 1 spa: the row waits behind the tier 2 badge
			local first = row({ SecondTub = true }) :: BuildViewRules.Row
			expect(first.id).to.equal("TubLook1")
			expect(first.lockTier).to.equal(2)
			-- tier 2: Wood Tubs can be bought, with its own picture and "+10%"
			local tierTwo =
				{ SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true }
			local wood = row(tierTwo) :: BuildViewRules.Row
			expect(wood.id).to.equal("TubLook1")
			expect(wood.lockTier).to.equal(nil)
			expect(wood.state).to.equal("buy")
			expect(wood.price).to.equal(800)
			expect(wood.icon).to.equal("ShopBuildTubLook1")
			local bits = wood.bits :: { BuildViewRules.Bit }
			expect(bits[1].icon).to.equal("Coins")
			expect(bits[1].text).to.equal("+10%")
			-- Porcelain after Wood, and Marble waits for tier 3
			tierTwo.TubLook1 = true
			expect((row(tierTwo) :: BuildViewRules.Row).id).to.equal("TubLook2")
			tierTwo.TubLook2 = true
			local marble = row(tierTwo) :: BuildViewRules.Row
			expect(marble.id).to.equal("TubLook3")
			expect(marble.lockTier).to.equal(3)
		end)

		it("opens steps 1 and 2 at spa tier 2 and steps 3 and 4 at tier 3", function()
			expect(SpaTierRules.opensAt("TubLook1")).to.equal(2)
			expect(SpaTierRules.opensAt("TubLook2")).to.equal(2)
			expect(SpaTierRules.opensAt("TubLook3")).to.equal(3)
			expect(SpaTierRules.opensAt("TubLook4")).to.equal(3)
		end)

		it("swaps the room tub at once when no cat sits in it (issue 2069)", function()
			expect(
				TubLookRules.swapNow(
					"CleanACat_Station_Tub_Tin",
					"CleanACat_Station_Tub_Wood",
					false
				)
			).to.equal(true)
			expect(
				TubLookRules.swapNow(
					"CleanACat_Station_Tub_Wood",
					"CleanACat_Station_Tub_Wood",
					false
				)
			).to.equal(false)
			expect(
				TubLookRules.swapNow(
					"CleanACat_Station_Tub_Tin",
					"CleanACat_Station_Tub_Wood",
					true
				)
			).to.equal(false)
			expect(TubLookRules.swapNow(nil, "CleanACat_Station_Tub_Wood", false)).to.equal(false)
		end)
	end)
end
