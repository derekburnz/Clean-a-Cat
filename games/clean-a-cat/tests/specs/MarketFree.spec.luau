--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalVarietyRules = require(Shared:WaitForChild("GoalVarietyRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

	local NEEDS = {
		TownStallRules.FREE_FLAG,
		TownStallRules.FLAG,
		TownStallRules.STOCK_FLAG,
		SupplyRules.FLAG,
	}

	local function all(key: string): boolean
		return key ~= "shampooEarly" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function without(off: string): (string) -> boolean
		return function(key: string): boolean
			return key ~= off and all(key)
		end
	end

	local function marketAt(): number
		for index, step in GuideRules.VARIETY do
			if step.id == GoalVarietyRules.MARKET_STEP then
				return GuideRules.VARIETY_BASE + index
			end
		end
		error("the Market goal is not on VARIETY")
	end

	local function owned(goalMore: any): any
		return {
			workers = {},
			tools = {},
			stations = {},
			builds = {},
			pets = {},
			indexClaims = {},
			goalMore = goalMore,
		}
	end

	describe("the Market's free first item (marketFree, issue 4172)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.FREE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.FREE_FLAG]).to.equal(true)
		end)

		it("is in the game only with the stock Market and the kits", function()
			expect(TownStallRules.freeOn(all)).to.equal(true)
			for _, flag in NEEDS do
				expect(TownStallRules.freeOn(without(flag))).to.equal(false)
			end
		end)

		it("is a real kit at no coins, nothing random, one for a player", function()
			local offer = TownStallRules.freeOffer()
			expect(offer.slot).to.equal(TownStallRules.FREE_SLOT)
			expect(offer.price).to.equal(0)
			expect(offer.left).to.equal(1)
			expect(TownStallRules.isRandom(offer)).to.equal(false)
			expect(TownStallRules.bundle(offer.id)).to.be.ok()
			expect(table.find(TownStallRules.STOCK_SLOTS, offer.slot)).to.equal(nil)
			expect(table.find(TownStallRules.SLOTS, offer.slot)).to.equal(nil)
		end)

		it("reaches the client as a free card and nothing else may claim to be free", function()
			local stock = TownStallRules.cleanStock({
				window = 5,
				nextAt = 10,
				stock = true,
				items = {
					{
						slot = "free",
						id = "WashKit",
						price = 0,
						open = true,
						kind = "supply",
						left = 1,
						free = true,
					},
					{
						slot = "s4",
						id = "SpaKit",
						price = 1500,
						open = true,
						kind = "supply",
						left = 2,
						free = true,
					},
					{ slot = "gift", id = "WashKit", price = 0, open = true, free = true },
				},
			})
			expect(#stock.items).to.equal(2)
			expect(stock.items[1].slot).to.equal("free")
			expect(stock.items[1].free).to.equal(true)
			expect(stock.items[2].free).to.equal(nil)
		end)

		it("keeps the taken mark out of goalMore, where an old server would drop it", function()
			local kept: any = GoalVarietyRules.clean({ free = true, stands = { Stall = true } })
			expect(kept.free).to.equal(nil)
		end)

		it("ends the Market goal by the take, not by arriving, only with the switch on", function()
			local visited = { stands = { Stall = true } }
			local off = without(TownStallRules.FREE_FLAG)
			expect(GoalVarietyRules.state(visited, off).visitStall).to.equal(true)
			expect(GoalVarietyRules.state(visited, all).visitStall).to.equal(false)
			expect(GoalVarietyRules.state(visited, all, true).visitStall).to.equal(true)
			-- junk is not a take, and a mark inside goalMore is not read
			expect(GoalVarietyRules.state(visited, all, 1).visitStall).to.equal(false)
			expect(GoalVarietyRules.state({ free = true }, all).visitStall).to.equal(false)
			-- taken before ever standing at the goal: done as well
			expect(GoalVarietyRules.state(nil, all, true).visitStall).to.equal(true)
			-- the other stands are untouched
			expect(GoalVarietyRules.state({ stands = { Board = true } }, all, true).visitBoard).to.equal(
				true
			)
		end)

		it("survives an old server marking a stand after the take", function()
			-- what GoalVarietyService.mark does on any build: goalMore rewritten through clean
			local save: any = { marketFree = true, goalMore = { stands = { Stall = true } } }
			local more: any = GoalVarietyRules.clean(save.goalMore)
			more.stands.Board = true
			save.goalMore = more
			expect(save.marketFree).to.equal(true)
			expect(GoalVarietyRules.state(save.goalMore, all, save.marketFree).visitStall).to.equal(
				true
			)
		end)

		it("words the goal in place: same id, pay, picture and place", function()
			local at = marketAt()
			local usual =
				GuideRules.stepNow(at, without(TownStallRules.FREE_FLAG)) :: GuideRules.Step
			local free = GuideRules.stepNow(at, all) :: GuideRules.Step
			expect(usual.text).to.equal("Visit the Market")
			expect(free.text).to.equal("Get a free Market item")
			expect(free.id).to.equal(usual.id)
			expect(free.coins).to.equal(usual.coins)
			expect(free.picture).to.equal(usual.picture)
			expect(free.counts).to.equal(nil)
			-- no other step is reworded
			for index in GuideRules.VARIETY do
				local place = GuideRules.VARIETY_BASE + index
				if place ~= at then
					local a = GuideRules.stepNow(place, all) :: GuideRules.Step
					local b =
						GuideRules.stepNow(place, without(TownStallRules.FREE_FLAG)) :: GuideRules.Step
					expect(a.text).to.equal(b.text)
				end
			end
		end)

		it("pays the goal once the item is taken", function()
			local at = marketAt()
			local waiting = { at = at, count = 0 }
			local visited = owned({ stands = { Stall = true } })
			local state = GuideRules.state(visited)
			state.visitStall =
				GoalVarietyRules.state(visited.goalMore, all, visited.marketFree).visitStall
			expect(#GuideRules.settle(waiting, state, all, false)).to.equal(0)
			expect(waiting.at).to.equal(at)
			visited.marketFree = true
			state.visitStall =
				GoalVarietyRules.state(visited.goalMore, all, visited.marketFree).visitStall
			local done = GuideRules.settle(waiting, state, all, false)
			expect(done[1].id).to.equal(GoalVarietyRules.MARKET_STEP)
			expect(done[1].coins).to.equal(30)
		end)
	end)
end
