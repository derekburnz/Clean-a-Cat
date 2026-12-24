--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

-- one pet kind of each rarity, from the crate tables
local KINDS: { [string]: string } = {
	Common = "Clover",
	Uncommon = "Ooze",
	Rare = "Angler",
	Epic = "Dragon",
	Legendary = "Blaze",
}

local function pet(id: number, rarity: string, slot: string?): CrateRules.Pet
	return { id = id, kind = KINDS[rarity], star = 1, slot = slot }
end

return function()
	local easy = ExpeditionRules.get("easy") :: ExpeditionRules.Expedition
	local medium = ExpeditionRules.get("medium") :: ExpeditionRules.Expedition
	local hard = ExpeditionRules.get("hard") :: ExpeditionRules.Expedition
	local empty = ExpeditionRules.clean(nil)

	describe("ExpeditionRules", function()
		it("ships behind a switch that starts off, with its remotes listed", function()
			expect(table.find(LiveFlags.KEYS, ExpeditionRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ExpeditionRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, ExpeditionRules.START_REMOTE)).to.be.ok()
			expect(table.find(Remotes.ClientToServer, ExpeditionRules.COLLECT_REMOTE)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, ExpeditionRules.STATE_EVENT)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, ExpeditionRules.PAID_EVENT)).to.be.ok()
		end)

		it("needs the hotel and the back door", function()
			local function flags(...: string): (string) -> boolean
				local set = { ... }
				return function(flag: string): boolean
					return table.find(set, flag) ~= nil
				end
			end
			expect(ExpeditionRules.on(flags("hotelExpeditions"))).to.equal(false)
			expect(ExpeditionRules.on(flags("hotelExpeditions", "catHotel"))).to.equal(false)
			expect(ExpeditionRules.on(flags("hotelExpeditions", "catHotel", "expansionDoor"))).to.equal(
				true
			)
		end)

		it("keeps every odds list at 100 percent and the times and needs rising", function()
			local lastMinutes, lastNeed = 0, 0
			for _, entry in ExpeditionRules.LIST do
				local sum = 0
				for _, percent in entry.odds do
					sum += percent
				end
				expect(sum).to.equal(100)
				expect(entry.minutes > lastMinutes).to.equal(true)
				expect(entry.need > lastNeed).to.equal(true)
				lastMinutes, lastNeed = entry.minutes, entry.need
			end
		end)

		it(
			"makes four Legendary pets enough for Extreme and nothing needs more than 4 pets",
			function()
				local extreme = ExpeditionRules.get("extreme") :: ExpeditionRules.Expedition
				expect(4 * ExpeditionRules.POINTS.Legendary >= extreme.need).to.equal(true)
			end
		)

		it("works out chance from rarity points, capped at 100", function()
			expect(ExpeditionRules.chance(easy, { pet(1, "Common") })).to.equal(25)
			expect(
				ExpeditionRules.chance(
					easy,
					{ pet(1, "Common"), pet(2, "Uncommon"), pet(3, "Common") }
				)
			).to.equal(100)
			expect(ExpeditionRules.chance(easy, { pet(1, "Legendary") })).to.equal(100)
		end)

		it("needs a Rare for Hard and refuses a crew without one", function()
			expect(
				ExpeditionRules.meetsRequirement(hard, { pet(1, "Uncommon"), pet(2, "Uncommon") })
			).to.equal(false)
			expect(ExpeditionRules.meetsRequirement(hard, { pet(1, "Epic") })).to.equal(true)
		end)

		it("opens the next expedition after three wins of the one before", function()
			expect(ExpeditionRules.unlocked(empty, "easy")).to.equal(true)
			expect(ExpeditionRules.unlocked(empty, "medium")).to.equal(false)
			local state = ExpeditionRules.clean({ wins = { easy = 3 } })
			expect(ExpeditionRules.unlocked(state, "medium")).to.equal(true)
			expect(ExpeditionRules.unlocked(state, "hard")).to.equal(false)
			expect(ExpeditionRules.unlocked(state, "nope")).to.equal(false)
		end)

		it("never offers a pet that is equipped, away or of an unknown kind", function()
			local state = ExpeditionRules.clean({
				crews = { ["1"] = { key = "easy", pets = { 3 }, startAt = 0, endsAt = 10 } },
			})
			local pets = {
				pet(1, "Common"),
				pet(2, "Rare", "player"),
				pet(3, "Epic"),
				{ id = 4, kind = "NoSuchPet", star = 1 } :: CrateRules.Pet,
				pet(5, "Common"),
			}
			local spare = ExpeditionRules.spare(pets, state, { [5] = true })
			expect(#spare).to.equal(1)
			expect(spare[1].id).to.equal(1)
		end)

		it("refuses a start with an equipped pet, a repeat, too many or no pets", function()
			local pets = {
				pet(1, "Common"),
				pet(2, "Common", "player"),
				pet(3, "Common"),
				pet(4, "Common"),
				pet(5, "Common"),
				pet(6, "Common"),
			}
			local ok = ExpeditionRules.canStart(empty, easy, { 1, 3 }, pets)
			expect(ok).to.equal(true)
			expect((ExpeditionRules.canStart(empty, easy, { 2 }, pets))).to.equal(false)
			expect((ExpeditionRules.canStart(empty, easy, { 1, 1 }, pets))).to.equal(false)
			expect((ExpeditionRules.canStart(empty, easy, { 1, 3, 4, 5, 6 }, pets))).to.equal(false)
			expect((ExpeditionRules.canStart(empty, easy, {}, pets))).to.equal(false)
			expect((ExpeditionRules.canStart(empty, easy, { 99 }, pets))).to.equal(false)
			expect((ExpeditionRules.canStart(empty, medium, { 1 }, pets))).to.equal(false) -- locked
		end)

		it("holds two crews at most", function()
			local state = ExpeditionRules.clean({
				crews = {
					["1"] = { key = "easy", pets = { 7 }, startAt = 0, endsAt = 10 },
					["2"] = { key = "easy", pets = { 8 }, startAt = 0, endsAt = 10 },
				},
			})
			expect((ExpeditionRules.canStart(state, easy, { 1 }, { pet(1, "Common") }))).to.equal(
				false
			)
			expect(ExpeditionRules.freeSlot(state)).to.equal(nil)
			expect(ExpeditionRules.freeSlot(empty)).to.equal("1")
		end)

		it("reads a messy save down to what is known", function()
			local state = ExpeditionRules.clean({
				wins = { easy = 2, bogus = 5, hard = -1 },
				crews = {
					["1"] = {
						key = "easy",
						pets = { 1, 1, 2, "x", 3, 4, 5 },
						startAt = 1,
						endsAt = 2,
					},
					["2"] = { key = "bogus", pets = { 9 }, startAt = 1, endsAt = 2 },
					["3"] = { key = "easy", pets = { 10 }, startAt = 1, endsAt = 2 },
				},
			})
			expect(state.wins.easy).to.equal(2)
			expect(state.wins.bogus).to.equal(nil)
			expect(state.wins.hard).to.equal(nil)
			expect(#state.crews["1"].pets).to.equal(4)
			expect(state.crews["2"]).to.equal(nil)
			expect(state.crews["3"]).to.equal(nil)
		end)

		it("auto fills the lowest crew that reaches 100 percent", function()
			local spare = {
				pet(1, "Legendary"),
				pet(2, "Rare"),
				pet(3, "Rare"),
				pet(4, "Common"),
				pet(5, "Uncommon"),
			}
			-- Medium needs 10: Rare + Rare + Uncommon (10) is the lowest total, not a Legendary (12)
			local crew = ExpeditionRules.autoFill(spare, medium)
			expect(ExpeditionRules.power(crew)).to.equal(10)
			expect(#crew).to.equal(3)
			-- Hard needs a Rare and 20: no 4 pet crew here reaches 20 except with the Legendary: 12 + 4 + 4
			-- is 20 exactly with three pets
			local hardCrew = ExpeditionRules.autoFill(spare, hard)
			expect(ExpeditionRules.chance(hard, hardCrew)).to.equal(100)
			expect(ExpeditionRules.meetsRequirement(hard, hardCrew)).to.equal(true)
		end)

		it(
			"fills the strongest crew when 100 percent is out of reach, and nothing without pets",
			function()
				local spare = { pet(1, "Common"), pet(2, "Common"), pet(3, "Rare") }
				local crew = ExpeditionRules.autoFill(spare, hard)
				expect(#crew).to.equal(3)
				expect(ExpeditionRules.chance(hard, crew)).to.equal(30)
				expect(#ExpeditionRules.autoFill({}, easy)).to.equal(0)
				-- Hard with no Rare in the spare pets: nothing can go
				expect(#ExpeditionRules.autoFill({ pet(1, "Common") }, hard)).to.equal(0)
			end
		)

		it("rolls the reward from the shown odds and success from the chance", function()
			expect(ExpeditionRules.rollReward(easy, 0)).to.equal("none")
			expect(ExpeditionRules.rollReward(easy, 0.69)).to.equal("none")
			expect(ExpeditionRules.rollReward(easy, 0.71)).to.equal("supply")
			expect(ExpeditionRules.rollReward(hard, 0.99)).to.equal("goodCrate")
			expect(#ExpeditionRules.oddsRows(easy)).to.equal(2)
			expect(ExpeditionRules.succeeds(100, 0.9999)).to.equal(true)
			expect(ExpeditionRules.succeeds(0, 0)).to.equal(false)
			expect(ExpeditionRules.succeeds(50, 0.49)).to.equal(true)
			expect(ExpeditionRules.succeeds(50, 0.5)).to.equal(false)
		end)

		it("pays a quarter of the coins for a missed run", function()
			expect(ExpeditionRules.pay(easy, true)).to.equal(150)
			expect(ExpeditionRules.pay(easy, false)).to.equal(37)
		end)

		it(
			"pays a crate for a bow roll when no bow is left or bows are off (issue 3572)",
			function()
				expect(ExpeditionRules.bowOrCrate("Silk", true)).to.equal("bow")
				expect(ExpeditionRules.bowOrCrate(nil, true)).to.equal("crate")
				expect(ExpeditionRules.bowOrCrate("Silk", false)).to.equal("crate")
			end
		)

		it("makes the first expedition sure until the first win (firstSure, issue 4234)", function()
			local fresh: ExpeditionRules.State = { wins = {}, crews = {} }
			expect(ExpeditionRules.sureNext(fresh, easy, true)).to.equal(true)
			expect(ExpeditionRules.sureNext(fresh, easy, false)).to.equal(false) -- the switch off
			expect(ExpeditionRules.sureNext(fresh, hard, true)).to.equal(false) -- only the first expedition
			expect(ExpeditionRules.sureNext({ wins = { easy = 0 }, crews = {} }, easy, true)).to.equal(
				true
			)
			expect(ExpeditionRules.sureNext({ wins = { easy = 1 }, crews = {} }, easy, true)).to.equal(
				false
			)
			expect(ExpeditionRules.sureNext({ wins = { hard = 2 }, crews = {} }, easy, true)).to.equal(
				false
			)
			-- one sure crew at a time: with one out, the next rolls as usual; a plain crew out changes nothing
			local out: ExpeditionRules.Crew =
				{ key = "easy", pets = { 1 }, startAt = 0, endsAt = 600 }
			expect(ExpeditionRules.sureNext({ wins = {}, crews = { ["1"] = out } }, easy, true)).to.equal(
				true
			)
			local marked: ExpeditionRules.Crew =
				{ key = "easy", pets = { 1 }, startAt = 0, endsAt = 600, sure = true }
			expect(ExpeditionRules.sureNext({ wins = {}, crews = { ["1"] = marked } }, easy, true)).to.equal(
				false
			)
		end)

		it("shows a sure crew at 100 with one pet, and nothing for an empty one", function()
			local one: { CrateRules.Pet } = { { id = 1, kind = "Clover", star = 1 } } -- a Common pet: 25 percent
			expect(ExpeditionRules.chance(easy, one)).to.equal(25)
			expect(ExpeditionRules.chanceFor(easy, one, true)).to.equal(100)
			expect(ExpeditionRules.chanceFor(easy, one, false)).to.equal(25)
			expect(ExpeditionRules.chanceFor(easy, one)).to.equal(25)
			expect(ExpeditionRules.chanceFor(easy, {}, true)).to.equal(0)
		end)

		it("auto fills a sure crew with the one lowest pet", function()
			local spare: { CrateRules.Pet } = {
				{ id = 7, kind = "Dragon", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 2, kind = "Clover", star = 1 },
			}
			local crew = ExpeditionRules.autoFill(spare, easy, true)
			expect(#crew).to.equal(1)
			expect(crew[1].id).to.equal(2)
			expect(#ExpeditionRules.autoFill({}, easy, true)).to.equal(0)
		end)

		it("keeps a crew's sure mark through a save read, and only a true one", function()
			local read = ExpeditionRules.clean({
				crews = {
					["1"] = { key = "easy", pets = { 1 }, startAt = 0, endsAt = 600, sure = true },
					["2"] = { key = "easy", pets = { 2 }, startAt = 0, endsAt = 600, sure = "yes" },
				},
			})
			expect(read.crews["1"].sure).to.equal(true)
			expect(read.crews["2"].sure).to.equal(nil)
		end)

		-- (issue 4257) What a server from before firstSure does each time it reads the save: its clean rebuilds every
		-- crew from the keys it knows, so `sure` is gone, and it writes that table back. It touches no top level key
		-- it does not know.
		local function oldServerRead(save: any)
			local crews = {}
			for slot, crew in save.expeditions.crews do
				crews[slot] = {
					key = crew.key,
					pets = crew.pets,
					startAt = crew.startAt,
					endsAt = crew.endsAt,
				}
			end
			save.expeditions = { wins = save.expeditions.wins, crews = crews }
		end
		-- What this build's server does at every read (ExpeditionService.stateOf).
		local function newServerRead(save: any): ExpeditionRules.State
			local state = ExpeditionRules.clean(save.expeditions)
			save.expeditions = state
			save.expeditionSure = ExpeditionRules.readSure(state, save.expeditionSure)
			return state
		end

		it("keeps the sure mark through an older server's save read (issue 4257)", function()
			-- as ExpeditionService.onStart leaves the save: the mark on the crew and at the top level
			local save: any = {
				expeditions = {
					wins = {},
					crews = {
						["1"] = { key = "hard", pets = { 1 }, startAt = 40, endsAt = 900 },
						["2"] = {
							key = "easy",
							pets = { 2 },
							startAt = 50,
							endsAt = 650,
							sure = true,
						},
					},
				},
				expeditionSure = { slot = "2", startAt = 50 },
			}
			oldServerRead(save)
			expect(save.expeditions.crews["2"].sure).to.equal(nil) -- the old server dropped the in-table mark
			expect(save.expeditionSure.slot).to.equal("2") -- and left the top level one alone
			local state = newServerRead(save)
			expect(state.crews["2"].sure).to.equal(true) -- back on its crew: it wins at Collect
			expect(state.crews["1"].sure).to.equal(nil)
			expect(save.expeditionSure.slot).to.equal("2")
			expect(save.expeditionSure.startAt).to.equal(50)
			-- and the next crew is not sure too while this one is out
			expect(ExpeditionRules.sureNext(state, easy, true)).to.equal(false)
		end)

		it("clears a sure mark whose crew is gone, and never moves it to another crew", function()
			-- the sure crew was collected on an older server (rolled there); a later crew took its slot
			local save: any = {
				expeditions = {
					wins = {},
					crews = { ["2"] = { key = "easy", pets = { 3 }, startAt = 700, endsAt = 1300 } },
				},
				expeditionSure = { slot = "2", startAt = 50 },
			}
			local state = newServerRead(save)
			expect(save.expeditionSure).to.equal(nil)
			expect(state.crews["2"].sure).to.equal(nil)
			-- no crews at all, and marks that are not marks
			for _, raw in
				{
					{ slot = "1", startAt = 50 },
					{ slot = 1, startAt = 50 },
					{ slot = "1" },
					"yes",
					true,
				} :: { any }
			do
				local empty: ExpeditionRules.State = { wins = {}, crews = {} }
				expect(ExpeditionRules.readSure(empty, raw)).to.equal(nil)
			end
		end)

		it("lifts the first build's in-table mark to the top level, one crew only", function()
			local save: any = {
				expeditions = {
					wins = {},
					crews = {
						["1"] = {
							key = "easy",
							pets = { 1 },
							startAt = 10,
							endsAt = 610,
							sure = true,
						},
						["2"] = {
							key = "easy",
							pets = { 2 },
							startAt = 20,
							endsAt = 620,
							sure = true,
						},
					},
				},
			}
			local state = newServerRead(save)
			expect(save.expeditionSure.slot).to.equal("1")
			expect(save.expeditionSure.startAt).to.equal(10)
			expect(state.crews["1"].sure).to.equal(true)
			expect(state.crews["2"].sure).to.equal(nil)
			-- the top level mark wins over a stray in-table one
			save.expeditions.crews["2"].sure = true
			save.expeditionSure = { slot = "2", startAt = 20 }
			state = newServerRead(save)
			expect(state.crews["1"].sure).to.equal(nil)
			expect(state.crews["2"].sure).to.equal(true)
		end)

		it("stays a side income against washing by hand (1,764 coins an hour)", function()
			for _, entry in ExpeditionRules.LIST do
				local perHour = entry.coins / (entry.minutes / 60)
				expect(perHour <= 0.55 * 1764).to.equal(true)
			end
		end)
	end)
end
