--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local QuestArrowRules = require(Shared:WaitForChild("QuestArrowRules")) :: any
	local SupplyRules = require(Shared:WaitForChild("SupplyRules")) :: any
	local Wallet = require(Shared:WaitForChild("Wallet")) :: any

	-- live's guide switches; `without` turns one off
	local function switches(without: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= without and flag ~= GuideRules.SMALL_FLAG and flag ~= "questTen"
		end
	end
	local on = switches(nil)

	-- the place of quest `id` on the list live is on
	local function placeOf(id: string): number
		local list, base = GuideRules.listNow(GuideRules.baseFor(on) + 1, on)
		for index = 1, #list do
			if GuideRules.stepNow(base + index, on).id == id then
				return base + index
			end
		end
		error(`no quest {id} on the list`)
	end

	local function player(id: string, more: { [string]: any }?): (string) -> unknown
		local attributes: { [string]: any } = { [GuideRules.AT_ATTRIBUTE] = placeOf(id) }
		for name, value in more or {} do
			attributes[name] = value
		end
		return function(name: string): unknown
			return attributes[name]
		end
	end

	describe("QuestArrowRules (questArrow, issue 4584)", function()
		it(
			"keeps every cat arrow away on the hire and play gift quests (Derek's report)",
			function()
				for _, id in { "hireJo", "playGift", "secondTub", "checkin", "petJo", "indexClaim" } do
					expect(QuestArrowRules.wantsCat(player(id), on)).to.equal(false)
					expect(QuestArrowRules.goMayPoint(player(id), on)).to.equal(false)
				end
			end
		)

		it("shows them on the first cats and on every later wash quest", function()
			for _, id in { "wash1", "wash20" } do
				expect(QuestArrowRules.wantsCat(player(id), on)).to.equal(true)
				expect(QuestArrowRules.goMayPoint(player(id), on)).to.equal(true)
			end
		end)

		it("takes them away while a done wash quest waits for Claim", function()
			local done = player("wash1", { [GuideRules.READY_ATTRIBUTE] = true })
			expect(QuestArrowRules.wantsCat(done, on)).to.equal(false)
			expect(QuestArrowRules.goMayPoint(done, on)).to.equal(false)
		end)

		it("leaves the opening alone, before there is a quest", function()
			local function none(_name: string): unknown
				return nil
			end
			expect(QuestArrowRules.wantsCat(none, on)).to.equal(true)
		end)

		it("shows none once the fixed quests are over (goalEnd)", function()
			local list, base = GuideRules.listNow(GuideRules.baseFor(on) + 1, on)
			local function past(name: string): unknown
				return if name == GuideRules.AT_ATTRIBUTE then base + #list + 1 else nil
			end
			expect(QuestArrowRules.wantsCat(past, on)).to.equal(false)
		end)

		it("with too few coins for the shampoo, only the player's own Go leads to a cat", function()
			local poor = player("shampooBuy", { [Wallet.ATTRIBUTE] = 0 })
			local before = switches("shampooFirst") -- (issue 4700) with it no arrow at a cat: ShampooFirst.spec
			expect(QuestArrowRules.wantsCat(poor, before)).to.equal(false)
			expect(QuestArrowRules.goMayPoint(poor, before)).to.equal(true)
			expect(QuestArrowRules.goMayPoint(poor, on)).to.equal(false)
			local rich = player("shampooBuy", { [Wallet.ATTRIBUTE] = 1e6 })
			expect(QuestArrowRules.goMayPoint(rich, on)).to.equal(false)
		end)

		it("follows the quest, its Claim and the ready shampoo", function()
			for _, name in
				{
					GuideRules.AT_ATTRIBUTE,
					GuideRules.READY_ATTRIBUTE,
					SupplyRules.READY_ATTRIBUTE,
				}
			do
				expect(table.find(QuestArrowRules.ATTRIBUTES, name) ~= nil).to.equal(true)
			end
		end)

		it("changes nothing with the switch off", function()
			local off = switches(QuestArrowRules.FLAG)
			expect(QuestArrowRules.wantsCat(player("playGift"), off)).to.equal(true)
			expect(QuestArrowRules.goMayPoint(player("playGift"), off)).to.equal(true)
		end)
	end)
end
