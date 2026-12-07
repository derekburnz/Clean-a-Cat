--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

type Save = { coins: number, workers: { [string]: any } }

local function newSave(coins: number): Save
	return { coins = coins, workers = {} }
end

return function()
	describe("WorkerRules", function()
		it("has tuning section 7's prices, times and levels", function()
			expect(WorkerRules.WORKERS.Jo.price).to.equal(150)
			expect(WorkerRules.WORKERS.Sam.price).to.equal(1200)
			expect(WorkerRules.WORKERS.Lou.pass).to.equal(true)
			expect(WorkerRules.washSeconds(1, 1)).to.equal(50)
			expect(WorkerRules.washSeconds(4, 1)).to.equal(150)
			expect(WorkerRules.washSeconds(2, 5)).to.equal(75 * 0.8)
			expect(WorkerRules.LEVEL_COST[5]).to.equal(3000)
		end)

		it("pays a small share of base times dirt, more each level", function()
			local common = CatRules.ROSTER.Common[1]
			expect(WorkerRules.pay(common, 1, 1)).to.equal(3) -- 10 x 0.25 = 2.5, rounded
			expect(WorkerRules.pay(common, 4, 1)).to.equal(5) -- 10 x 2 x 0.25
			expect(WorkerRules.pay(common, 2, 5)).to.equal(5) -- 12.5 x 0.37 = 4.6
			expect(WorkerRules.pay(common, 1, 1) < CatRules.pay(common).coins).to.equal(true)
		end)

		it("prices Jo at 300 only with joPrice on (issue 841)", function()
			local on = function(flag: string): boolean
				return flag == WorkerRules.PRICE_FLAG
			end
			local off = function(_flag: string): boolean
				return false
			end
			expect(WorkerRules.priceOf("Jo")).to.equal(150)
			expect(WorkerRules.priceOf("Jo", off)).to.equal(150)
			expect(WorkerRules.priceOf("Jo", on)).to.equal(300)
			expect(WorkerRules.priceOf("Sam", on)).to.equal(1200)
			expect(WorkerRules.priceOf("Lou", on)).to.equal(nil)
			local save = newSave(200)
			expect(WorkerRules.canHire(save, "Jo", on)).to.equal(false)
			expect(WorkerRules.hire(save, "Jo", 5, on)).to.equal(0)
			expect(save.coins).to.equal(200)
			save.coins = 300
			expect(WorkerRules.hire(save, "Jo", 6, on)).to.equal(300)
			expect(save.coins).to.equal(0)
		end)

		it("hires a coin worker once and never sells the pass worker", function()
			local save = newSave(1000)
			expect(WorkerRules.hire(save, "Jo", 5)).to.equal(150)
			expect(save.coins).to.equal(850)
			expect(save.workers.Jo.mode).to.equal("first")
			expect(save.workers.Jo.level).to.equal(1)
			expect(WorkerRules.hire(save, "Jo", 6)).to.equal(0)
			expect(WorkerRules.hire(save, "Lou", 6)).to.equal(0)
			expect(WorkerRules.hire(save, "Sam", 6)).to.equal(0) -- 850 is short of 1200
			expect(save.coins).to.equal(850)
		end)

		it("hires Lou with his pass, free and once, and nobody else that way", function()
			local save = newSave(10)
			expect(WorkerRules.hirePass(save, "Jo", 5)).to.equal(false)
			expect(WorkerRules.hirePass(save, "Lou", 5)).to.equal(true)
			expect(save.workers.Lou.level).to.equal(1)
			expect(save.coins).to.equal(10)
			save.workers.Lou.level = 3
			expect(WorkerRules.hirePass(save, "Lou", 6)).to.equal(false)
			expect(save.workers.Lou.level).to.equal(3)
		end)

		it("levels a worker up to the top and stops there", function()
			local save = newSave(10_000)
			WorkerRules.hire(save, "Jo", 1)
			for level = 2, WorkerRules.MAX_LEVEL do
				local spent = WorkerRules.levelUp(save, "Jo")
				expect(spent).to.equal(WorkerRules.LEVEL_COST[level])
			end
			expect(save.workers.Jo.level).to.equal(WorkerRules.MAX_LEVEL)
			expect((WorkerRules.levelUp(save, "Jo"))).to.equal(0)
			expect((WorkerRules.levelUp(save, "Sam"))).to.equal(0)
		end)

		it("picks by mode, ties going to the front", function()
			local line: { WorkerRules.Entry } = {
				{ kind = CatRules.ROSTER.Common[1], dirt = 1, left = 0.9 },
				{ kind = CatRules.ROSTER.Rare[1], dirt = 2, left = 0.2 },
				{ kind = CatRules.ROSTER.Common[2], dirt = 4, left = 0.5 },
			}
			expect(WorkerRules.pick("first", line)).to.equal(1)
			expect(WorkerRules.pick(nil, line)).to.equal(1)
			expect(WorkerRules.pick("leaving", line)).to.equal(2)
			expect(WorkerRules.pick("rarest", line)).to.equal(2)
			expect(WorkerRules.pick("dirtiest", line)).to.equal(3)
			expect(WorkerRules.pick("first", {})).to.equal(nil)
			local tied: { WorkerRules.Entry } = {
				{ kind = CatRules.ROSTER.Common[1], dirt = 3, left = 1 },
				{ kind = CatRules.ROSTER.Common[2], dirt = 3, left = 1 },
			}
			expect(WorkerRules.pick("dirtiest", tied)).to.equal(1)
			expect(WorkerRules.pick("leaving", tied)).to.equal(1)
		end)

		it("never takes a customer the player picked to go next", function()
			local line: { WorkerRules.Entry } = {
				{ kind = CatRules.ROSTER.Rare[1], dirt = 4, left = 0.1, reserved = true },
				{ kind = CatRules.ROSTER.Common[1], dirt = 1, left = 0.9 },
			}
			for _, mode in WorkerRules.MODES do
				expect(WorkerRules.pick(mode, line)).to.equal(2)
			end
			expect(WorkerRules.pick("first", { line[1] })).to.equal(nil)
		end)

		it("steps through the modes and refuses a made up one", function()
			expect(WorkerRules.nextMode("first")).to.equal("leaving")
			expect(WorkerRules.nextMode("dirtiest")).to.equal("first")
			expect(WorkerRules.nextMode("nope")).to.equal("leaving")
			expect(WorkerRules.cleanMode("fastest")).to.equal(nil)
			-- a saved level is kept up to the highest any switch allows, and worked at the top the switches allow now
			expect(WorkerRules.cleanLevel(99)).to.equal(WorkerRules.TEN_MAX_LEVEL)
			expect(WorkerRules.levelNow(9, false, false)).to.equal(WorkerRules.MAX_LEVEL)
			expect(WorkerRules.cleanLevel(0 / 0)).to.equal(1)
		end)

		it(
			"keeps the guard rail: three top workers earn less than the player's own washing",
			function()
				-- tuning section 7: a player washing Common level 2 cats at 2 stars makes about 0.49 coins a second
				local playerRate = (10 * 1.25 * 1.1 + 4) / 36
				local common = CatRules.ROSTER.Common[1]
				local workerRate = 3
					* WorkerRules.pay(common, 2, WorkerRules.MAX_LEVEL)
					/ WorkerRules.washSeconds(2, WorkerRules.MAX_LEVEL)
				expect(workerRate < playerRate).to.equal(true)
			end
		)

		-- (switch helperTen, issue 1886)
		it("(helperTen) is off by default and has ten levels", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[WorkerRules.TEN_FLAG]).to.equal(true)
			expect(WorkerRules.maxLevel(false, true)).to.equal(10)
			expect(WorkerRules.maxLevel(true, true)).to.equal(10) -- bigSteps is not used with it
			expect(#WorkerRules.TEN_FASTER).to.equal(10)
			expect(#WorkerRules.TEN_SHARE).to.equal(10)
			expect(WorkerRules.maxLevel(true, false)).to.equal(WorkerRules.BIG_MAX_LEVEL)
			expect(WorkerRules.maxLevel(false, false)).to.equal(WorkerRules.MAX_LEVEL)
		end)

		it("(helperTen) keeps levels 1 to 4 exactly as bigSteps has them", function()
			for level = 1, WorkerRules.BIG_MAX_LEVEL do
				expect(WorkerRules.faster(level, false, true)).to.be.near(
					WorkerRules.faster(level, true, false),
					1e-9
				)
				expect(WorkerRules.share(level, false, true)).to.be.near(
					WorkerRules.share(level, true, false),
					1e-9
				)
				if level > 1 then
					expect(WorkerRules.levelCosts(false, true)[level]).to.equal(
						WorkerRules.levelCosts(true, false)[level]
					)
				end
			end
		end)

		it(
			"(helperTen) never makes a level slower or poorer than the one before, up to Design's top",
			function()
				for level = 2, WorkerRules.TEN_MAX_LEVEL do
					expect(
						WorkerRules.faster(level, false, true)
							> WorkerRules.faster(level - 1, false, true)
					).to.equal(true)
					expect(
						WorkerRules.share(level, false, true)
							> WorkerRules.share(level - 1, false, true)
					).to.equal(true)
					expect(
						WorkerRules.levelCosts(false, true)[level]
							> (WorkerRules.levelCosts(false, true)[level - 1] or 0)
					).to.equal(true)
				end
				expect(WorkerRules.faster(10, false, true)).to.be.near(0.4, 1e-9)
				expect(WorkerRules.share(10, false, true)).to.be.near(0.55, 1e-9)
				local late = 0
				for level = 5, 10 do
					late += WorkerRules.levelCosts(false, true)[level]
				end
				expect(late).to.equal(333000)
			end
		)

		it(
			"(helperTen) keeps a helper's old level 5 and gives away nothing with the switch off",
			function()
				expect(WorkerRules.levelNow(5, false, true)).to.equal(5)
				expect(WorkerRules.levelNow(5, true, true)).to.equal(5)
				-- level 5 with the switch on is better than the old top, never worse
				expect(WorkerRules.faster(5, false, true) >= WorkerRules.faster(5, false, false)).to.equal(
					true
				)
				expect(WorkerRules.share(5, false, true) >= WorkerRules.share(5, false, false)).to.equal(
					true
				)
				-- a level 8 helper after the switch goes off works at the old top, and keeps level 8 in the save
				expect(WorkerRules.levelNow(8, true, false)).to.equal(WorkerRules.BIG_MAX_LEVEL)
				expect(WorkerRules.faster(8, true, false)).to.be.near(0.2, 1e-9)
				expect(WorkerRules.share(8, false, false)).to.be.near(
					WorkerRules.share(5, false, false),
					1e-9
				)
				expect(WorkerRules.levelCost({ level = 8 }, true, false)).to.equal(nil)
				expect(WorkerRules.cleanLevel(8)).to.equal(8)
			end
		)

		it("(helperTen) levels a helper up to 10 and stops there", function()
			local save = newSave(10 ^ 7)
			WorkerRules.hire(save, "Jo", 5)
			local spent = 0
			for _ = 2, 10 do
				local cost = WorkerRules.levelUp(save, "Jo", false, true)
				expect(cost > 0).to.equal(true)
				spent += cost
			end
			expect(save.workers.Jo.level).to.equal(10)
			expect(spent).to.equal(300 + 900 + 2500 + 333000)
			local cost, reason = WorkerRules.levelUp(save, "Jo", false, true)
			expect(cost).to.equal(0)
			expect(type(reason)).to.equal("string")
			expect(save.workers.Jo.level).to.equal(10)
		end)

		it("(helperTen) keeps the guard rail at every level", function()
			-- the same rail as above: three helpers at any level earn less than the player's own washing
			local playerRate = (10 * 1.25 * 1.1 + 4) / 36
			local common = CatRules.ROSTER.Common[1]
			for level = 1, WorkerRules.TEN_MAX_LEVEL do
				local workerRate = 3
					* WorkerRules.pay(common, 2, level, false, true)
					/ WorkerRules.washSeconds(2, level, false, true)
				expect(workerRate < playerRate).to.equal(true)
			end
		end)

		it(
			"shows a pad hire's mode and level at once, and nothing for workers not hired",
			function()
				local save = newSave(1000)
				local function value(list: { any }, name: string): any
					for _, attribute in list do
						if attribute.name == name then
							return attribute.value
						end
					end
					return "missing"
				end
				local before = WorkerRules.shown(save)
				expect(#before).to.equal(2 * #WorkerRules.IDS)
				expect(value(before, "WorkerMode_Jo")).to.equal(nil)
				expect(value(before, "WorkerLevel_Jo")).to.equal(nil)
				WorkerRules.hire(save, "Jo", 5)
				local after = WorkerRules.shown(save)
				expect(value(after, "WorkerMode_Jo")).to.equal(WorkerRules.DEFAULT_MODE)
				expect(value(after, "WorkerLevel_Jo")).to.equal(1)
				expect(value(after, "WorkerMode_Sam")).to.equal(nil)
				expect(value(after, "WorkerLevel_Sam")).to.equal(nil)
			end
		)

		it("ships the pay popup and the HUD tidy behind switches that start off", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			for _, flag in { WorkerRules.POPUP_FLAG, WorkerRules.HUD_TIDY_FLAG } do
				expect(table.find(LiveFlags.KEYS, flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(LiveFlags.resolve(flag, nil)).to.equal(false)
			end
		end)

		it("drops the Give a pet prompt only while the Pets menu is on too (issue 930)", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(table.find(LiveFlags.KEYS, WorkerRules.PET_MENU_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WorkerRules.PET_MENU_FLAG]).to.equal(true)
			local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
			expect(WorkerRules.PETS_WINDOW_FLAG).to.equal(CrateViewRules.PETS_FLAG)
			local function only(...: string): (string) -> boolean
				local set: { [string]: boolean } = {}
				for _, flag in { ... } do
					set[flag] = true
				end
				return function(flag: string): boolean
					return set[flag] == true
				end
			end
			expect(WorkerRules.givePrompt(only())).to.equal(true)
			expect(WorkerRules.givePrompt(only(WorkerRules.PET_MENU_FLAG))).to.equal(true)
			expect(WorkerRules.givePrompt(only(WorkerRules.PETS_WINDOW_FLAG))).to.equal(true)
			expect(
				WorkerRules.givePrompt(
					only(WorkerRules.PET_MENU_FLAG, WorkerRules.PETS_WINDOW_FLAG)
				)
			).to.equal(false)
		end)

		it("tops the first customer's pay up to Jo's price with the Grand opening gift", function()
			local function on(flag: string): boolean
				return flag == WorkerRules.PRICE_FLAG
			end
			expect(WorkerRules.openingGift(16, on)).to.equal(284)
			expect(WorkerRules.openingGift(16, nil)).to.equal(134)
			expect(WorkerRules.openingGift(400, on)).to.equal(0)
			expect(WorkerRules.openingGift(0 / 0, on)).to.equal(0)
		end)
	end)
end
