--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DoneCloseRules = require(Shared:WaitForChild("DoneCloseRules")) :: any
	local GoAffordRules = require(Shared:WaitForChild("GoAffordRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local QuestArrowRules = require(Shared:WaitForChild("QuestArrowRules")) :: any
	local ShampooFirstRules = require(Shared:WaitForChild("ShampooFirstRules")) :: any
	local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules")) :: any
	local SupplyRules = require(Shared:WaitForChild("SupplyRules")) :: any

	-- what dev runs: every goal switch on, guideSmall aside
	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG and flag ~= "questTen" -- (questTen) the older lists
	end
	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off and on(flag)
		end
	end
	local before = without("shampooFirst")

	local function placeOf(id: string, isOn: (string) -> boolean): number
		for index = 1, #GuideRules.VARIETY do
			local at = GuideRules.VARIETY_BASE + index
			if GuideRules.stepNow(at, isOn).id == id then
				return at
			end
		end
		error(`no goal {id}`)
	end
	local BUY, USE = placeOf("shampooBuy", on), placeOf("shampoo1", on)

	local function reader(coins: number, first: boolean?, held: string?): (string) -> any
		return function(name: string): any
			return ({
				Coins = coins,
				Supplies = held,
				SupplyFirst = first,
				GuideAt = BUY,
			} :: any)[name]
		end
	end

	describe("shampooFirst (issue 4700)", function()
		it("is the first pack's price until the quest or the save says one was bought", function()
			local function due(at: number?, count: number?, mark: any, isOn: any?): boolean
				local guide = if at then { at = at, count = count or 0 } else nil
				return ShampooFirstRules.due({ guide = guide, shampooFirst = mark }, isOn or on)
			end
			expect(due(nil, nil, nil)).to.equal(true) -- a new save
			expect(due(BUY - 2, 0, nil)).to.equal(true)
			expect(due(BUY, 0, nil)).to.equal(true)
			expect(due(BUY, 0, true)).to.equal(false) -- bought
			expect(due(BUY, 1, nil)).to.equal(false) -- bought on a server from before this
			expect(due(USE, 0, nil)).to.equal(false)
			expect(due(USE + 9, 0, nil)).to.equal(false)
			expect(due(BUY, 0, nil, before)).to.equal(false)
			expect(due(BUY, 0, nil, without("spaSupplies"))).to.equal(false)
			-- without shampooEarly the one shampoo goal is where the first pack is bought
			local late = without("shampooEarly")
			local at = placeOf("shampoo1", late)
			expect(due(at, 0, nil, late)).to.equal(true)
			expect(due(at + 1, 0, nil, late)).to.equal(false)
		end)

		it("costs 10 coins, or what a poorer player has", function()
			expect(SupplyRules.firstPrice(5000)).to.equal(10)
			expect(SupplyRules.firstPrice(10)).to.equal(10)
			expect(SupplyRules.firstPrice(4.5)).to.equal(4)
			expect(SupplyRules.firstPrice(0)).to.equal(0)
			expect(SupplyRules.firstPrice(-3)).to.equal(0)
			expect(SupplyRules.firstPrice(0 / 0)).to.equal(10)
			local save = { coins = 12, supplies = {}, supplyReady = "" } :: any
			expect(SupplyRules.canBuy(save, "BubbleShampoo", true)).to.equal(false)
			expect(SupplyRules.buy(save, "BubbleShampoo", true, 10)).to.equal(10)
			expect(save.coins).to.equal(2)
			expect(save.supplies.BubbleShampoo).to.equal(10)
			expect(SupplyRules.buy(save, "BubbleShampoo", true, 10)).to.equal(0)
		end)

		it("a pack bought before the quest counts for it", function()
			local early = ShampooFirstRules.boughtEarly
			expect(early({ shampooFirst = true }, { at = BUY, count = 0 }, on)).to.equal(true)
			expect(early({ shampooFirst = true }, { at = USE, count = 0 }, on)).to.equal(false)
			expect(early({}, { at = BUY, count = 0 }, on)).to.equal(false)
			expect(early({ shampooFirst = true }, { at = BUY, count = 0 }, before)).to.equal(false)
		end)

		it("Go never leads to a cat for want of coins", function()
			local function toCat(id: string, get: any, isOn: any): boolean
				return ShampooGoalRules.toCat(ShampooGoalRules.stageFor(id, get, isOn), isOn)
			end
			for _, coins in { 0, 4, 10, 5000 } do
				local get = reader(coins, true)
				expect(ShampooGoalRules.stageFor("shampooBuy", get, on)).to.equal("buy")
				expect(toCat("shampooBuy", get, on)).to.equal(false)
				expect(QuestArrowRules.goMayPoint(get, on)).to.equal(false)
				-- and its arrow never waits for coins
				local function short(): boolean
					return false
				end
				expect(GoAffordRules.waits("shampooBuy", get, short, on)).to.equal(false)
			end
			-- the next quest with none held: the full price again, still the Supplies tab
			expect(ShampooGoalRules.stageFor("shampoo1", reader(40), on)).to.equal("earn")
			expect(toCat("shampoo1", reader(40), on)).to.equal(false)
			-- as Derek saw it before
			expect(toCat("shampooBuy", reader(40), before)).to.equal(true)
			expect(QuestArrowRules.goMayPoint(reader(40), before)).to.equal(true)
		end)

		it("the buy never closes the Supplies tab", function()
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", on)).to.equal(nil)
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", before)).to.equal("Supplies")
			expect(DoneCloseRules.closes("sponge2", "secondTub", on)).to.equal("Build")
		end)
	end)
end
