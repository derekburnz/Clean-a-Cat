--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))

return function()
	local function state(): HotelViewRules.State
		return HotelViewRules.clean({
			open = true,
			rooms = 3,
			stays = {
				["1"] = { kind = "Marble", rarity = "Rare", hours = 4, endsAt = 1000 },
				["2"] = { kind = "Cotton", rarity = "Common", hours = 8, endsAt = 5000 },
			},
			guest = { kind = "LilacCloud", rarity = "Epic" },
			now = 900,
		})
	end

	describe("HotelViewRules", function()
		it("cleans whatever arrives", function()
			local empty = HotelViewRules.clean("nope")
			expect(empty.open).to.equal(false)
			expect(empty.rooms).to.equal(0)
			local odd =
				HotelViewRules.clean({ open = true, rooms = 99, guest = { kind = 5 }, now = "x" })
			expect(odd.rooms).to.equal(4)
			expect(odd.guest).to.equal(nil)
			expect(odd.now).to.equal(0)
		end)

		it("shows each stay's true pay for this guest and its gift chances", function()
			local options = HotelViewRules.options({ kind = "LilacCloud", rarity = "Epic" })
			expect(#options).to.equal(3)
			expect(options[1].label).to.equal("1 hour")
			expect(options[1].pay).to.equal(120)
			expect(options[2].label).to.equal("4 hours")
			expect(options[2].pay).to.equal(400)
			expect(options[3].pay).to.equal(720)
			expect(options[1].chances).to.equal("Bonus coins 90%\nBow 8% · Crate 2%")
			expect(options[3].chances).to.equal("Bonus coins 65%\nBow 23% · Crate 12%")
			expect(HotelViewRules.options(nil)[1].pay).to.equal(60)
		end)

		it("says each room's state, calmly", function()
			local s = state()
			local rooms = HotelViewRules.rooms(s, 1000)
			expect(rooms[1].status).to.equal("ready")
			expect(rooms[1].coins).to.equal(300)
			expect(rooms[1].bubble).to.equal("+300")
			expect(rooms[2].status).to.equal("asleep")
			expect(rooms[2].bubble).to.equal("1h 6m")
			expect(rooms[3].status).to.equal("free")
			expect(rooms[4].status).to.equal("locked")
			expect(HotelViewRules.leftText(30)).to.equal("under 1m")
			expect(HotelViewRules.leftText(7200)).to.equal("2h")
			expect(HotelViewRules.leftText(600)).to.equal("10m")
		end)

		it("books into the first free room, only with a guest", function()
			local s = state()
			expect(HotelViewRules.bookRoom(s)).to.equal(3)
			expect(HotelViewRules.guestLine(s)).to.equal("Lilac Cloud would like a room")
			s.guest = nil
			expect(HotelViewRules.bookRoom(s)).to.equal(nil)
			expect(HotelViewRules.guestLine(s)).to.equal("A guest will be here soon")
			s.rooms = 2
			expect(HotelViewRules.guestLine(s)).to.equal("Every room has a guest")
		end)

		it("collects every ready room together", function()
			local s = state()
			expect(HotelViewRules.collectText(s, 900)).to.equal(nil)
			expect(HotelViewRules.collectText(s, 1000)).to.equal("Collect all · 300 coins")
			local count, coins = HotelViewRules.ready(s, 6000)
			expect(count).to.equal(2)
			expect(coins).to.equal(660)
		end)

		-- (hotelBig, issue 1860) the four lengths in minutes, each card with every chance it can roll
		it("offers the four lengths with their coins and every chance, summing to 100", function()
			local options =
				HotelViewRules.options({ kind = "Marble", rarity = "Common" }, true, true)
			expect(#options).to.equal(4)
			expect(options[1].label).to.equal("10 minutes")
			expect(options[3].label).to.equal("1 hour")
			expect(options[4].label).to.equal("8 hours")
			expect(options[1].minutes).to.equal(10)
			expect(options[1].pay).to.equal(150)
			expect(options[4].pay).to.equal(4000)
			for _, option in options do
				local sum = 0
				for _, chance in option.rolls :: { HotelViewRules.Chance } do
					sum += chance.percent
				end
				expect(sum).to.equal(100)
				expect(option.best ~= "Just the coins").to.equal(true)
			end
			expect(options[4].best).to.equal("Coins five times")
		end)

		it("folds the typed crates into the Bubble Crate without crateTypes", function()
			local rolls = HotelViewRules.rolls(480, false)
			local sum = 0
			for _, chance in rolls do
				expect(chance.reward ~= "crateGarden" and chance.reward ~= "crateRoyal").to.equal(
					true
				)
				sum += chance.percent
			end
			expect(sum).to.equal(100)
			expect(HotelViewRules.rollLines({ rolls[1] })).to.equal("Coins five times 2%")
		end)

		it("keeps the three hour stays with the switch off", function()
			local options = HotelViewRules.options(nil)
			expect(#options).to.equal(3)
			expect(options[1].minutes).to.equal(nil)
			expect(options[1].rolls).to.equal(nil)
		end)

		it("shows a ready room the coins the new stay really pays", function()
			local big = HotelViewRules.clean({
				open = true,
				rooms = 2,
				-- a stay of the new lengths carries its hours and its minutes, as HotelRules.book writes it
				stays = {
					["1"] = {
						kind = "Cotton",
						rarity = "Common",
						hours = 8,
						minutes = 480,
						endsAt = 10,
					},
				},
				now = 20,
			})
			local rooms = HotelViewRules.rooms(big, 20, true)
			expect(rooms[1].status).to.equal("ready")
			expect(rooms[1].coins).to.equal(4000)
			local _, coins = HotelViewRules.ready(big, 20, true)
			expect(coins).to.equal(4000)
		end)

		it("never hurries", function()
			for _, line in { HotelViewRules.FINE, HotelViewRules.SUDS_LINE, HotelViewRules.TITLE } do
				local low = string.lower(line)
				for _, word in { "hurry", "limited", "robux", "last chance" } do
					expect(string.find(low, word, 1, true)).to.equal(nil)
				end
			end
		end)
	end)

	describe("HotelViewRules hotelRooms (issue 1860)", function()
		local function flags(on: { string }): (string) -> boolean
			return function(name: string): boolean
				return table.find(on, name) ~= nil
			end
		end

		it("is off by default and needs the bigger hotel", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(HotelViewRules.ROOMS_FLAG).to.equal("hotelRooms")
			expect(LiveFlags.OFF_BY_DEFAULT[HotelViewRules.ROOMS_FLAG]).to.equal(true)
			-- without hotelBig the switch does nothing, whatever the plot
			expect(HotelViewRules.roomsOn(flags({ "hotelRooms" }))).to.equal(false)
			expect(HotelViewRules.roomsOn(flags({}))).to.equal(false)
		end)

		it("reads a stay's length as a clock and its coins short, never rounded up", function()
			expect(HotelViewRules.clockText(10)).to.equal("10m")
			expect(HotelViewRules.clockText(30)).to.equal("30m")
			expect(HotelViewRules.clockText(60)).to.equal("1h")
			expect(HotelViewRules.clockText(480)).to.equal("8h")
			expect(HotelViewRules.clockText(90)).to.equal("1h 30m")
			expect(HotelViewRules.coinsShort(150)).to.equal("150")
			expect(HotelViewRules.coinsShort(9999)).to.equal("9999")
			expect(HotelViewRules.coinsShort(10000)).to.equal("10K")
			expect(HotelViewRules.coinsShort(12999)).to.equal("12K")
			expect(HotelViewRules.coinsShort(1500000)).to.equal("1.5M")
			expect(HotelViewRules.coinsShort(1999999)).to.equal("1.9M")
		end)

		it("makes four stay buttons with the pay, the best reward and every chance", function()
			local cards = HotelViewRules.stayCards({ kind = "Cotton", rarity = "Common" }, true)
			expect(#cards).to.equal(#HotelRules.MINUTES)
			for index, card in cards do
				local minutes = HotelRules.MINUTES[index]
				expect(card.minutes).to.equal(minutes)
				expect(card.pay).to.equal(HotelRules.payMinutes(minutes, "Common", true))
				-- every chance the server can roll is on the list, and the list adds to 100
				local list = HotelRules.rollList(minutes, true)
				expect(#card.lines).to.equal(#list)
				local total = 0
				for at, chance in list do
					total += chance.percent
					expect(string.find(card.lines[at], `{chance.percent}%`, 1, true)).to.be.ok()
				end
				expect(total).to.equal(100)
				-- the best reward is a real one with its own percent and a picture
				expect(card.bestIcon).to.be.ok()
				expect(card.bestPercent ~= nil and (card.bestPercent :: number) > 0).to.equal(true)
			end
			expect(cards[1].clock).to.equal("10m")
			expect(cards[4].clock).to.equal("8h")
			-- no guest: a Common guest's pay, so the buttons still show true numbers
			expect(HotelViewRules.stayCards(nil, true)[1].pay).to.equal(cards[1].pay)
		end)

		it("has short words and a picture for every reward but none", function()
			for reward in HotelViewRules.REWARD_WORDS do
				expect(HotelViewRules.REWARD_SHORT[reward]).to.be.ok()
				if reward ~= "none" then
					expect(HotelViewRules.REWARD_ICONS[reward]).to.be.ok()
				end
			end
			expect(HotelViewRules.REWARD_ICONS.none).to.equal(nil)
		end)

		it(
			"makes a card a room: asleep with its bar, ready with its coins, free and locked",
			function()
				local view = HotelViewRules.clean({
					open = true,
					rooms = 3,
					stays = {
						["1"] = {
							kind = "Cotton",
							rarity = "Common",
							hours = 8,
							minutes = 480,
							endsAt = 10,
						},
						["2"] = {
							kind = "Cotton",
							rarity = "Common",
							hours = 0.5,
							minutes = 30,
							endsAt = 20 + 15 * 60,
						},
					},
					guest = { kind = "Cotton", rarity = "Common" },
					now = 20,
				})
				local cards = HotelViewRules.roomCards(view, 20, true)
				expect(#cards).to.equal(HotelRules.MAX_ROOMS)
				expect(cards[1].status).to.equal("ready")
				expect(cards[1].coins).to.equal(4000)
				expect(cards[1].coinsText).to.equal("+4000")
				expect(cards[2].status).to.equal("asleep")
				expect(cards[2].left).to.equal("15m")
				expect(math.abs((cards[2].done :: number) - 0.5) < 1e-9).to.equal(true)
				expect(cards[3].status).to.equal("free")
				expect(cards[3].next).to.equal(true) -- the waiting guest goes here
				expect(cards[4].status).to.equal("locked")
				expect(cards[4].next).to.equal(false)
				-- nobody waiting: no room is marked
				view.guest = nil
				expect(HotelViewRules.roomCards(view, 20, true)[3].next).to.equal(false)
			end
		)

		it("offers Claim all only with more than one room ready", function()
			local view = HotelViewRules.clean({
				open = true,
				rooms = 2,
				stays = {
					["1"] = {
						kind = "Cotton",
						rarity = "Common",
						hours = 1,
						minutes = 60,
						endsAt = 10,
					},
				},
				now = 20,
			})
			local one, two =
				function(_: string): boolean
					return true
				end, function(_: string): boolean
					return false
				end
			expect(HotelViewRules.claimAllText(view, 20, true, two)).to.equal(nil)
			expect(HotelViewRules.claimAllText(view, 5, true, one)).to.equal(nil)
			expect(HotelViewRules.claimAllText(view, 20, true, one) ~= nil).to.equal(true)
			view.stays["2"] =
				{ kind = "Cotton", rarity = "Common", hours = 1, minutes = 60, endsAt = 10 } :: any
			expect(HotelViewRules.claimAllText(view, 20, true, two)).to.equal(
				"Claim all · 1500 coins"
			)
		end)
	end)

	describe("HotelViewRules hotelPets (issue 2001)", function()
		-- Blaze is Legendary, Dragon Epic, Clover Common; pet 4 is in a slot and pet 5 asleep in room 1
		local function pets(): { CrateRules.Pet }
			return {
				{ id = 1, kind = "Clover", star = 1 },
				{ id = 2, kind = "Dragon", star = 1 },
				{ id = 3, kind = "Blaze", star = 2 },
				{ id = 4, kind = "Blaze", star = 3, slot = "player" },
				{ id = 5, kind = "Dragon", star = 3 },
			}
		end
		local function hotel(): HotelViewRules.State
			return HotelViewRules.clean({
				open = true,
				rooms = 2,
				stays = {
					["1"] = {
						kind = "Dragon",
						rarity = "Epic",
						hours = 1,
						minutes = 60,
						endsAt = 5000,
						pet = 5,
						star = 3,
					},
				},
				now = 900,
			})
		end

		it("puts the best paying spare pet at the desk, or the one picked", function()
			local base = hotel()
			local view = HotelViewRules.withPets(base, pets(), nil)
			expect(base.petMode).to.equal(nil) -- the server's state is left as it was
			expect(view.petMode).to.equal(true)
			expect(view.spare).to.equal(3)
			local guest = view.guest :: HotelRules.Guest
			expect(guest.pet).to.equal(3)
			expect(guest.kind).to.equal("Blaze")
			expect(guest.rarity).to.equal("Legendary")
			expect(guest.star).to.equal(2)
			expect(HotelViewRules.guestLine(view)).to.equal("Blaze can stay here")
			expect(HotelViewRules.canStepPet(view)).to.equal(true)

			local picked = HotelViewRules.withPets(base, pets(), 1).guest :: HotelRules.Guest
			expect(picked.pet).to.equal(1)
			-- a pick that is in a slot, asleep or gone falls back to the best
			for _, id in { 4, 5, 99 } do
				local back = HotelViewRules.withPets(base, pets(), id).guest :: HotelRules.Guest
				expect(back.pet).to.equal(3)
			end
		end)

		it("steps through the spare pets and goes round", function()
			local base = hotel()
			-- best pay first: Blaze 2 star (3), Dragon (2), Clover (1)
			expect(HotelViewRules.stepPet(base, pets(), nil, 1)).to.equal(2)
			expect(HotelViewRules.stepPet(base, pets(), 3, 1)).to.equal(2)
			expect(HotelViewRules.stepPet(base, pets(), 2, 1)).to.equal(1)
			expect(HotelViewRules.stepPet(base, pets(), 1, 1)).to.equal(3)
			expect(HotelViewRules.stepPet(base, pets(), 3, -1)).to.equal(1)
			expect(HotelViewRules.stepPet(base, {}, nil, 1)).to.equal(nil)
		end)

		it("keeps the guest cat with no spare pet, paid lean", function()
			-- the server sends its guest cat and says its stay is lean
			local raw: any = {
				open = true,
				rooms = 2,
				stays = {},
				guest = { kind = "Marble", rarity = "Rare" },
				lean = true,
				now = 900,
			}
			local none = HotelViewRules.withPets(HotelViewRules.clean(raw), {}, nil)
			expect(none.petMode).to.equal(nil)
			expect(none.spare).to.equal(0)
			local cat = none.guest :: HotelRules.Guest
			expect(cat.kind).to.equal("Marble")
			expect(cat.pet).to.equal(nil)
			expect(cat.lean).to.equal(true)
			expect(HotelViewRules.bookRoom(none)).to.equal(1)
			expect(HotelViewRules.guestLine(none)).to.equal("Marble would like a room")
			expect(HotelViewRules.canStepPet(none)).to.equal(false)
			-- the stay buttons show the Common pet's pay, whatever the cat: 24, 60, 114, 600
			local pays = { 24, 60, 114, 600 }
			for index, card in HotelViewRules.stayCards(none.guest, true) do
				expect(card.pay).to.equal(pays[index])
			end
			for index, option in HotelViewRules.options(none.guest, true, true) do
				expect(option.pay).to.equal(pays[index])
			end
			-- a pet in a slot is not spare, so the cat stays; a pet in the pen takes the desk
			local slotted: { CrateRules.Pet } =
				{ { id = 1, kind = "Clover", star = 1, slot = "player" } }
			expect(HotelViewRules.withPets(HotelViewRules.clean(raw), slotted, nil).petMode).to.equal(
				nil
			)
			local one = HotelViewRules.withPets(
				HotelViewRules.clean(raw),
				{ { id = 1, kind = "Clover", star = 1 } },
				nil
			)
			expect(one.petMode).to.equal(true)
			expect((one.guest :: HotelRules.Guest).pet).to.equal(1)
			expect(HotelViewRules.canStepPet(one)).to.equal(false) -- one pet: nothing to step to

			-- without the switch the server sends no `lean`, and a cat's pay is its own
			raw.lean = nil
			local plain = HotelViewRules.clean(raw).guest :: HotelRules.Guest
			expect(plain.lean).to.equal(nil)
			expect(HotelViewRules.payFor(plain, 60, true)).to.equal(
				HotelRules.payMinutes(60, "Rare", true)
			)

			-- a full hotel says so before anything about pets, and offers no tap
			local full = hotel()
			full.rooms = 1
			local view = HotelViewRules.withPets(full, pets(), nil)
			expect(HotelViewRules.guestLine(view)).to.equal("Every room has a guest")
			expect(HotelViewRules.canStepPet(view)).to.equal(false)
		end)

		it("shows a pet's own pay on the stay buttons, and a cat's as before", function()
			local view = HotelViewRules.withPets(hotel(), pets(), nil)
			for index, card in HotelViewRules.stayCards(view.guest, true) do
				local minutes = HotelRules.MINUTES[index]
				expect(card.minutes).to.equal(minutes)
				expect(HotelViewRules.payFor(view.guest, minutes, true)).to.equal(
					HotelRules.petPay(minutes, "Legendary", 2)
				)
			end
			for index, option in HotelViewRules.options(view.guest, true, true) do
				expect(option.pay).to.equal(
					HotelRules.petPay(HotelRules.MINUTES[index], "Legendary", 2)
				)
			end
			local cat: HotelRules.Guest = { kind = "Marble", rarity = "Rare" }
			expect(HotelViewRules.payFor(cat, 60, true)).to.equal(
				HotelRules.payMinutes(60, "Rare", true)
			)
			expect(HotelViewRules.payFor(nil, 60, true)).to.equal(
				HotelRules.payMinutes(60, "Common", true)
			)
		end)

		it("shows a sleeping pet in its room with the coins it will pay", function()
			local base = hotel()
			local rows = HotelViewRules.rooms(base, 6000, true)
			expect(rows[1].status).to.equal("ready")
			expect(rows[1].kind).to.equal("Dragon")
			expect(rows[1].coins).to.equal(HotelRules.petPay(60, "Epic", 3))
		end)

		it("counts the pets of a tile asleep in the hotel", function()
			local away = HotelRules.away(hotel().stays)
			expect(HotelViewRules.asleep({ 2, 5 }, away)).to.equal(1)
			expect(HotelViewRules.asleep({ 1, 2, 3 }, away)).to.equal(0)
			expect(HotelViewRules.asleep({}, away)).to.equal(0)
		end)
	end)
end
