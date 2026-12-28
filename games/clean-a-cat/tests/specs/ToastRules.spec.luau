--!strict
return function()
	local ToastRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ToastRules")
	)
	local CatRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CatRules")
	)
	local CrateRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrateRules")
	)
	local FreeRewardRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FreeRewardRules")
	)
	local ReturnGiftRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ReturnGiftRules")
	)
	local CosmeticCrateRules = require(
		game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("CosmeticCrateRules")
	)
	local QuestRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("QuestRules")
	)

	describe("ToastRules", function()
		it("ships behind its switch, off by default", function()
			local LiveFlags = require(
				game:GetService("ReplicatedStorage")
					:WaitForChild("Shared")
					:WaitForChild("LiveFlags")
			)
			expect(LiveFlags.OFF_BY_DEFAULT[ToastRules.FLAG]).to.equal(true)
		end)

		it("colours a notice by what it says", function()
			expect(ToastRules.lookOf("+12 coins", "info")).to.equal("reward")
			expect(ToastRules.lookOf("The Silk bow is yours", nil)).to.equal("reward")
			expect(ToastRules.lookOf("Second Tub is ready!", nil)).to.equal("reward")
			expect(ToastRules.lookOf("859 more coins to hire Sam", nil)).to.equal("warning")
			expect(ToastRules.lookOf("Can't build that yet", nil)).to.equal("warning")
			expect(ToastRules.lookOf("Anything", "warning")).to.equal("warning")
			expect(ToastRules.lookOf("Mochi is here! Only you can wash their cat", nil)).to.equal(
				"news"
			)
		end)
		it("finds a picture for every reward notice (issue 1024)", function()
			local faces: { [string]: boolean } =
				{ Clover = true, Starcoat = true, Ginger = true, Suds = true, Mochi = true }
			local function isPortrait(name: string): boolean
				return faces[name] == true
			end
			local function pic(text: string, icon: string?): string
				local p = ToastRules.pictureOf(text, icon, isPortrait)
				return if p then `{p.kind}:{p.name}` else "none"
			end
			expect(pic("You got Clover! Common, +5% on your tips")).to.equal("portrait:Clover")
			expect(pic("A crate is yours! Tap it to open")).to.equal("icon:Crate")
			expect(pic("3 crates are yours! Tap one to open")).to.equal("icon:Crate")
			expect(pic("Ginger left you a crate!")).to.equal("icon:Crate")
			expect(pic("Your gift crate is here! Thank you for joining us")).to.equal("icon:Crate")
			expect(pic("Starcoat is yours! Thank you for joining us")).to.equal("portrait:Starcoat")
			expect(pic("Day 3: 120 coins!")).to.equal("icon:Gift")
			expect(pic("The Silk bow is yours")).to.equal("icon:Bow")
			expect(pic("+40 coins")).to.equal("icon:Coins")
			expect(pic("Clover is star 2")).to.equal("portrait:Clover")
			expect(pic("You washed Suds!")).to.equal("portrait:Suds")
			expect(pic("Sam works here now")).to.equal("icon:Helper")
			expect(pic("Second Tub is ready!")).to.equal("icon:Build")
			expect(pic("Mochi is here! Only you can wash their cat", "Mochi")).to.equal(
				"portrait:Mochi"
			)
		end)

		it(
			"shows each crate's own picture and the icon the server named (popRight, issue 3892)",
			function()
				local function on(_flag: string): boolean
					return true
				end
				local function pic(text: string, icon: string?): string
					local p = ToastRules.pictureOf(text, icon, function()
						return false
					end, on)
					return if p then p.name else "none"
				end
				expect(pic("Ginger left you a crate!")).to.equal("CrateBubble")
				expect(pic("Your gift crate is here! Thank you for joining us")).to.equal(
					"CrateGift"
				)
				expect(pic("You got a Royal Crate!")).to.equal("CrateRoyal")
				expect(pic("Snow Crate!", "CrateSnow")).to.equal("CrateSnow")
				expect(pic("Welcome back! A free Bubble Crate is waiting in your Pets.")).to.equal(
					"CrateBubble"
				)
				expect(pic("A free crate is by your tub.", "CrateRoyal")).to.equal("CrateRoyal")
				expect(pic("CatPass level 1! A reward waits.", "CatPassTicket")).to.equal(
					"CatPassTicket"
				)
				expect(pic("+40 coins", "Gift")).to.equal("Coins")
			end
		)

		it("keeps the first crate's line off an open crate window (popRight)", function()
			local line = ToastRules.FIRST_CRATE
			expect(ToastRules.needless(line, true, true)).to.equal(true)
			expect(ToastRules.needless(line, false, true)).to.equal(false)
			expect(ToastRules.needless(line, true, false)).to.equal(false)
			expect(ToastRules.needless("Ginger left you a crate!", true, true)).to.equal(false)
		end)

		it(
			"keeps the first crate's line off a claim that showed the crate (cratePopOnce, issue 4137)",
			function()
				-- the Daily card's claim names the crate: its pop up is the one pop up
				expect(ToastRules.crateClaim("Day 1: Royal Crate!", "info", true)).to.equal(true)
				expect(ToastRules.crateClaim("Day 4: 2 crates!", "info", true)).to.equal(true)
				expect(ToastRules.crateClaim("Day 3: 3 Catnip Bubble Bombs!", "info", true)).to.equal(
					false
				)
				expect(ToastRules.crateClaim("Ginger left you a crate!", "info", false)).to.equal(
					false
				)
				expect(ToastRules.crateClaim(ToastRules.FIRST_CRATE, "info", true)).to.equal(false)
				expect(ToastRules.crateClaim("Day 1: Royal Crate!", "warning", true)).to.equal(
					false
				)
				-- just after such a claim the line stays away; later, with no claim, or with the switch off it shows
				expect(ToastRules.firstCrateDue(0.4, true)).to.equal(false)
				expect(ToastRules.firstCrateDue(ToastRules.ONCE_WINDOW, true)).to.equal(false)
				expect(ToastRules.firstCrateDue(ToastRules.ONCE_WINDOW + 1, true)).to.equal(true)
				expect(ToastRules.firstCrateDue(math.huge, true)).to.equal(true)
				expect(ToastRules.firstCrateDue(0.4, false)).to.equal(true)
				expect(ToastRules.ONCE_WAIT < ToastRules.ONCE_WINDOW).to.equal(true)
			end
		)

		it(
			"keeps the first crate's line off a special visitor's crate (visitorPopOnce, issue 4281)",
			function()
				-- the line SpaService sends, for every special cat: it is the one pop up and shows the crate
				for _, name in CatRules.specialsFor(true) do
					local text = `{CatRules.displayName(name)} left you a crate!`
					expect(ToastRules.visitorCrate(text, "info")).to.equal(true)
					expect(ToastRules.popOf(text, "info")).to.be.ok()
					local picture = ToastRules.pictureOf(text, nil, function()
						return true
					end, function(flag)
						return flag == ToastRules.RIGHT_FLAG
					end)
					expect(picture and picture.kind).to.equal("icon")
					expect(picture and picture.name).to.equal(
						CrateRules.icon("normal", function(flag)
							return flag == ToastRules.RIGHT_FLAG
						end)
					)
				end
				expect(ToastRules.visitorCrate(ToastRules.FIRST_CRATE, "info")).to.equal(false)
				expect(ToastRules.visitorCrate("Day 1: Royal Crate!", "info")).to.equal(false)
				expect(ToastRules.visitorCrate("Sherbet left you a crate!", "warning")).to.equal(
					false
				)
			end
		)

		it("shows one pop up for a crate, whoever gave it (crateOneLine, issue 4364)", function()
			-- the text of every notice that gives a pet crate, as its service sends it
			local gives = {
				"A crate is yours! Tap it to open", -- CrateShopService
				"3 crates are yours! Tap one to open",
				FreeRewardRules.playText(true), -- FreeRewardService
				FreeRewardRules.playText(false),
				ReturnGiftRules.NOTICE,
				"Your gift crate is here! Thank you for joining us", -- GiftService
				"A gift crate is yours! Thank you for joining us",
				"Snow Crate!", -- BellService
				QuestRules.noticeText({}, true, "Garden Crate") :: string, -- QuestService
				"Day 1: Royal Crate!", -- the Daily card
				"Sherbet left you a crate!", -- SpaService
			}
			for _, text in gives do
				expect(ToastRules.crateNotice(text, "info")).to.equal(true)
			end
			expect(ToastRules.crateNotice(ToastRules.FIRST_CRATE, "info")).to.equal(false)
			expect(ToastRules.crateNotice("No crate to open", "warning")).to.equal(false)
			expect(ToastRules.crateNotice("Decor Crate is yours! Open it in Crates", "info")).to.equal(
				false
			)
			expect(ToastRules.crateNotice("+40 coins", "info")).to.equal(false)
		end)

		it("says a crate is in Pets where none stands in the spa (crateOneLine)", function()
			local function only(...: string): (string) -> boolean
				local list = { ... }
				return function(flag: string): boolean
					return table.find(list, flag) ~= nil
				end
			end
			local both = only(ToastRules.LINE_FLAG, "crateMenu")
			local function sub(text: string, isOn: (string) -> boolean): string
				local pop = ToastRules.popOf(text, "info", isOn)
				return if pop then pop.sub else "none"
			end
			expect(sub("A crate is yours! Tap it to open", both)).to.equal("Open it in Pets")
			expect(sub("3 crates are yours! Tap one to open", both)).to.equal("Open them in Pets")
			-- with a crate still standing in the spa, or the switch off, the old words
			local old = "It's waiting on your spa floor"
			expect(sub("A crate is yours! Tap it to open", only(ToastRules.LINE_FLAG))).to.equal(
				old
			)
			expect(sub("A crate is yours! Tap it to open", only("crateMenu"))).to.equal(old)
			expect(ToastRules.crateInPets(both)).to.equal(true)
			expect(ToastRules.crateInPets(nil)).to.equal(false)
			expect(string.find(FreeRewardRules.playText(true), "tub", 1, true)).to.equal(nil)
		end)

		it("shows a spa supply's picture for a supply reward (issue 1615)", function()
			local function pic(text: string): string
				local p = ToastRules.pictureOf(text, nil, function()
					return false
				end)
				return if p then `{p.kind}:{p.name}` else "none"
			end
			expect(pic("Quests done! +50 coins. +2 Bubble Shampoo")).to.equal("icon:SupplyShampoo")
			expect(pic("Day 5: 300 coins! +1 Catnip Bubble Bomb")).to.equal("icon:SupplyBomb")
			expect(pic("Common half: 500 coins, +5 Silk Ribbons")).to.equal("icon:SupplyRibbon")
			expect(pic("Weekly crate! +3 Speedy Soap")).to.equal("icon:Crate")
			expect(pic("The Silk bow is yours")).to.equal("icon:Bow")
		end)

		it(
			"shows the 2x coins picture the server names for claimed 2x time (issue 4931)",
			function()
				local function none(): boolean
					return false
				end
				local boost = "30 min of 2x coins!"
				local named = ToastRules.pictureOf(boost, "ShopCoins2x", none)
				expect(named and named.name).to.equal("ShopCoins2x")
				local plain = ToastRules.pictureOf("+500 coins!", "Coins", none)
				expect(plain and plain.name).to.equal("Coins")
			end
		)

		it(
			"shows each look a Cosmetic Crate gives as itself, not as a gift (issue 4743)",
			function()
				local function none(): boolean
					return false
				end
				local function pic(text: string, icon: string?): string
					local p = ToastRules.pictureOf(text, icon, none)
					return if p then `{p.kind}:{p.name}` else "none"
				end
				local seen: { [string]: boolean } = {}
				local looks = 0
				for _, look in CosmeticCrateRules.LOOKS do
					local icon = CosmeticCrateRules.face(look.id).icon
					expect(pic(CosmeticCrateRules.prizeText(look.id), icon)).to.equal(`icon:{icon}`)
					expect(seen[icon]).to.equal(nil)
					seen[icon] = true
					looks += 1
				end
				expect(looks).to.equal(13)
				-- coins, and what is no look, as before
				for _, rarity in CosmeticCrateRules.RARITIES do
					local paid = CosmeticCrateRules.prizeText(CosmeticCrateRules.coinPrize(rarity))
					expect(pic(paid, "Coins")).to.equal("icon:Coins")
				end
				expect(pic("Fish Rug is yours!", "ShopBuildFishRug")).to.equal(
					"icon:ShopBuildFishRug"
				)
				expect(pic("The Sponge is yours!", "Coins")).to.equal("icon:Gift")
				expect(pic("The Sponge is yours!", nil)).to.equal("icon:Gift")
			end
		)

		it("makes the big popup only for rewards worth stopping for", function()
			local pet = ToastRules.popOf("You got Clover! Common, +5% on your tips", nil)
			expect(pet and pet.title).to.equal("You got Clover!")
			expect(pet and pet.sub).to.equal("Common, +5% on your tips")
			local crate = ToastRules.popOf("A crate is yours! Tap it to open", nil)
			expect(crate and crate.title).to.equal("A crate is yours!")
			expect(crate and crate.sub).to.equal("It's waiting on your spa floor")
			local day = ToastRules.popOf("Day 3: 120 coins!", nil)
			expect(day and day.title).to.equal("Day 3:")
			expect(day and day.sub).to.equal("120 coins!")
			local bow = ToastRules.popOf("The Silk bow is yours", nil)
			expect(bow and bow.title).to.equal("The Silk bow is yours")
			expect(bow and bow.sub).to.equal("")
			expect(ToastRules.popOf("Clover is star 2", nil) ~= nil).to.equal(true)
			expect(ToastRules.popOf("+40 coins", nil)).to.equal(nil)
			expect(ToastRules.popOf("Second Tub is ready!", nil)).to.equal(nil)
			expect(ToastRules.popOf("No crate to open", "warning")).to.equal(nil)
			expect(ToastRules.popOf("Join the group to get Starcoat", "warning")).to.equal(nil)
			local LiveFlags = require(
				game:GetService("ReplicatedStorage")
					:WaitForChild("Shared")
					:WaitForChild("LiveFlags")
			)
			expect(LiveFlags.OFF_BY_DEFAULT[ToastRules.POP_FLAG]).to.equal(true)
		end)
	end)
end
