--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local ResetRules = require(Shared:WaitForChild("ResetRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local function none(_key: string): boolean
	return false
end

return function()
	describe("StarterRules", function()
		it("holds three real passes and nothing random", function()
			expect(#StarterRules.CONTENTS).to.equal(3)
			for _, key in StarterRules.CONTENTS do
				expect(Passes.IDS[key]).to.be.ok()
			end
			expect(StarterRules.SHOW_FROM).to.equal(SpaRules.TUTORIAL_ENDS_AT)
		end)

		it("runs 20 minutes once with starterTwenty (issue 4746)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StarterRules.TWENTY_FLAG]).to.equal(true)
			local save = SaveSchema.template(1000)
			expect(StarterRules.twentyStarted(save)).to.equal(false)
			expect(StarterRules.startTwenty(save, 5000)).to.equal(true)
			expect(save.starterEndsAt).to.equal(6200)
			expect(StarterRules.twentyRuns(save, 6199)).to.equal(true)
			expect(StarterRules.twentyRuns(save, 6200)).to.equal(false)
			-- never twice: while it runs, after it ran out, after a save and a load, and on a server without the switch
			for _, now in { 5001, 6200, 900000 } do
				expect(StarterRules.startTwenty(save, now)).to.equal(false)
			end
			local back = SaveSchema.migrate(save, 900000) :: SaveSchema.Save
			expect(StarterRules.startTwenty(back, 900000)).to.equal(false)
			expect(SaveSchema.stampStarter(back, 900000)).to.equal(6200)
			expect(StarterRules.minutesIn(6200, 5000)).to.equal(0)
			expect(StarterRules.minutesIn(6200, 5000 + 7 * 60 + 59)).to.equal(7)
			-- Reset my game starts over, as it did with the 72 hours
			expect(StarterRules.startTwenty(ResetRules.fresh(save, 900000), 900000)).to.equal(true)
		end)

		it(
			"puts the 20 minutes in place of what is left of the 72 hours, never after them",
			function()
				local left = SaveSchema.template(1000)
				SaveSchema.stampStarter(left)
				local ends = left.starterEndsAt
				expect(StarterRules.startTwenty(left, ends - 60)).to.equal(true)
				expect(left.starterEndsAt).to.equal(ends - 60 + StarterRules.TWENTY_SECONDS)
				local over = SaveSchema.template(1000)
				SaveSchema.stampStarter(over)
				expect(StarterRules.startTwenty(over, ends)).to.equal(false)
				expect(over.starterEndsAt).to.equal(ends)
				expect(StarterRules.twentyStarted(over)).to.equal(false)
			end
		)

		it("is offered from the tutorial's end until its end, and never after", function()
			local ends = 100000
			expect(StarterRules.offered(ends, 1000, StarterRules.SHOW_FROM - 1, none)).to.equal(
				false
			)
			expect(StarterRules.offered(ends, 1000, StarterRules.SHOW_FROM, none)).to.equal(true)
			expect(StarterRules.offered(ends, ends - 1, 9999, none)).to.equal(true)
			expect(StarterRules.offered(ends, ends, 9999, none)).to.equal(false)
			expect(StarterRules.offered(0, 1000, 9999, none)).to.equal(false) -- never stamped
		end)

		it("is hidden from a player who owns any one of the three", function()
			for _, key in StarterRules.CONTENTS do
				local owns = function(k: string): boolean
					return k == key
				end
				expect(StarterRules.offered(100000, 1000, 9999, owns)).to.equal(false)
			end
			local lou = function(k: string): boolean
				return k == "Lou"
			end
			expect(StarterRules.offered(100000, 1000, 9999, lou)).to.equal(true)
		end)

		it("counts whole hours since the offer started", function()
			local length = 72 * 3600
			expect(StarterRules.hoursIn(length, 0, length)).to.equal(0)
			expect(StarterRules.hoursIn(length + 1000, 1000 + 2 * 3600 + 5, length)).to.equal(2)
		end)

		it(
			"gives the golden pet once, never from a crate, no stronger than the best crate pet (1090)",
			function()
				local CrateRules = require(Shared:WaitForChild("CrateRules"))
				expect(table.find(LiveFlags.KEYS, StarterRules.PET_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[StarterRules.PET_FLAG]).to.equal(true)
				expect(CrateRules.rarityOf(StarterRules.PET)).to.equal(StarterRules.PET_RARITY)
				expect(CrateRules.BOOST[StarterRules.PET_RARITY] <= CrateRules.BOOST.Legendary).to.equal(
					true
				)
				for _, kind in CrateRules.KINDS do
					for _, odds in CrateRules.odds(kind) do
						expect(odds.pet ~= StarterRules.PET).to.equal(true)
					end
				end
				local save = { pets = {}, nextPetId = 3, starterPet = false }
				local pet = StarterRules.givePet(save, CrateRules.PLAYER_SLOT)
				expect(pet).to.be.ok()
				expect((pet :: any).slot).to.equal(CrateRules.PLAYER_SLOT)
				expect(save.nextPetId).to.equal(4)
				expect(StarterRules.givePet(save, CrateRules.PLAYER_SLOT)).to.equal(nil)
				expect(#save.pets).to.equal(1)
			end
		)

		it("knows a save that bought the pack from its three passes", function()
			expect(StarterRules.boughtBefore({})).to.equal(false)
			expect(StarterRules.boughtBefore({ GoldenSponge = true, SecondPetSlot = true })).to.equal(
				false
			)
			expect(StarterRules.boughtBefore({
				GoldenSponge = true,
				SecondPetSlot = true,
				DoubleCoins = true,
			})).to.equal(true)
			-- (starterBuilder) the new pack counts too
			expect(StarterRules.boughtBefore({
				SecondPetSlot = true,
				DoubleCoins = true,
				SecondBuilder = true,
			})).to.equal(true)
			expect(StarterRules.boughtBefore({ SecondBuilder = true, DoubleCoins = true })).to.equal(
				false
			)
		end)

		describe("starterBuilder", function()
			it("is a switch, off by default", function()
				expect(table.find(LiveFlags.KEYS, StarterRules.BUILDER_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[StarterRules.BUILDER_FLAG]).to.equal(true)
			end)

			it("swaps the Golden Sponge for the Second Builder only with the switch on", function()
				local off = StarterRules.contents(function(_key: string): boolean
					return false
				end)
				local on = StarterRules.contents(function(key: string): boolean
					return key == StarterRules.BUILDER_FLAG
				end)
				expect(off).to.equal(StarterRules.CONTENTS)
				expect(StarterRules.contents(nil)).to.equal(StarterRules.CONTENTS)
				expect(on).to.equal(StarterRules.BUILDER_CONTENTS)
				expect(#on).to.equal(3)
				expect(table.find(on, "GoldenSponge")).to.equal(nil)
				expect(table.find(on, "SecondBuilder")).to.be.ok()
				for _, key in on do
					expect(table.find(Passes.KEYS, key)).to.be.ok()
					expect(StarterRules.NAMES[key]).to.be.ok()
				end
			end)

			it("offers the pack by the contents it is given", function()
				local builder = function(key: string): boolean
					return key == "SecondBuilder"
				end
				local sponge = function(key: string): boolean
					return key == "GoldenSponge"
				end
				local new = StarterRules.BUILDER_CONTENTS
				expect(StarterRules.offered(100000, 1000, 9999, builder, new)).to.equal(false)
				expect(StarterRules.offered(100000, 1000, 9999, sponge, new)).to.equal(true)
				expect(StarterRules.offered(100000, 1000, 9999, sponge)).to.equal(false)
			end)

			it("lists the grant in plain words", function()
				expect(StarterRules.listText(StarterRules.BUILDER_CONTENTS, StarterRules.PET)).to.equal(
					"Midas, a second pet slot, 2x Coins and a second builder"
				)
				expect(StarterRules.listText(StarterRules.CONTENTS)).to.equal(
					"the Golden Sponge, a second pet slot and 2x Coins"
				)
			end)
		end)

		describe("starterTriple (issue 2360)", function()
			it("is a switch, off by default", function()
				expect(table.find(LiveFlags.KEYS, StarterRules.TRIPLE_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[StarterRules.TRIPLE_FLAG]).to.equal(true)
			end)

			it("swaps 2x Coins for 3x Coins, with or without starterBuilder", function()
				local triple = StarterRules.contents(function(key: string): boolean
					return key == StarterRules.TRIPLE_FLAG
				end)
				local both = StarterRules.contents(function(key: string): boolean
					return key == StarterRules.TRIPLE_FLAG or key == StarterRules.BUILDER_FLAG
				end)
				expect(triple).to.equal(StarterRules.TRIPLE_CONTENTS)
				expect(both).to.equal(StarterRules.TRIPLE_BUILDER_CONTENTS)
				local lists: { { string } } = { triple, both }
				for _, list in lists do
					expect(#list).to.equal(3)
					expect(table.find(list, "DoubleCoins")).to.equal(nil)
					expect(table.find(list, "TripleCoins")).to.be.ok()
					for _, key in list do
						expect(table.find(Passes.KEYS, key)).to.be.ok()
						expect(StarterRules.NAMES[key]).to.be.ok()
					end
				end
				expect(table.find(both, "SecondBuilder")).to.be.ok()
			end)

			it(
				"is still offered to a player who owns 2x Coins, never to one who owns 3x Coins",
				function()
					local function owning(owned: string): (string) -> boolean
						return function(key: string): boolean
							return key == owned
						end
					end
					local list = StarterRules.TRIPLE_BUILDER_CONTENTS
					expect(StarterRules.offered(100000, 1000, 9999, owning("DoubleCoins"), list)).to.equal(
						true
					)
					expect(StarterRules.offered(100000, 1000, 9999, owning("TripleCoins"), list)).to.equal(
						false
					)
				end
			)

			it("counts a bought 3x pack as bought before", function()
				expect(StarterRules.boughtBefore({
					SecondPetSlot = true,
					TripleCoins = true,
					SecondBuilder = true,
				})).to.equal(true)
				expect(StarterRules.boughtBefore({
					GoldenSponge = true,
					SecondPetSlot = true,
					TripleCoins = true,
				})).to.equal(true)
			end)

			it("lists the grant in plain words", function()
				expect(
					StarterRules.listText(StarterRules.TRIPLE_BUILDER_CONTENTS, StarterRules.PET)
				).to.equal("Midas, a second pet slot, 3x Coins and a second builder")
			end)
		end)
		describe("after a save reset (starterAfterReset, issue 2780)", function()
			it("is off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT[StarterRules.RESET_FLAG]).to.equal(true)
			end)

			it(
				"sets ownership aside only for a reset save on dev or in Studio with the switch on",
				function()
					expect(StarterRules.preview(true, true, true)).to.equal(true)
					expect(StarterRules.preview(false, true, true)).to.equal(false) -- switch off
					expect(StarterRules.preview(true, false, true)).to.equal(false) -- not a reset save
					expect(StarterRules.preview(true, true, false)).to.equal(false) -- live
				end
			)

			it("refuses the buy when any part is owned", function()
				local contents = StarterRules.contents(nil)
				expect(StarterRules.ownsAny(none, contents)).to.equal(false)
				for _, key in contents do
					expect(StarterRules.ownsAny(function(k: string): boolean
						return k == key
					end, contents)).to.equal(true)
				end
			end)

			it("starts a fresh 72 hours on the reset save's next join", function()
				local save = SaveSchema.template(100)
				SaveSchema.stampStarter(save, 100)
				save.starterOpened = true
				save.asks.starterShown = true
				local fresh = ResetRules.fresh(save, 900000)
				expect(fresh.starterEndsAt).to.equal(0)
				expect(fresh.starterOpened).to.equal(false)
				expect(fresh.asks.starterShown).to.equal(nil)
				local ends = SaveSchema.stampStarter(fresh, 900010)
				expect(ends).to.equal(900010 + SaveSchema.STARTER_SECONDS)
				expect(StarterRules.offered(ends, 900010 + 60, StarterRules.SHOW_FROM, none)).to.equal(
					true
				)
			end)
		end)
	end)
end
