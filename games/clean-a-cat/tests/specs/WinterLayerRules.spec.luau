--!strict
-- Issue 2434: the winter layers on the stalls and the spa fronts (Model-Agent's models from PR 2433).
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
	local WinterLayerRules = require(Shared:WaitForChild("WinterLayerRules"))

	-- the layers PR 2433 put in assets/clean-a-cat/rbx
	local LAYERS = {
		"CleanACat_Prop_TravelStallWinter",
		"CleanACat_Prop_CodeStallWinter",
		"CleanACat_Prop_IdeasBoardWinter",
		"CleanACat_Prop_FeedbackMailboxWinter",
		"CleanACat_Prop_LeaderboardsWinter",
		"CleanACat_Prop_LeaderboardsWideWinter",
	}
	local function has(name: string): boolean
		return table.find(LAYERS, name) ~= nil
	end
	local function layerFor(station: string, swapOn: boolean): string?
		for _, prop in TownPropRules.PROPS do
			if prop.station == station then
				local asset = TownPropRules.assetOf(prop, function(_flag: string): boolean
					return swapOn
				end)
				return WinterLayerRules.stallLayer(asset, true, has)
			end
		end
		error(`no station {station}`)
	end

	describe("WinterLayerRules stalls", function()
		it("gives each stall its own winter layer", function()
			expect(layerFor("Stall", false)).to.equal("CleanACat_Prop_TravelStallWinter")
			expect(layerFor("Codes", false)).to.equal("CleanACat_Prop_CodeStallWinter")
			expect(layerFor("Board", false)).to.equal("CleanACat_Prop_IdeasBoardWinter")
			expect(layerFor("Feedback", false)).to.equal("CleanACat_Prop_FeedbackMailboxWinter")
			expect(layerFor("Leaderboards", false)).to.equal("CleanACat_Prop_LeaderboardsWinter")
		end)

		it("follows the leaderboards' swap to the four board row", function()
			expect(layerFor("Leaderboards", true)).to.equal("CleanACat_Prop_LeaderboardsWideWinter")
		end)

		it("gives the Christmas pieces none", function()
			expect(layerFor("EventBooth", false)).to.equal(nil)
			expect(layerFor("Advent", false)).to.equal(nil)
		end)

		it("stands nothing outside winter or when the game lacks the layer", function()
			expect(WinterLayerRules.stallLayer("CleanACat_Prop_TravelStall", false, has)).to.equal(
				nil
			)
			expect(WinterLayerRules.stallLayer("CleanACat_Prop_GroupStand", true, has)).to.equal(
				nil
			)
		end)

		it("names a layer after its prop", function()
			expect(WinterLayerRules.stallName("TownStall")).to.equal("TownStallWinter")
		end)
	end)

	describe("WinterLayerRules spa fronts", function()
		local SNOW = "CleanACat_Area_SpaFrontWinter_Show_Tier2_Snow_Decor"
		local GLOW = "CleanACat_Area_SpaFrontWinter_Lights_Glow"

		it("shows the awning snow from tier 2 on an open spa", function()
			expect(WinterLayerRules.frontPieceShown(SNOW, true, 1)).to.equal(false)
			expect(WinterLayerRules.frontPieceShown(SNOW, true, 2)).to.equal(true)
			expect(WinterLayerRules.frontPieceShown(SNOW, true, 3)).to.equal(true)
		end)

		it("hides the awning snow on a closed spa", function()
			expect(WinterLayerRules.frontPieceShown(SNOW, false, nil)).to.equal(false)
			expect(WinterLayerRules.frontPieceShown(SNOW, false, 3)).to.equal(false)
		end)

		it("follows the plot's own pieces when the tiers are off", function()
			expect(WinterLayerRules.frontPieceShown(SNOW, true, nil)).to.equal(true)
		end)

		it("always stands the pieces that are not show pieces", function()
			expect(WinterLayerRules.frontPieceShown(GLOW, false, nil)).to.equal(true)
			expect(WinterLayerRules.frontPieceShown(GLOW, true, 1)).to.equal(true)
		end)

		it("keys a front by what it shows", function()
			expect(WinterLayerRules.frontKey(false, 2)).to.equal("closed")
			expect(WinterLayerRules.frontKey(true, nil)).to.equal("all")
			expect(WinterLayerRules.frontKey(true, 2)).to.equal("tier2")
		end)
	end)
end
