--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local function reader(values: { [string]: unknown }): (name: string) -> unknown
	return function(name: string): unknown
		return values[name]
	end
end

return function()
	describe("HelperViewRules.rows", function()
		it("has one row per helper in order, none hired on a new save", function()
			local rows = HelperViewRules.rows(reader({}), {})
			expect(#rows).to.equal(#WorkerRules.IDS)
			for index, row in rows do
				expect(row.id).to.equal(WorkerRules.IDS[index])
				expect(row.hired).to.equal(false)
				expect(row.level).to.equal(nil)
				expect(row.nextCost).to.equal(nil)
			end
			expect(rows[1].price).to.equal(WorkerRules.WORKERS.Jo.price)
			expect(HelperViewRules.say(rows[1])).to.equal(
				`Hire at their pad · {WorkerRules.WORKERS.Jo.price} coins`
			)
			expect(rows[3].pass).to.equal(true)
			expect(rows[3].price).to.equal(nil)
			expect(HelperViewRules.say(rows[3])).to.equal("Comes with the Extra Worker pass")
			expect(HelperViewRules.anyHired(reader({}))).to.equal(false)
		end)

		it("shows a hired helper's level, next cost and mode", function()
			local rows = HelperViewRules.rows(
				reader({ WorkerLevel_Jo = 2, WorkerMode_Jo = "rarest", WorkerLevel_Sam = 1 }),
				{ Jo = "Bubbles" }
			)
			local jo = rows[1]
			expect(jo.hired).to.equal(true)
			expect(jo.name).to.equal("Bubbles")
			expect(jo.level).to.equal(2)
			expect(jo.nextCost).to.equal(WorkerRules.LEVEL_COST[3])
			expect(jo.price).to.equal(nil)
			expect(HelperViewRules.modeText(jo)).to.equal("Takes: Rarest first")
			expect(HelperViewRules.levelText(jo)).to.equal(
				`Level up · {WorkerRules.LEVEL_COST[3]}`
			)
			expect(rows[2].mode).to.equal(WorkerRules.DEFAULT_MODE)
			expect(rows[2].name).to.equal("Sam")
			expect(HelperViewRules.anyHired(reader({ WorkerLevel_Lou = 1 }))).to.equal(true)
		end)

		it("has no Level up at the top level and cleans bad values", function()
			local rows = HelperViewRules.rows(
				reader({
					WorkerLevel_Jo = WorkerRules.MAX_LEVEL,
					WorkerLevel_Sam = "9",
					WorkerMode_Sam = "fastest",
				}),
				{ Sam = "" }
			)
			expect(rows[1].nextCost).to.equal(nil)
			expect(HelperViewRules.levelText(rows[1])).to.equal(nil)
			expect(HelperViewRules.say(rows[1])).to.equal(`Level {WorkerRules.MAX_LEVEL}, the top`)
			expect(rows[2].level).to.equal(1)
			expect(rows[2].mode).to.equal(WorkerRules.DEFAULT_MODE)
			expect(rows[2].name).to.equal("Sam")
		end)

		it("gives Jo and Sam a Hire button with menuOnly and the Helpers window on", function()
			local function isOn(flag: string): boolean
				return flag == "menuOnly" or flag == "helpersWindow"
			end
			local rows = HelperViewRules.rows(reader({ WorkerLevel_Jo = 1 }), {}, isOn)
			expect(rows[1].hire).to.equal(false) -- hired
			expect(HelperViewRules.hireText(rows[1])).to.equal(nil)
			expect(rows[2].hire).to.equal(true)
			expect(HelperViewRules.hireText(rows[2])).to.equal(
				`Hire · {WorkerRules.WORKERS.Sam.price}`
			)
			expect(HelperViewRules.say(rows[2])).to.equal("Washes cats for you")
			expect(rows[3].hire).to.equal(false) -- Lou comes with his pass
			local off = HelperViewRules.rows(reader({}), {}, function(flag: string): boolean
				return flag == "menuOnly" -- no Helpers window: the pads stay
			end)
			expect(off[1].hire).to.equal(false)
			expect(HelperViewRules.say(off[1])).to.equal(
				`Hire at their pad · {WorkerRules.WORKERS.Jo.price} coins`
			)
		end)

		it("finds the pet beside a helper, first slot first", function()
			local pets: { HelperViewRules.Pet } = {
				{ id = 1, kind = "Ooze", star = 1, slot = "Jo2" },
				{ id = 2, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 3, kind = "Dragon", star = 1, slot = "Sam2" },
				{ id = 4, kind = "Blaze", star = 1 },
			}
			local jo = HelperViewRules.petOf("Jo", pets)
			expect(jo and jo.kind).to.equal("Angler")
			local sam = HelperViewRules.petOf("Sam", pets)
			expect(sam and sam.kind).to.equal("Dragon")
			expect(HelperViewRules.petOf("Lou", pets)).to.equal(nil)
		end)

		it("shows a second pet only with the pass and both slots filled (helperPetTwo)", function()
			local pets: { HelperViewRules.Pet } = {
				{ id = 1, kind = "Ooze", star = 1, slot = "Jo2" },
				{ id = 2, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 3, kind = "Dragon", star = 1, slot = "Sam2" },
				{ id = 4, kind = "Blaze", star = 1, slot = "Lou1" },
			}
			local jo = HelperViewRules.secondPetOf("Jo", pets, true)
			expect(jo and jo.kind).to.equal("Ooze")
			expect(HelperViewRules.secondPetOf("Jo", pets, false)).to.equal(nil)
			expect(HelperViewRules.secondPetOf("Sam", pets, true)).to.equal(nil)
			expect(HelperViewRules.secondPetOf("Lou", pets, true)).to.equal(nil)
		end)

		it("shows a level still on its way to the server (levelSnappy)", function()
			local function drawn(level: number, pending: { [string]: number })
				local rows = HelperViewRules.rows(
					reader({ WorkerLevel_Jo = level, WorkerLevel_Sam = 1 }),
					{}
				)
				return rows, HelperViewRules.applyPending(rows, pending)
			end
			-- one tap: the next level, its price, and the coins still to be taken
			local pending = { Jo = 2 }
			local rows, spent = drawn(1, pending)
			expect(rows[1].level).to.equal(2)
			expect(rows[1].nextCost).to.equal(WorkerRules.LEVEL_COST[3])
			expect(spent).to.equal(WorkerRules.LEVEL_COST[2])
			expect(rows[2].level).to.equal(1)
			expect(pending.Jo).to.equal(2)
			-- two taps before the first answer, and the answer to the first
			pending = { Jo = 3 }
			rows, spent = drawn(1, pending)
			expect(rows[1].level).to.equal(3)
			expect(spent).to.equal(WorkerRules.LEVEL_COST[2] + WorkerRules.LEVEL_COST[3])
			rows, spent = drawn(2, pending)
			expect(rows[1].level).to.equal(3)
			expect(spent).to.equal(WorkerRules.LEVEL_COST[3])
			-- the server has caught up: nothing pending any more
			rows, spent = drawn(3, pending)
			expect(rows[1].level).to.equal(3)
			expect(spent).to.equal(0)
			expect(pending.Jo).to.equal(nil)
		end)

		it("never shows a pending level past the top or for one not hired (levelSnappy)", function()
			local rows =
				HelperViewRules.rows(reader({ WorkerLevel_Jo = WorkerRules.MAX_LEVEL }), {})
			local pending = { Jo = WorkerRules.MAX_LEVEL + 1, Sam = 2 }
			expect(HelperViewRules.applyPending(rows, pending)).to.equal(0)
			expect(rows[1].level).to.equal(WorkerRules.MAX_LEVEL)
			expect(rows[1].nextCost).to.equal(nil)
			expect(rows[2].level).to.equal(nil)
			expect(pending.Sam).to.equal(nil)
		end)

		it("says what a level gives and what the next adds (helperStats, issue 1248)", function()
			local faster, share = HelperViewRules.stats(1)
			expect(faster).to.equal(0)
			expect(share).to.equal(25)
			faster, share = HelperViewRules.stats(3)
			expect(faster).to.equal(10)
			expect(share).to.equal(31)
			local row = {
				id = "Jo",
				name = "Jo",
				hired = true,
				level = 2,
				pass = false,
				hire = false,
			} :: any
			expect(HelperViewRules.statText(row)).to.equal("Lv 2 · +5% speed, 28% coins")
			expect(HelperViewRules.statText({ hired = true, level = 1 } :: any)).to.equal(
				"Lv 1 · 25% coins"
			)
			expect(HelperViewRules.nextText(row)).to.equal("Next: +10% speed, 31% coins")
			row.level = 5
			expect(HelperViewRules.nextText(row)).to.equal(nil)
			expect(HelperViewRules.statText(row)).to.equal("Lv 5 (top) · +20% speed, 37% coins")
			expect(HelperViewRules.levelNotice("Lou", 3)).to.equal(
				"Lou is level 3! Now +10% speed, 31% coins"
			)
		end)

		it("takes the top level from the bigSteps value it is given, as the rows do", function()
			local row = { hired = true, level = 4 } :: any
			local faster, share = HelperViewRules.stats(4, true)
			expect(HelperViewRules.statText(row, nil, true)).to.equal(
				`Lv 4 (top) · +{faster}% speed, {share}% coins`
			)
			expect(HelperViewRules.nextText(row, nil, true)).to.equal(nil)
			expect(HelperViewRules.statText(row, 3, true)).to.equal("Lv 4 (top)")
			expect(HelperViewRules.statText(row, nil, false)).to.equal(
				"Lv 4 · +15% speed, 34% coins"
			)
			expect(HelperViewRules.nextText(row, nil, false)).to.equal(
				"Next: +20% speed, 37% coins"
			)
		end)

		it("goes to level 10 with helperTen on (issue 1886)", function()
			local function tenOn(_flag: string): boolean
				return true
			end
			local rows = HelperViewRules.rows(
				reader({ WorkerLevel_Jo = 9, WorkerLevel_Sam = 10, WorkerLevel_Lou = 4 }),
				{},
				tenOn
			)
			expect(rows[1].level).to.equal(9)
			expect(rows[1].nextCost).to.equal(150000)
			expect(rows[2].level).to.equal(10)
			expect(rows[2].nextCost).to.equal(nil)
			expect(rows[3].nextCost).to.equal(6000) -- level 4 is not the top any more
			expect(HelperViewRules.say(rows[2], false, true)).to.equal("Level 10, the top")
			expect(HelperViewRules.statText(rows[2], nil, false, true)).to.equal(
				"Lv 10 (top) · +40% speed, 55% coins"
			)
			expect(HelperViewRules.nextText(rows[2], nil, false, true)).to.equal(nil)
			expect(HelperViewRules.statText(rows[1], nil, false, true)).to.equal(
				"Lv 9 · +36% speed, 52% coins"
			)
			expect(HelperViewRules.nextText(rows[1], nil, false, true)).to.equal(
				"Next: +40% speed, 55% coins"
			)
			-- bigSteps given as on changes nothing while helperTen is on
			expect(HelperViewRules.statText(rows[3], nil, true, true)).to.equal(
				"Lv 4 · +20% speed, 37% coins"
			)
			-- and with the switch off a saved level 9 is the old top again
			local function tenOff(_flag: string): boolean
				return false
			end
			rows = HelperViewRules.rows(reader({ WorkerLevel_Jo = 9 }), {}, tenOff)
			expect(rows[1].level).to.equal(WorkerRules.MAX_LEVEL)
			expect(rows[1].nextCost).to.equal(nil)
		end)
	end)
end
