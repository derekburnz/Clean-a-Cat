--!strict
-- PreloadRules (switch firstPreload, issue 1183): the order the first session's pictures load in, and the opening's
-- pictures it keeps drawn so their first real draw is never blank.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Preload = require(Shared:WaitForChild("PreloadRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local icons = { Star = "s", Coins = "c", Zed = "z", Sponge = "", Paw = "s" }
	local portraits =
		{ Suds = "suds", Midas = "midas", Inky = "inky", Inky_Dirty1 = "dirty", Abby = "abby" }

	describe("Preload", function()
		it(
			"loads the opening's portraits, then icons by name, then clean cats, with no blanks or repeats",
			function()
				local list = Preload.order(icons, portraits)
				expect(table.concat(list, ",")).to.equal("suds,midas,c,s,z,abby,inky")
			end
		)

		it("loads only the preferred cats ahead, in their order, CATS at most", function()
			local list = Preload.order(icons, portraits, { "Inky", "Nobody", "Suds", "Abby" })
			-- Suds is already in; a cat with no picture is skipped; Midas (a pet) loads as the opening's own
			expect(table.concat(list, ",")).to.equal("suds,midas,c,s,z,inky,abby")
			local many: { [string]: string } = {}
			local names: { string } = {}
			for index = 1, Preload.CATS + 20 do
				many[`Cat{index}`] = `id{index}`
				table.insert(names, `Cat{index}`)
			end
			local capped = Preload.order({}, many, names)
			expect(#capped).to.equal(Preload.CATS)
			expect(capped[1]).to.equal("id1")
			expect(capped[Preload.CATS]).to.equal(`id{Preload.CATS}`)
			expect(#Preload.order({}, many, {})).to.equal(0)
		end)

		it(
			"keeps the opening's portraits and card icons drawn, with no blanks or repeats",
			function()
				local list = Preload.warmList(icons, portraits)
				expect(table.concat(list, ",")).to.equal("suds,midas,s,c")
			end
		)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Preload.FLAG]).to.equal(true)
		end)

		it("(shopOnly, issue 2314) loads and keeps warm the Shop's pictures first", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Preload.SHOP_FLAG]).to.equal(true)
			local shopIcons = { ShopCoins2x = "two", Crate = "crate", Star = "s", Zed = "z" }
			local list = Preload.order(shopIcons, portraits, {}, true)
			expect(table.concat(list, ",")).to.equal("suds,midas,two,crate,s,z")
			local warm = Preload.warmList(shopIcons, portraits, true)
			expect(table.find(warm, "two") ~= nil).to.equal(true)
			expect(table.find(warm, "crate") ~= nil).to.equal(true)
			expect(table.find(Preload.warmList(shopIcons, portraits), "two")).to.equal(nil)
			for _, name in Preload.SHOP_ICONS do
				expect(type(name)).to.equal("string")
			end
		end)

		it("(issue 4753) leaves the one page Shop's pictures out until that page asks", function()
			local withCards = { ShopCardCoins2x = "big two", Zed = "z" }
			local list = Preload.order(withCards, portraits, {})
			expect(table.concat(list, ",")).to.equal("suds,midas,z")
			list = Preload.order(withCards, portraits, {}, false, false, true)
			expect(table.concat(list, ",")).to.equal("suds,midas,big two,z")
			local Icons = require(
				game:GetService("StarterPlayer")
					:WaitForChild("StarterPlayerScripts")
					:WaitForChild("Client")
					:WaitForChild("UI")
					:WaitForChild("HUD")
					:WaitForChild("Icons")
			) :: any
			expect(#Preload.SHOP_CARDS).to.equal(14)
			for _, name in Preload.SHOP_CARDS do
				expect(string.match(Icons.IMAGES[name] or "", "^rbxassetid://%d+$") ~= nil).to.equal(
					true
				)
			end
		end)

		it(
			"(hudDeclutter, issue 2713) loads and keeps warm the HUD's own pictures first",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Preload.HUD_FLAG]).to.equal(true)
				local hudIcons = { Quests = "q", CatPassTicket = "", Star = "s", Aaa = "a" }
				local list = Preload.order(hudIcons, portraits, {}, false, true)
				expect(table.concat(list, ",")).to.equal("suds,midas,q,a,s")
				local warm = Preload.warmList(hudIcons, portraits, false, true)
				expect(table.find(warm, "q") ~= nil).to.equal(true)
				expect(table.find(Preload.warmList(hudIcons, portraits), "q")).to.equal(nil)
				-- off: the order is as before
				expect(table.concat(Preload.order(hudIcons, portraits, {}), ",")).to.equal(
					"suds,midas,a,q,s"
				)
			end
		)
		it(
			"loads the windows' other clean portraits, then the pets' whole pictures, once each (windowPreload)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Preload.WINDOW_FLAG]).to.equal(true)
				local all = {
					Suds = "suds",
					Inky = "inky",
					Inky_Dirty1 = "dirty",
					Abby = "abby",
					Clover = "clover",
					PetWhole_Clover = "wclover",
					PetWhole_Ant = "want",
					Blank = "",
					Twin = "abby",
				}
				local list = Preload.windowList(all, { suds = true, inky = true })
				expect(table.concat(list, ",")).to.equal("abby,clover,want,wclover")
				expect(#Preload.windowList(all, {
					abby = true,
					clover = true,
					want = true,
					wclover = true,
					suds = true,
					inky = true,
				})).to.equal(0)
			end
		)

		it(
			"(hudReady, issue 3872) names every HUD picture once and holds for a while only",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Preload.READY_FLAG]).to.equal(true)
				local list =
					Preload.hudList({ Shop = "s", Coins = "c", Gift = "", Pets = "s", Zed = "z" })
				expect(table.concat(list, ",")).to.equal("s,c")
				expect(Preload.hudHeld(false, 1)).to.equal(true)
				expect(Preload.hudHeld(true, 1)).to.equal(false)
				expect(Preload.hudHeld(false, Preload.HUD_HOLD)).to.equal(false) -- never stuck
			end
		)

		it(
			"(skipNow, issue 4178) Skip ends the HUD's hold, and the world goes before the menus",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Preload.NOW_FLAG]).to.equal(true)
				expect(Preload.hudHeld(false, 1, true)).to.equal(false) -- skipped: the buttons show now
				expect(Preload.hudHeld(false, 1, false)).to.equal(true)
				-- not loaded yet: the preload waits, but never past the cap
				expect(Preload.worldHad(false, 0, nil, 1)).to.equal(false)
				expect(Preload.worldHad(false, 40, nil, Preload.WORLD_CAP)).to.equal(true)
				-- loaded with downloads left: it waits for them, WORLD_TURN at most
				expect(Preload.worldHad(true, 40, 0.5, 3)).to.equal(false)
				expect(Preload.worldHad(true, 40, Preload.WORLD_TURN, 9)).to.equal(true)
				-- loaded and nothing left, or a queue that cannot be read: at once
				expect(Preload.worldHad(true, 0, 0, 2)).to.equal(true)
				expect(Preload.worldHad(true, nil, 0, 2)).to.equal(true)
				expect(Preload.worldHad(true, 40, 0.5, 0 / 0)).to.equal(true) -- a broken clock never holds it
			end
		)

		it("(shopScroll, issue 5176) names the Shop page's lower pictures, each once", function()
			local CatPassRules = require(Shared:WaitForChild("CatPassRules")) :: any
			local shop =
				{ ShopCardCoins2x = "two", ShopCardThankYou = "", PreviewPet_RoyalPack = "royal" }
			expect(table.concat(Preload.pageList(shop, 0), ",")).to.equal("two,royal") -- between seasons
			local season = CatPassRules.SEASONS[1]
			local list = Preload.pageList(shop, season.startsAt)
			expect(#list > 2).to.equal(true) -- and what the season's paid track shows
			local seen: { [string]: boolean } = {}
			for _, id in list do
				expect(id ~= "" and not seen[id]).to.equal(true)
				seen[id] = true
			end
		end)

		it("fetches a player's face at the Town map card's size", function()
			expect(Preload.face(42)).to.equal("rbxthumb://type=AvatarHeadShot&id=42&w=150&h=150")
		end)
	end)
end
