--!strict
-- GoAffordRules (switch goAfford, issue 4295): a goal's arrow waits until the player can pay for its target.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
	local Rules = require(Shared:WaitForChild("GoAffordRules"))
	local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
	local Wallet = require(Shared:WaitForChild("Wallet"))
	local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

	local function on(flag: string): boolean
		return flag == Rules.FLAG
	end
	local function off(_flag: string): boolean
		return false
	end
	local function has(coins: number, more: { [string]: unknown }?): (string) -> unknown
		return function(name: string): unknown
			if name == Wallet.ATTRIBUTE then
				return coins
			end
			return if more then more[name] else nil
		end
	end
	local function short(_kind: string, _id: string): boolean
		return true
	end
	local function canPay(_kind: string, _id: string): boolean
		return false
	end

	describe("GoAffordRules.waits", function()
		it("waits on the Cat Hotel's row until it can be paid", function()
			local hotel = GuideViewRules.target("hotel")
			expect(hotel).to.be.ok()
			expect(Rules.waits(hotel, has(707), short, on)).to.equal(true)
			expect(Rules.waits(hotel, has(707), canPay, on)).to.equal(false)
		end)
		it("asks about the goal's own row", function()
			local asked = ""
			Rules.waits(GuideViewRules.target("sponge2"), has(0), function(kind, id)
				asked = `{kind} {id}`
				return true
			end, on)
			expect(asked).to.equal("tool BubbleSoap")
		end)
		it("waits on Hire and Level up until they can be paid", function()
			local price = WorkerRules.priceOf("Jo", on) :: number
			local hire = GuideViewRules.target("hireJo")
			expect(Rules.waits(hire, has(price - 1), canPay, on)).to.equal(true)
			expect(Rules.waits(hire, has(price), canPay, on)).to.equal(false)
			local cost = WorkerRules.levelCost({ level = 1 }, false, false) :: number
			local level = GuideViewRules.target("joLevel2")
			local hired = { WorkerLevel_Jo = 1 }
			expect(Rules.waits(level, has(cost - 1, hired), canPay, on)).to.equal(true)
			expect(Rules.waits(level, has(cost, hired), canPay, on)).to.equal(false)
		end)
		it("waits on the Supplies row until a pack can be paid", function()
			local supply = GuideViewRules.target(ShampooGoalRules.STEP)
			local price = ShampooGoalRules.price(on)
			expect(Rules.waits(supply, has(price - 1), canPay, on)).to.equal(true)
			expect(Rules.waits(supply, has(price), canPay, on)).to.equal(false)
		end)
		it("never waits on a goal with no price, with no target or with the switch off", function()
			expect(Rules.waits(GuideViewRules.target("petJo"), has(0), short, on)).to.equal(false)
			expect(Rules.waits(nil, has(0), short, on)).to.equal(false)
			expect(Rules.waits(GuideViewRules.target("hotel"), has(0), short, off)).to.equal(false)
		end)
	end)
end
