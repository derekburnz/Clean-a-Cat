--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

return function()
	describe("HotelRules", function()
		it("ships behind a switch that starts off, with its remotes listed", function()
			expect(table.find(LiveFlags.KEYS, HotelRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, HotelRules.BOOK_REMOTE)).to.be.ok()
			expect(table.find(Remotes.ClientToServer, HotelRules.COLLECT_REMOTE)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, HotelRules.STATE_EVENT)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, "HotelPaid")).to.be.ok()
		end)

		it(
			"opens through timed builds that are never board rows (Derek: construction time)",
			function()
				local function all(_flag: string): boolean
					return true
				end
				local hotel = BuildRules.ITEMS[HotelRules.ID]
				expect(hotel.price).to.equal(1500)
				expect(hotel.seconds).to.equal(20 * 60)
				expect(BuildRules.ITEMS.HotelRoom3.seconds).to.equal(30 * 60)
				expect(BuildRules.ITEMS.HotelRoom4.seconds).to.equal(3600)
				expect(BuildRules.ITEMS.HotelRoom3.requires).to.equal(HotelRules.ID)
				expect(table.find(BuildRules.offered(all), HotelRules.ID)).to.be.ok()
				expect(table.find(BuildRules.boardOffered(all), HotelRules.ID)).to.equal(nil)
				for _, id in { HotelRules.ID, "HotelRoom3", "HotelRoom4" } do
					expect(HotelRules.isBuild(id)).to.equal(true)
				end
				expect(HotelRules.isBuild("Garden")).to.equal(false)
			end
		)

		it("is open once built or once the old door was unlocked", function()
			expect(HotelRules.open({}, false)).to.equal(false)
			expect(HotelRules.open({ CatHotel = true }, false)).to.equal(true)
			expect(HotelRules.open({}, true)).to.equal(true)
		end)

		it("has two rooms, then three and four in order", function()
			expect(HotelRules.rooms({})).to.equal(2)
			expect(HotelRules.rooms({ HotelRoom3 = true })).to.equal(3)
			expect(HotelRules.rooms({ HotelRoom3 = true, HotelRoom4 = true })).to.equal(4)
			expect(HotelRules.rooms({ HotelRoom4 = true })).to.equal(2)
		end)

		it("pays the stay times the rarity", function()
			expect(HotelRules.pay(1, "Common")).to.equal(60)
			expect(HotelRules.pay(4, "Uncommon")).to.equal(250)
			expect(HotelRules.pay(8, "Legendary")).to.equal(1080)
			expect(HotelRules.pay(2, "Common")).to.equal(0)
			expect(HotelRules.bonus(360)).to.equal(90)
		end)

		it("rolls gifts by the shown chances, each row summing to 100", function()
			for _, hours in HotelRules.HOURS do
				local total = 0
				for _, gift in HotelRules.GIFTS do
					total += HotelRules.GIFT_CHANCES[hours][gift]
				end
				expect(total).to.equal(100)
			end
			expect(HotelRules.gift(1, 0)).to.equal("coins")
			expect(HotelRules.gift(1, 0.95)).to.equal("bow")
			expect(HotelRules.gift(1, 0.99)).to.equal("crate")
			expect(HotelRules.gift(8, 0.7)).to.equal("bow")
			expect(HotelRules.gift(8, 0.9)).to.equal("crate")
		end)

		it("never rolls a special visitor as a guest", function()
			local n = 0
			for i = 1, 200 do
				local guest = HotelRules.rollGuest(function()
					n = (n * 7 + i) % 97
					return n / 97
				end, 3)
				expect(HotelRules.RARITY_TIMES[guest.rarity]).to.be.ok()
			end
		end)

		it("books a free open room and pays each stay once", function()
			local stays: { [string]: HotelRules.Stay } = {}
			local guest: HotelRules.Guest = { kind = "Muffin", rarity = "Common" }
			-- the lengths are minutes: the hour stays without hotelBig
			expect((HotelRules.canBook(stays, 2, 3, 60, guest))).to.equal(false) -- room 3 not open
			expect((HotelRules.canBook(stays, 2, 1, 120, guest))).to.equal(false) -- 2 hours is not a stay
			expect((HotelRules.canBook(stays, 2, 1, 60, nil))).to.equal(false) -- no guest
			expect((HotelRules.canBook(stays, 2, 1, 4 * 60, guest))).to.equal(true)
			HotelRules.book(stays, 1, 4 * 60, guest, 1000)
			expect(stays["1"].endsAt).to.equal(1000 + 4 * 3600)
			expect(stays["1"].hours).to.equal(4)
			expect(stays["1"].minutes).to.equal(nil) -- the save is written as it was before hotelBig
			expect((HotelRules.canBook(stays, 2, 1, 60, guest))).to.equal(false) -- taken
			expect(HotelRules.freeRoom(stays, 2)).to.equal(2)
			expect(#HotelRules.checkOut(stays, nil, 1000 + 3600)).to.equal(0) -- still asleep
			local out = HotelRules.checkOut(stays, nil, 1000 + 4 * 3600)
			expect(#out).to.equal(1)
			expect(out[1].room).to.equal(1)
			expect(stays["1"]).to.equal(nil)
			expect(#HotelRules.checkOut(stays, nil, 99999)).to.equal(0) -- paid once
		end)

		it("reads only well formed stays from a save", function()
			local clean = HotelRules.cleanStays({
				["1"] = { kind = "Muffin", hours = 1, endsAt = 50 },
				["2"] = { kind = "NoSuchCat", hours = 1, endsAt = 50 },
				["3"] = { kind = "Tux", hours = 3, endsAt = 50 },
				["4"] = { kind = "Tux", hours = 8, endsAt = 0 / 0 },
				["5"] = { kind = "Tux", hours = 8, endsAt = 50 },
			})
			expect(clean["1"].rarity).to.equal("Common")
			expect(clean["2"]).to.equal(nil)
			expect(clean["3"]).to.equal(nil)
			expect(clean["4"]).to.equal(nil)
			expect(clean["5"]).to.equal(nil)
			expect(next(HotelRules.cleanStays("broken"))).to.equal(nil)
		end)

		it("gives the next bow tier, nil once every tier is owned", function()
			expect(HotelRules.nextBow(BowRules.TIERS, {})).to.equal("Silk")
			expect(HotelRules.nextBow(BowRules.TIERS, { Silk = true })).to.equal("Satin")
			expect(HotelRules.nextBow(BowRules.TIERS, { Silk = true, Satin = true, Golden = true })).to.equal(
				nil
			)
		end)

		it(
			"puts the Garden at the side yard only with noVipRoom on too, in its side looks (#1050)",
			function()
				local function flags(list: { string }): (string) -> boolean
					return function(key: string): boolean
						return table.find(list, key) ~= nil
					end
				end
				expect(HotelRules.gardenAtSide(flags({ HotelRules.FLAG, HotelRules.NO_VIP_FLAG }))).to.equal(
					true
				)
				expect(HotelRules.gardenAtSide(flags({ HotelRules.FLAG }))).to.equal(false)
				expect(HotelRules.gardenAtSide(flags({ HotelRules.NO_VIP_FLAG }))).to.equal(false)
				local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
				expect(SpaLayout.PLOT_SPOTS[HotelRules.GARDEN_SPOT]).to.be.ok()
				expect(SpaLayout.BIG_SPOTS[HotelRules.GARDEN_SPOT]).to.be.ok()
				for _, name in
					{
						HotelRules.GARDEN_LOCKED_ASSET,
						HotelRules.GARDEN_BUILDING_ASSET,
						HotelRules.GARDEN_AREA_ASSET,
					}
				do
					expect(string.find(name, "^CleanACat_Area_GardenSide")).to.be.ok()
				end
			end
		)
	end)

	describe("HotelRules hotelBig (issue 1860)", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

		it("is behind its own switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, HotelRules.BIG_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelRules.BIG_FLAG]).to.equal(true)
		end)

		it("offers the four new stays and keeps the hour stays without the switch", function()
			expect(HotelRules.lengths(true)).to.equal(HotelRules.MINUTES)
			local hours = HotelRules.lengths(false)
			expect(#hours).to.equal(#HotelRules.HOURS)
			for index, minutes in hours do
				expect(minutes).to.equal(HotelRules.HOURS[index] * 60)
			end
			-- the 4 hour stay goes with the switch on
			expect(table.find(HotelRules.lengths(true), 4 * 60)).to.equal(nil)
		end)

		it("pays far more than the old stays, and the rarity still multiplies", function()
			expect(HotelRules.payMinutes(10, "Common", true)).to.equal(150)
			expect(HotelRules.payMinutes(30, "Common", true)).to.equal(400)
			expect(HotelRules.payMinutes(60, "Common", true)).to.equal(750)
			expect(HotelRules.payMinutes(8 * 60, "Common", true)).to.equal(4000)
			expect(HotelRules.payMinutes(60, "Legendary", true)).to.equal(2250)
			-- every new stay pays more than the hour stay did (Derek: "way more coins")
			for _, minutes in HotelRules.MINUTES do
				expect(HotelRules.payMinutes(minutes, "Common", true) > 60).to.equal(true)
			end
			-- a length that is not on offer pays nothing
			expect(HotelRules.payMinutes(45, "Common", true)).to.equal(0)
			expect(HotelRules.payMinutes(10, "Common", false)).to.equal(0)
		end)

		it("books in minutes and keeps the length in the save", function()
			local stays: { [string]: HotelRules.Stay } = {}
			local guest: HotelRules.Guest = { kind = "Muffin", rarity = "Common" }
			expect((HotelRules.canBook(stays, 2, 1, 10, guest, true))).to.equal(true)
			expect((HotelRules.canBook(stays, 2, 1, 4 * 60, guest, true))).to.equal(false) -- gone
			expect((HotelRules.canBook(stays, 2, 1, 45, guest, true))).to.equal(false)
			local stay = HotelRules.book(stays, 1, 10, guest, 1000, true)
			expect(stay.minutes).to.equal(10)
			expect(stay.endsAt).to.equal(1000 + 600)
			expect(HotelRules.minutesOf(stay)).to.equal(10)
			expect(HotelRules.payStay(stay, true)).to.equal(150)
			-- a stay from before the switch keeps its own pay, whichever way the switch stands
			local old: HotelRules.Stay =
				{ kind = "Muffin", rarity = "Common", hours = 4, endsAt = 1 }
			expect(HotelRules.minutesOf(old)).to.equal(240)
			expect(HotelRules.payStay(old, true)).to.equal(200)
			expect(HotelRules.payStay(old, false)).to.equal(200)
		end)

		it(
			"pays a 10 or 30 minute stay as booked where hotelBig is off now (issue 2957)",
			function()
				local stays: { [string]: HotelRules.Stay } = {}
				local guest: HotelRules.Guest = { kind = "Muffin", rarity = "Common" }
				local stay = HotelRules.book(stays, 1, 10, guest, 1000, true)
				expect(HotelRules.payStay(stay, false, true)).to.equal(
					HotelRules.payStay(stay, true, true)
				)
				expect(HotelRules.payStay(stay, false, false)).to.equal(0) -- the old way, with the switch off
				-- a stay booked before hotelBig (no `minutes`) keeps its hour pay
				local old = HotelRules.book(stays, 2, 60, guest, 1000, false)
				expect(HotelRules.payStay(old, false, true)).to.equal(HotelRules.pay(1, "Common"))
			end
		)

		it("keeps a stay of the new lengths through a save and back", function()
			local clean = HotelRules.cleanStays({
				["1"] = { kind = "Muffin", hours = 1 / 6, minutes = 10, endsAt = 50 },
				["2"] = { kind = "Muffin", hours = 1, endsAt = 50 },
				["3"] = { kind = "Muffin", hours = 1 / 6, minutes = 45, endsAt = 50 },
			})
			expect(clean["1"].minutes).to.equal(10)
			expect(clean["2"].minutes).to.equal(nil)
			expect(clean["3"]).to.equal(nil) -- a length nobody offers
			-- and such a stay is not parked as a stranger
			expect(
				HotelRules.isStranger(
					"1",
					{ kind = "Muffin", hours = 1 / 6, minutes = 10, endsAt = 50 }
				)
			).to.equal(false)
			expect(
				HotelRules.isStranger(
					"1",
					{ kind = "Muffin", hours = 1 / 6, minutes = 45, endsAt = 50 }
				)
			).to.equal(true)
		end)

		it("shows a list that sums to 100 for every stay, better the longer it is", function()
			for _, minutes in HotelRules.MINUTES do
				local total = 0
				for _, entry in HotelRules.rollList(minutes, true) do
					total += entry.percent
				end
				expect(total).to.equal(100)
			end
			local function chance(minutes: number, reward: string): number
				for _, entry in HotelRules.rollList(minutes, true) do
					if entry.reward == reward then
						return entry.percent
					end
				end
				return 0
			end
			-- nothing extra gets rarer and the coins again gets commoner as the stay grows
			local last = 101
			for _, minutes in HotelRules.MINUTES do
				local none = chance(minutes, "none")
				expect(none < last).to.equal(true)
				last = none
			end
			expect(chance(8 * 60, "payFive")).to.equal(2)
			expect(chance(10, "payFive")).to.equal(0)
			expect(chance(10, "crateBubble")).to.equal(0)
		end)

		it("folds the typed crates into the Bubble Crate while crateTypes is off", function()
			for _, minutes in HotelRules.MINUTES do
				local total, bubble = 0, 0
				for _, entry in HotelRules.rollList(minutes, false) do
					total += entry.percent
					if entry.reward == "crateBubble" then
						bubble = entry.percent
					end
					expect(HotelRules.TYPED_CRATES[entry.reward]).to.equal(nil)
				end
				expect(total).to.equal(100)
				local typed = 0
				for _, entry in HotelRules.rollList(minutes, true) do
					if HotelRules.TYPED_CRATES[entry.reward] or entry.reward == "crateBubble" then
						typed += entry.percent
					end
				end
				expect(bubble).to.equal(typed)
			end
		end)

		it("rolls the list it shows, and nothing else", function()
			for _, minutes in HotelRules.MINUTES do
				for _, types in { false, true } do
					local shown: { [string]: boolean } = { none = true }
					for _, entry in HotelRules.rollList(minutes, types) do
						shown[entry.reward] = true
					end
					for step = 0, 99 do
						local reward = HotelRules.rollReward(minutes, step / 100, types)
						expect(shown[reward]).to.equal(true)
					end
					-- the first and the last of the list, and a pick past the end
					expect(HotelRules.rollReward(minutes, 0, types)).to.equal(
						HotelRules.rollList(minutes, types)[1].reward
					)
					expect(HotelRules.rollReward(minutes, 1, types)).to.equal("none")
					expect(HotelRules.rollReward(minutes, 0 / 0, types)).to.equal(
						HotelRules.rollList(minutes, types)[1].reward
					)
				end
			end
			expect(HotelRules.rollReward(45, 0.5, true)).to.equal("none") -- no list, no reward
		end)

		it("pays the coins rewards on top of the stay's coins", function()
			expect(HotelRules.rewardCoins("payTwice", 750)).to.equal(750)
			expect(HotelRules.rewardCoins("payFive", 4000)).to.equal(16000)
			expect(HotelRules.rewardCoins("none", 750)).to.equal(0)
			expect(HotelRules.rewardCoins("crateRoyal", 750)).to.equal(0)
			expect(HotelRules.rewardCoins("payTwice", 0)).to.equal(1)
		end)

		it("offers the Garden and Royal crates only when the server can give them", function()
			local function on(_flag: string): boolean
				return true
			end
			local function off(_flag: string): boolean
				return false
			end
			expect(HotelRules.typesHere(off)).to.equal(false)
			-- every typed reward's crate must be a real crate kind before a stay may show or roll it
			local real = true
			for reward in HotelRules.TYPED_CRATES do
				local kind = HotelRules.REWARD_CRATES[reward]
				if kind == nil or CrateRules.cleanKind(kind) == nil then
					real = false
				end
			end
			expect(HotelRules.typesHere(on)).to.equal(real)
			-- and whatever it says, every crate on the list it gives is one the server can give
			for _, minutes in HotelRules.MINUTES do
				for _, chance in HotelRules.rollList(minutes, HotelRules.typesHere(on)) do
					local kind = HotelRules.REWARD_CRATES[chance.reward]
					if kind then
						expect(CrateRules.cleanKind(kind)).to.be.ok()
					end
				end
			end
		end)

		it(
			"lines the VIP doorway's wall piece on the wing's side only while the wing stands (issue 2547)",
			function()
				local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
				local function all(_name: string): boolean
					return true
				end
				local function none(_name: string): boolean
					return false
				end
				expect(HotelRules.fillAsset(true, all)).to.equal(SpaLayout.VIP_FILL_WING_ASSET)
				expect(HotelRules.fillAsset(false, all)).to.equal(SpaLayout.VIP_FILL_ASSET)
				expect(HotelRules.fillAsset(true, none)).to.equal(SpaLayout.VIP_FILL_ASSET)
			end
		)

		it("places the bigger hotel only where it is on and its model has landed", function()
			local function all(_name: string): boolean
				return true
			end
			local function none(_name: string): boolean
				return false
			end
			expect(HotelRules.areaAsset(true, all)).to.equal(HotelRules.BIG_AREA_ASSET)
			expect(HotelRules.areaAsset(true, none)).to.equal(HotelRules.AREA_ASSET)
			expect(HotelRules.areaAsset(false, all)).to.equal(HotelRules.AREA_ASSET)
			-- (hotelWing, issue 1987) the wing wins where it stands and is in Assets
			expect(HotelRules.areaAsset(true, all, true)).to.equal(HotelRules.WING_AREA_ASSET)
			expect(HotelRules.areaAsset(false, all, true)).to.equal(HotelRules.WING_AREA_ASSET)
			expect(HotelRules.areaAsset(false, none, true)).to.equal(HotelRules.AREA_ASSET)
			expect(HotelRules.areaAsset(true, all, false)).to.equal(HotelRules.BIG_AREA_ASSET)
			expect(LiveFlags.OFF_BY_DEFAULT[HotelRules.WING_FLAG]).to.equal(true)
			local wingOn = function(flag: string): boolean
				return flag == HotelRules.WING_FLAG
			end
			local allOff = function(_flag: string): boolean
				return false
			end
			expect(HotelRules.wingHere(wingOn, true)).to.equal(true)
			expect(HotelRules.wingHere(wingOn, false)).to.equal(false) -- the small plot keeps the first hotel
			expect(HotelRules.wingHere(allOff, true)).to.equal(false)
			expect(HotelRules.BIG_AREA_ASSET).never.to.equal(HotelRules.AREA_ASSET)
		end)
	end)

	-- Switch hotelPets (issue 2001): the rooms take the player's spare pets. Design-Agent's numbers, 2026-12-07.
	describe("HotelRules with the player's pets", function()
		local function pets(): { any }
			return {
				{ id = 1, kind = "Clover", star = 1 }, -- Common, in the pen
				{ id = 2, kind = "Blaze", star = 3 }, -- Legendary, in the pen
				{ id = 3, kind = "Dragon", star = 2, slot = "player" }, -- Epic, helping
				{ id = 4, kind = "Angler", star = 1 }, -- Rare, in the pen
			}
		end

		it("is a switch that is off by default and needs the bigger hotel", function()
			expect(table.find(LiveFlags.KEYS, HotelRules.PETS_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelRules.PETS_FLAG]).to.equal(true)
			local function none(_flag: string): boolean
				return false
			end
			expect(HotelRules.petsHere(none)).to.equal(false)
			-- the switch alone is not enough: hotelBig carries the lengths a pet's pay is built on
			local function petsOnly(flag: string): boolean
				return flag == HotelRules.PETS_FLAG
			end
			expect(HotelRules.petsHere(petsOnly)).to.equal(false)
		end)

		it(
			"pays the pet base times rarity times stars, 2.4 times the pet base at the most",
			function()
				-- a quarter of a cat's base, to the nearest 10 (Design-Agent, 2026-12-07)
				expect(HotelRules.petBase(10)).to.equal(40)
				expect(HotelRules.petBase(30)).to.equal(100)
				expect(HotelRules.petBase(60)).to.equal(190)
				expect(HotelRules.petBase(480)).to.equal(1000)
				expect(HotelRules.petBase(240)).to.equal(nil)
				expect(HotelRules.petPay(10, "Rare", 1)).to.equal(40)
				expect(HotelRules.petPay(480, "Rare", 1)).to.equal(1000)
				expect(HotelRules.petPay(60, "Common", 1)).to.equal(114)
				expect(HotelRules.petPay(60, "Uncommon", 1)).to.equal(152)
				expect(HotelRules.petPay(60, "Epic", 1)).to.equal(247)
				expect(HotelRules.petPay(60, "Legendary", 1)).to.equal(304)
				expect(HotelRules.petPay(60, "Rare", 2)).to.equal(238)
				expect(HotelRules.petPay(60, "Rare", 3)).to.equal(285)
				expect(HotelRules.petPay(480, "Legendary", 3)).to.equal(2400)
				-- the cap: nothing pays more than 2.4 times its pet base
				for _, minutes in HotelRules.MINUTES do
					local base = HotelRules.petBase(minutes) :: number
					for rarity in HotelRules.PET_RARITY_TIMES do
						for star = 1, #HotelRules.PET_STAR_TIMES do
							expect(HotelRules.petPay(minutes, rarity, star) <= base * 2.4 + 0.5).to.equal(
								true
							)
						end
					end
				end
				-- a length that is not offered pays nothing; an unknown rarity or star count pays as the lowest
				expect(HotelRules.petPay(240, "Rare", 1)).to.equal(0)
				expect(HotelRules.petPay(60, "Mythic", 1)).to.equal(114)
				expect(HotelRules.petPay(60, "Rare", 9)).to.equal(190)
				-- a cat's stay keeps its numbers
				expect(HotelRules.payMinutes(60, "Common", true)).to.equal(750)
			end
		)

		it(
			"keeps the rail: a full hotel of pets stays a side income beside washing by hand",
			function()
				-- tuning section 7 (WorkerRules.spec uses the same rate): about 0.49 coins a second by hand
				local handHour = (10 * 1.25 * 1.1 + 4) / 36 * 3600
				local rooms = HotelRules.MAX_ROOMS
				local shortest = HotelRules.MINUTES[1]
				-- four rooms of pets at times 1 (Rare, 1 star), rebooked the moment each stay ends
				local shortHour = rooms * (60 / shortest) * HotelRules.petPay(shortest, "Rare", 1)
				expect(shortHour).to.equal(960)
				expect(shortHour <= 0.55 * handHour).to.equal(true)
				-- the same rooms left on 8 hour stays
				local longHour = rooms * HotelRules.petPay(480, "Rare", 1) / 8
				expect(longHour).to.equal(500)
				expect(longHour <= 0.3 * handHour).to.equal(true)
			end
		)

		it("lists the spare pets: in the pen and not asleep, best pay first", function()
			local stays: { [string]: HotelRules.Stay } = {}
			local ids: { number } = {}
			for _, pet in HotelRules.spare(pets(), stays) do
				table.insert(ids, pet.id)
			end
			expect(table.concat(ids, ",")).to.equal("2,4,1")
			HotelRules.bookPet(stays, 1, 60, pets()[2], 1000)
			ids = {}
			for _, pet in HotelRules.spare(pets(), stays) do
				table.insert(ids, pet.id)
			end
			expect(table.concat(ids, ",")).to.equal("4,1")
			expect(HotelRules.away(stays)[2]).to.equal(true)
			expect(HotelRules.away(stays)[4]).to.equal(nil)
		end)

		it("books only a pet the player has, in the pen, awake, into a free open room", function()
			local stays: { [string]: HotelRules.Stay } = {}
			local own = pets()
			expect(HotelRules.canBookPet(stays, 2, 1, 60, own, 1)).to.equal(true)
			local ok, why = HotelRules.canBookPet(stays, 2, 1, 60, own, 99)
			expect(ok).to.equal(false)
			expect(why).to.equal("Pick one of your pets")
			ok, why = HotelRules.canBookPet(stays, 2, 1, 60, own, 3)
			expect(ok).to.equal(false)
			expect(why).to.equal("That pet is helping in the spa")
			ok = HotelRules.canBookPet(stays, 2, 3, 60, own, 1)
			expect(ok).to.equal(false) -- room 3 is not built
			ok = HotelRules.canBookPet(stays, 2, 1, 240, own, 1)
			expect(ok).to.equal(false) -- only the new lengths
			ok = HotelRules.canBookPet(stays, 2, 1.5, 60, own, 1)
			expect(ok).to.equal(false)
			local stay = HotelRules.bookPet(stays, 1, 60, own[1], 1000)
			expect(stay.pet).to.equal(1)
			expect(stay.kind).to.equal("Clover")
			expect(stay.rarity).to.equal("Common")
			expect(stay.star).to.equal(1)
			expect(stay.minutes).to.equal(60)
			expect(stay.endsAt).to.equal(1000 + 3600)
			-- the same pet cannot sleep twice, and a full room takes nobody
			ok, why = HotelRules.canBookPet(stays, 2, 2, 60, own, 1)
			expect(ok).to.equal(false)
			expect(why).to.equal("That pet is already asleep")
			ok = HotelRules.canBookPet(stays, 2, 1, 60, own, 4)
			expect(ok).to.equal(false)
		end)

		it(
			"pays a pet's stay by its own rarity and stars, whatever the switches say later",
			function()
				local stays: { [string]: HotelRules.Stay } = {}
				local stay = HotelRules.bookPet(stays, 1, 480, pets()[2], 0)
				expect(HotelRules.payStay(stay, true)).to.equal(2400)
				expect(HotelRules.payStay(stay, false)).to.equal(2400)
				-- checkout frees the pet
				expect(#HotelRules.checkOut(stays, nil, 480 * 60 - 1)).to.equal(0)
				expect(HotelRules.away(stays)[2]).to.equal(true)
				local out = HotelRules.checkOut(stays, nil, 480 * 60)
				expect(#out).to.equal(1)
				expect(out[1].stay.pet).to.equal(2)
				expect(HotelRules.away(stays)[2]).to.equal(nil)
			end
		)

		it("keeps a pet that is asleep out of the slots, the fuse and the garden", function()
			local GardenRules = require(Shared:WaitForChild("GardenRules"))
			local save: any = {
				workers = {},
				pets = {
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Clover", star = 1 },
					{ id = 3, kind = "Clover", star = 1 },
					{ id = 4, kind = "Ghost", star = 1 },
				},
			}
			local stays: { [string]: HotelRules.Stay } = {}
			HotelRules.bookPet(stays, 1, 60, save.pets[1], 0)
			local away = HotelRules.away(stays)
			-- no slot while asleep; the pen is where it already is
			expect(CrateRules.place(save, 1, CrateRules.PLAYER_SLOT, false, away)).to.equal(false)
			expect(save.pets[1].slot).to.equal(nil)
			expect(CrateRules.place(save, 1, nil, false, away)).to.equal(true)
			expect(CrateRules.place(save, 4, CrateRules.PLAYER_SLOT, false, away)).to.equal(true)
			-- never fused away while a stay names it, in any place of the three
			expect(CrateRules.fuse(save, { 1, 2, 3 }, away)).to.equal(nil)
			expect(CrateRules.fuse(save, { 2, 3, 1 }, away)).to.equal(nil)
			expect(#save.pets).to.equal(4)
			-- not in the garden either
			local seated = GardenRules.pets(save.pets, 8, away)
			expect(#seated).to.equal(2) -- pets 2 and 3: pet 1 is asleep and pet 4 is in a slot
			expect(#GardenRules.pets(save.pets, 8)).to.equal(3)
			-- after checkout everything is as before
			HotelRules.checkOut(stays, nil, 3600)
			away = HotelRules.away(stays)
			expect(CrateRules.place(save, 1, CrateRules.PLAYER_SLOT, false, away)).to.equal(true)
			expect(CrateRules.place(save, 1, nil, false, away)).to.equal(true)
			local fused = CrateRules.fuse(save, { 1, 2, 3 }, away)
			expect(fused ~= nil).to.equal(true)
		end)

		it("keeps guest cats for a player with no spare pet, paid as a Common pet", function()
			-- Design-Agent, 2026-12-07: no dead end at the desk; 24, 60, 114 and 600 coins
			expect(HotelRules.leanPay(10)).to.equal(24)
			expect(HotelRules.leanPay(30)).to.equal(60)
			expect(HotelRules.leanPay(60)).to.equal(114)
			expect(HotelRules.leanPay(8 * 60)).to.equal(600)
			-- pets only with the switch and a spare pet
			local stays: { [string]: HotelRules.Stay } = {}
			local pen: { CrateRules.Pet } = { { id = 1, kind = "Clover", star = 1 } }
			local slotted: { CrateRules.Pet } =
				{ { id = 1, kind = "Clover", star = 1, slot = "player" } }
			expect(HotelRules.petsOnly(true, pen, stays)).to.equal(true)
			expect(HotelRules.petsOnly(false, pen, stays)).to.equal(false)
			expect(HotelRules.petsOnly(true, {}, stays)).to.equal(false)
			expect(HotelRules.petsOnly(true, slotted, stays)).to.equal(false)
			-- the last spare pet in bed: guest cats again
			HotelRules.bookPet(stays, 1, 10, pen[1], 1000)
			expect(HotelRules.petsOnly(true, pen, stays)).to.equal(false)

			-- a lean stay pays the Common pet's coins whatever the cat, and keeps its mark through a save
			local guest: HotelRules.Guest = { kind = "Marble", rarity = "Rare" }
			local stay = HotelRules.book(stays, 2, 60, guest, 1000, true, true)
			expect(stay.lean).to.equal(true)
			expect(HotelRules.payStay(stay, true)).to.equal(114)
			local kept = HotelRules.cleanStays(stays)["2"]
			expect(kept.lean).to.equal(true)
			expect(HotelRules.payStay(kept, true)).to.equal(114)
			-- owning a spare pet is never worse than having none: the lowest pet pays the same
			for _, minutes in HotelRules.MINUTES do
				expect(HotelRules.petPay(minutes, "Common", 1) >= HotelRules.leanPay(minutes)).to.equal(
					true
				)
			end
			-- a stay booked without the mark pays as a cat's always did, and a pet's stay never carries it
			local full = HotelRules.book(stays, 3, 60, guest, 1000, true)
			expect(full.lean).to.equal(nil)
			expect(HotelRules.payStay(full, true)).to.equal(HotelRules.payMinutes(60, "Rare", true))
			local raw: any = table.clone(stays["1"])
			raw.lean = true
			expect(HotelRules.cleanStays({ ["1"] = raw })["1"].lean).to.equal(nil)
		end)

		it("keeps a well formed pet stay through a save and drops a broken one", function()
			local good = {
				kind = "Blaze",
				rarity = "Legendary",
				hours = 1,
				minutes = 60,
				endsAt = 500,
				pet = 2,
				star = 3,
			}
			local cleaned = HotelRules.cleanStays({ ["1"] = good })
			expect(cleaned["1"].pet).to.equal(2)
			expect(cleaned["1"].star).to.equal(3)
			expect(cleaned["1"].rarity).to.equal("Legendary")
			expect(HotelRules.isStranger("1", good)).to.equal(false)
			-- the rarity is read from the pet's kind, never trusted from the save
			local lied = table.clone(good)
			lied.rarity = "Common"
			expect(HotelRules.cleanStays({ ["1"] = lied })["1"].rarity).to.equal("Legendary")
			local function broken(change: (stay: any) -> ()): any
				local stay = table.clone(good)
				change(stay)
				return stay
			end
			local bad = {
				broken(function(stay)
					stay.pet = "2"
				end),
				broken(function(stay)
					stay.pet = 0
				end),
				broken(function(stay)
					stay.pet = 1.5
				end),
				broken(function(stay)
					stay.star = 4
				end),
				broken(function(stay)
					stay.star = nil
				end),
				broken(function(stay)
					stay.minutes = nil
				end),
				broken(function(stay)
					stay.kind = "NoSuchPet"
				end),
			}
			for _, stay in bad do
				expect(HotelRules.cleanStays({ ["1"] = stay })["1"]).to.equal(nil)
			end
			-- a pet a newer server has is a stranger: parked, never lost (saveKeep)
			expect(HotelRules.isStranger("1", bad[7])).to.equal(true)
			expect(HotelRules.isStranger("1", bad[4])).to.equal(true)
			-- a cat's stay still cleans as before, with no pet on it
			local cat = HotelRules.cleanStays({ ["2"] = { kind = "Mochi", hours = 1, endsAt = 9 } })
			for _, stay in cat do
				expect(stay.pet).to.equal(nil)
			end
		end)
	end)
end
