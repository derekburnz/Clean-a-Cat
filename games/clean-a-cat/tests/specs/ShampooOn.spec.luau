--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PickToolRules = require(Shared:WaitForChild("PickToolRules")) :: any
	local ShampooOnRules = require(Shared:WaitForChild("ShampooOnRules")) :: any
	local WashDraft = require(Shared:WaitForChild("WashDraft")) :: any
	local WashToolRules = require(Shared:WaitForChild("WashToolRules")) :: any

	local function on(_: string): boolean
		return true
	end
	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	describe("shampooOn (issue 5159)", function()
		it("shows only while Bubble Shampoo is ready and the switches are on", function()
			local shows = ShampooOnRules.shows
			expect(shows("BubbleShampoo", on)).to.equal(true)
			expect(shows("BubbleShampoo,SpeedySoap", on)).to.equal(true)
			expect(shows("SpeedySoap", on)).to.equal(false)
			expect(shows("", on)).to.equal(false)
			expect(shows(nil, on)).to.equal(false)
			expect(shows("BubbleShampoo", without("shampooOn"))).to.equal(false)
			expect(shows("BubbleShampoo", without("spaSupplies"))).to.equal(false)
			expect(shows("BubbleShampoo", without("supplyStack"))).to.equal(true)
		end)

		it("puts the mint tub in the hand for Foam up alone, once it is in the game", function()
			local function tool(step: string?, has: any, shampoo: boolean): string?
				return WashToolRules.stepTool("clean", step, on, on, has, shampoo)
			end
			expect(tool("smell", on, true)).to.equal(ShampooOnRules.TOOL)
			expect(tool("smell", on, false)).to.equal(WashToolRules.SOAP_BAR)
			expect(tool("smell", without(ShampooOnRules.TOOL), true)).to.equal(
				WashToolRules.SOAP_BAR
			)
			expect(tool("rinse", on, true)).to.equal(tool("rinse", on, false))
			expect(tool(nil, on, true)).to.equal(tool(nil, on, false))
		end)

		it("shows the tub's picture for the step", function()
			expect(WashDraft.bathIcon(on, true)).to.equal("SupplyShampoo")
			expect(WashDraft.bathIcon(on)).to.equal(WashDraft.FOAM_ICON)
			expect(PickToolRules.icon("lather", on, true)).to.equal("SupplyShampoo")
			expect(PickToolRules.icon("lather", on)).to.equal(PickToolRules.FOAM_ICON)
			expect(PickToolRules.icon("rinse", on, true)).to.equal(PickToolRules.ICON.rinse)
		end)
	end)
end
