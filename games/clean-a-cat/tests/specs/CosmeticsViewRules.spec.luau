--!strict
return function()
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CosmeticCrateRules =
		require(game:GetService("ReplicatedStorage").Shared.CosmeticCrateRules)
	local CosmeticsViewRules =
		require(game:GetService("ReplicatedStorage").Shared.CosmeticsViewRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local PassWearRules = require(game:GetService("ReplicatedStorage").Shared.PassWearRules)

	local SEASON_ONE = CatPassRules.SEASONS[1].startsAt -- a look of its own is listed then, whatever day it is now
	local wear: PassWearRules.State = {
		owned = { outfit = { "BowTie", "SantaHat", "TopHat" }, theme = { "Mint" } },
		wear = { outfit = "SantaHat" },
	}

	describe("CosmeticsViewRules (cosmeticsMenu, issue 2195)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CosmeticsViewRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CosmeticsViewRules.FLAG]).to.equal(true)
		end)

		it("shows every item of a tab: the one on first, then owned, then locked", function()
			local tiles = CosmeticsViewRules.tiles("outfit", wear, false, nil, nil, SEASON_ONE)
			-- (looksPacks) a pack's outfits show only once owned, and (issue 4769) another season's
			local later = 0
			for _, id in PassWearRules.ITEMS.outfit do
				if not CatPassRules.listed(id, SEASON_ONE) then
					later += 1
				end
			end
			expect(later).to.equal(4)
			expect(#tiles).to.equal(
				#PassWearRules.ITEMS.outfit - #PassWearRules.PACK.outfit - later
			)
			expect(tiles[1].id).to.equal("SantaHat")
			expect(tiles[1].state).to.equal("on")
			expect(tiles[2].state).to.equal("owned")
			expect(tiles[3].state).to.equal("owned")
			expect(tiles[4].state).to.equal("locked")
			expect(tiles[#tiles].state).to.equal("locked")
		end)

		it("shows a built wall look only once built, with its Shop picture (wallLooks)", function()
			for _, tile in CosmeticsViewRules.tiles("theme", nil, true) do
				expect(tile.id ~= "BubbleWallpaper").to.equal(true)
			end
			local built: PassWearRules.State = {
				owned = { outfit = {}, theme = { "BubbleWallpaper" } },
				wear = { theme = "BubbleWallpaper" },
			}
			local tiles = CosmeticsViewRules.tiles("theme", built, true)
			expect(tiles[1].id).to.equal("BubbleWallpaper")
			expect(tiles[1].state).to.equal("on")
			expect(tiles[1].icon).to.equal("ShopBuildBubbleWallpaper")
			expect(tiles[1].luck).to.equal(nil) -- a build's look adds no luck
			expect(CosmeticsViewRules.ask(tiles[1])).to.equal(PassWearRules.NONE)
		end)

		it(
			"gives a spa look the crate's own rarity, and none where there is none (decorRarity)",
			function()
				local function rarity(kind: string, id: string): string?
					return CosmeticsViewRules.rarityOf({ kind = kind, id = id } :: any)
				end
				for _, list in { CosmeticCrateRules.LOOKS, CosmeticCrateRules.DECOR } do
					for _, entry in list do
						expect(rarity("theme", entry.id)).to.equal(entry.rarity)
					end
				end
				for _, id in PassWearRules.PATTERN.theme do
					expect(rarity("theme", id)).to.equal(CosmeticCrateRules.rarityOf("Hearts"))
				end
				expect(rarity("theme", "Mint")).to.equal(nil)
				expect(rarity("outfit", "SantaHat")).to.equal(nil) -- Spa decor only
			end
		)

		it("locks everything with no state from the server", function()
			for _, tile in CosmeticsViewRules.tiles("theme", nil, true) do
				expect(tile.state).to.equal("locked")
				expect(CosmeticsViewRules.ask(tile)).to.equal(nil)
			end
		end)

		it(
			"asks to take off the one on, to put on an owned one, nothing for a locked one",
			function()
				local tiles = CosmeticsViewRules.tiles("outfit", wear, false)
				expect(CosmeticsViewRules.ask(tiles[1])).to.equal(PassWearRules.NONE)
				expect(CosmeticsViewRules.ask(tiles[2])).to.equal(tiles[2].id)
				expect(CosmeticsViewRules.ask(tiles[#tiles])).to.equal(nil)
			end
		)

		it("shows where a locked item comes from, with the bell price for the shop's", function()
			for _, tile in CosmeticsViewRules.tiles("outfit", nil, false) do
				if PassWearRules.isChristmas("outfit", tile.id) then
					expect(tile.from).to.equal(CosmeticsViewRules.BELL_ICON)
					expect(tile.fromText).to.be.ok()
					expect(tile.icon).to.equal(`Bells{tile.id}`)
				else
					expect(tile.from).to.equal(CosmeticsViewRules.PASS_ICON)
					expect(tile.fromText).to.equal(nil)
					expect(tile.icon).to.equal(`Outfit{tile.id}`)
				end
			end
		end)

		it(
			"points every Winter Bells look and the star at the Cosmetic Crate (issue 4743)",
			function()
				local shards = function(_id: string): number?
					return 120
				end
				local seen = 0
				for _, kind in PassWearRules.KINDS do
					for _, tile in
						CosmeticsViewRules.tiles(kind, nil, false, shards, false, nil, true)
					do
						local crated = CosmeticCrateRules.lookOf(tile.id) ~= nil
						expect(tile.from == CosmeticCrateRules.ICON).to.equal(crated)
						if crated then
							seen += 1
							expect(tile.fromText).to.equal(nil)
							expect(CosmeticsViewRules.action(tile).word).to.equal("Crate")
							expect(CosmeticsViewRules.says(tile)).to.equal(
								`{tile.say}, locked. From a Cosmetic Crate`
							)
						end
					end
				end
				expect(seen).to.equal(#CosmeticCrateRules.LOOKS)
			end
		)

		it("points the Winter Bells items at the snow globe while eventGacha is on", function()
			local shards = function(id: string): number?
				return if id == "ElfHat" then 120 else nil
			end
			for _, tile in CosmeticsViewRules.tiles("outfit", nil, false, shards) do
				if tile.id == "ElfHat" then
					expect(tile.from).to.equal(CosmeticsViewRules.SHARD_ICON)
					expect(tile.fromText).to.equal("120")
				elseif PassWearRules.isChristmas("outfit", tile.id) then
					expect(tile.from).to.equal(CosmeticsViewRules.GLOBE_ICON)
					expect(tile.fromText).to.equal(nil)
				else
					expect(tile.from).to.equal(CosmeticsViewRules.PASS_ICON)
				end
			end
		end)

		it("marks the luck only on what counts, and only with collectionBonus on", function()
			local byId = {}
			for _, tile in CosmeticsViewRules.tiles("outfit", wear, true) do
				byId[tile.id] = tile
			end
			expect(byId.BowTie.luck).to.equal("+0.4%") -- free track
			expect(byId.SantaHat.luck).to.equal("+0.4%") -- Winter Bells
			expect(byId.TopHat.luck).to.equal(nil) -- paid track: looks only
			for _, tile in CosmeticsViewRules.tiles("outfit", wear, false) do
				expect(tile.luck).to.equal(nil)
			end
		end)

		it(
			"shows no luck chip on a Winter Bells item won from Robux, so the chips match the bonus (issue 2258)",
			function()
				local CollectionRules =
					require(game:GetService("ReplicatedStorage").Shared.CollectionRules)
				local paid: PassWearRules.State = {
					owned = wear.owned,
					wear = wear.wear,
					paid = { "SantaHat" },
				}
				local chips = 0
				for _, tile in CosmeticsViewRules.tiles("outfit", paid, true) do
					if tile.id == "SantaHat" then
						expect(tile.luck).to.equal(nil)
						expect(tile.state).to.equal("on") -- still owned and worn
						expect(CosmeticsViewRules.ask(tile)).to.equal(PassWearRules.NONE)
					elseif tile.id == "BowTie" then
						expect(tile.luck).to.equal("+0.4%")
					end
					if tile.state ~= "locked" and tile.luck then
						chips += 1
					end
				end
				-- the server's count for the same save: the bells hat from Robux and the paid track hat do not count
				local count = CollectionRules.count(
					{ "SantaHat" },
					{ items = { ["outfit:BowTie"] = true, ["outfit:TopHat"] = true } },
					{ SantaHat = "robux" }
				)
				expect(chips).to.equal(count)
				-- a state from an older server has no paid list: the hat keeps its chip
				for _, tile in CosmeticsViewRules.tiles("outfit", wear, true) do
					if tile.id == "SantaHat" then
						expect(tile.luck).to.equal("+0.4%")
					end
				end
			end
		)

		it("tops the window with the bonus, or the count owned with the switch off", function()
			local top = CosmeticsViewRules.top(true, 2, wear)
			expect(top.now).to.equal("+0.8%")
			expect(top.next).to.equal(3)
			local plain = CosmeticsViewRules.top(false, nil, wear)
			expect(plain.now).to.equal("4")
			expect(plain.next).to.equal(nil)
		end)

		it(
			"(petAccessories, issue 2995) adds an Accessories tab of face and back tiles with the switch on",
			function()
				expect(#CosmeticsViewRules.tabsNow(false)).to.equal(2)
				local tabs = CosmeticsViewRules.tabsNow(true)
				expect(#tabs).to.equal(3)
				expect(tabs[2].kind).to.equal(CosmeticsViewRules.ACCESSORY_TAB)
				local dressed: PassWearRules.State = {
					owned = {
						outfit = {},
						theme = {},
						face = { "RoundSpecs", "SnowGoggles" },
						back = { "CozyCape" },
					},
					wear = { back = "CozyCape" },
				}
				local tiles =
					CosmeticsViewRules.tabTiles(tabs[2], dressed, false, nil, nil, SEASON_ONE)
				local kinds: { [string]: number } = {}
				for _, tile in tiles do
					kinds[tile.kind] = (kinds[tile.kind] or 0) + 1
					if tile.id == "CozyCape" then
						expect(tile.state).to.equal("on")
						expect(CosmeticsViewRules.ask(tile)).to.equal(PassWearRules.NONE)
					end
				end
				-- owned pack pieces and the Winter Bells goggles show; the cape is worn
				expect(kinds.face).to.equal(2)
				expect(kinds.back).to.equal(1)
			end
		)

		it(
			"(looksEasy, issue 3602) says what a tap does, filters to Mine and counts what is owned",
			function()
				local wear: PassWearRules.State = {
					owned = {
						outfit = {},
						theme = { "Mint" },
						face = { "RoundSpecs", "SnowGoggles" },
						back = {},
					},
					wear = { theme = "Mint", face = "RoundSpecs" },
				}
				local walls = CosmeticsViewRules.tiles("theme", wear, false)
				local on = walls[1]
				expect(on.state).to.equal("on")
				expect(CosmeticsViewRules.action(on).word).to.equal("Remove")
				expect(CosmeticsViewRules.action(on).tone).to.equal("on")
				local locked = walls[#walls]
				expect(locked.state).to.equal("locked")
				expect(CosmeticsViewRules.action(locked).tone).to.equal("locked")
				local tab = CosmeticsViewRules.tabsNow(true)[2]
				local face = CosmeticsViewRules.tabTiles(tab, wear, false, nil)
				for _, tile in face do
					local action = CosmeticsViewRules.action(tile)
					if tile.id == "RoundSpecs" then
						expect(action.word).to.equal("Take off")
					elseif tile.id == "SnowGoggles" then
						expect(action.word).to.equal("Wear")
						expect(action.tone).to.equal("go")
					end
				end
				local mine = CosmeticsViewRules.filter(walls, "mine")
				expect(#mine).to.equal(1)
				expect(#CosmeticsViewRules.filter(walls, "all")).to.equal(#walls)
				local status = CosmeticsViewRules.status(walls)
				expect(status.owned).to.equal(1)
				expect(status.total).to.equal(#walls)
				expect(#status.on).to.equal(1)
				expect(CosmeticsViewRules.status({}).say).to.equal("Nothing on. 0 of 0 owned")
			end
		)
	end)
	it("(shortEvery, issue 4017) marks only the coin looks the player cannot buy yet", function()
		local looks = CosmeticsViewRules.tiles("theme", nil, false, nil, true, SEASON_ONE)
		CosmeticsViewRules.markShort(looks, 1500)
		local seen: { [string]: string } = {}
		for _, tile in looks do
			seen[tile.id] = CosmeticsViewRules.action(tile).tone
		end
		expect(seen.CandyStripes).to.equal("buy")
		expect(seen.PicnicPlaid).to.equal("buy")
		expect(seen.Diamonds).to.equal("short")
		expect(seen.PawPrints).to.equal("short")
		expect(seen.Mint).to.equal("locked")
		CosmeticsViewRules.markShort(looks, 4000) -- enough now: green again
		for _, tile in looks do
			expect(tile.short).to.equal(nil)
		end
	end)
	describe("Spa decor window (spaDecorTab, issues 3724 and 3768)", function()
		local tiles = {
			outfit = CosmeticsViewRules.tiles("outfit", wear, false),
			theme = CosmeticsViewRules.tiles("theme", wear, false),
		}
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CosmeticsViewRules.SPA_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CosmeticsViewRules.SPA_FLAG]).to.equal(true)
		end)

		it("takes the spa looks out of Looks only with the switch on", function()
			local off = CosmeticsViewRules.tabsIn(CosmeticsViewRules.WINDOW, true, false, tiles)
			expect(#off).to.equal(#CosmeticsViewRules.tabsNow(true))
			expect(#CosmeticsViewRules.tabsIn(CosmeticsViewRules.SPA_WINDOW, true, false, tiles)).to.equal(
				0
			)
			local on = CosmeticsViewRules.tabsIn(CosmeticsViewRules.WINDOW, true, true, tiles)
			for _, tab in on do
				expect(tab.kind).never.to.equal(PassWearRules.THEME)
			end
			expect(#on).to.equal(#off - 1)
		end)

		it("groups every spa look into exactly one group tab, empty groups left out", function()
			local groups =
				CosmeticsViewRules.tabsIn(CosmeticsViewRules.SPA_WINDOW, true, true, tiles)
			expect(#groups > 0).to.equal(true)
			local total = 0
			for _, group in groups do
				local inGroup = CosmeticsViewRules.tilesOf(tiles, group.kind)
				expect(#inGroup > 0).to.equal(true)
				expect(group.icon).to.equal(inGroup[1].icon)
				total += #inGroup
			end
			expect(total).to.equal(#tiles.theme)
			expect(#CosmeticsViewRules.tilesOf(tiles, "outfit")).to.equal(#tiles.outfit)
		end)

		it(
			"puts the counter, lights, roof and holiday looks in their own groups and sign trims in Sign",
			function()
				local function tileOf(kind: string, id: string): CosmeticsViewRules.Tile
					return { kind = kind, id = id, icon = "", say = id, state = "owned", from = "" }
				end
				expect(CosmeticsViewRules.groupOf(tileOf("theme", "GingerbreadCounter"))).to.equal(
					"counter"
				)
				expect(CosmeticsViewRules.groupOf(tileOf("theme", "StringLights"))).to.equal(
					"lights"
				)
				expect(CosmeticsViewRules.groupOf(tileOf("theme", "SnowyRoof"))).to.equal("roof")
				expect(CosmeticsViewRules.groupOf(tileOf("theme", "Wreath"))).to.equal("holiday")
				expect(CosmeticsViewRules.groupOf(tileOf("theme", "Mint"))).to.equal("walls")
				expect(CosmeticsViewRules.groupOf(tileOf("signFlowers", "signFlowers"))).to.equal(
					"sign"
				)
			end
		)
	end)
	describe("Looks owned only (looksOwned, issue 3921)", function()
		local mine: PassWearRules.State = {
			owned = { outfit = { "BowTie", "SantaHat" }, theme = { "Mint" } },
			wear = { outfit = "SantaHat" },
		}
		local tiles = {
			outfit = CosmeticsViewRules.tiles("outfit", mine, false),
			theme = CosmeticsViewRules.tiles("theme", mine, false, nil, true),
		}

		it("ships behind switches that start off", function()
			for _, flag in { CosmeticsViewRules.LOOKS_OWNED_FLAG, CosmeticsViewRules.BARE_FLAG } do
				expect(table.find(LiveFlags.KEYS, flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
			end
		end)

		it("keeps only the worn and owned looks, in order", function()
			local shown = CosmeticsViewRules.tilesOf(tiles, "outfit", false, true)
			expect(#shown).to.equal(2)
			expect(shown[1].id).to.equal("SantaHat")
			expect(shown[2].id).to.equal("BowTie")
			expect(#CosmeticsViewRules.tilesOf(tiles, "accessory", false, true)).to.equal(0)
		end)

		it("lists every look with the switch off", function()
			expect(#CosmeticsViewRules.tilesOf(tiles, "outfit", false, false)).to.equal(
				#tiles.outfit
			)
		end)

		it("keeps a coin wallpaper on sale, which only this window sells", function()
			local buys = 0
			for _, tile in CosmeticsViewRules.tilesOf(tiles, "theme", false, true) do
				if tile.state == "locked" then
					expect(CosmeticsViewRules.buy(tile)).to.equal(tile.id)
					buys += 1
				end
			end
			expect(buys > 0).to.equal(true)
		end)
	end)
	describe("Spa decor owned only (decorOwned, issue 3835)", function()
		local PatternLookRules =
			require(game:GetService("ReplicatedStorage").Shared.PatternLookRules)
		local mine: PassWearRules.State = {
			owned = { theme = { "Mint", "SnowyRoof" } },
			wear = { theme = "Mint" },
		}
		local tiles = { theme = CosmeticsViewRules.tiles("theme", mine, false, nil, true) }
		local function spaTabs(ownedOnly: boolean?)
			return CosmeticsViewRules.tabsIn(
				CosmeticsViewRules.SPA_WINDOW,
				true,
				true,
				tiles,
				ownedOnly
			)
		end

		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CosmeticsViewRules.OWNED_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CosmeticsViewRules.OWNED_FLAG]).to.equal(true)
		end)

		it(
			"lists no locked look outside the Shop tab, and hides groups with nothing owned",
			function()
				local shopKind = CosmeticsViewRules.DECOR_PREFIX
					.. CosmeticsViewRules.SHOP_GROUP.key
				local count = 0
				for _, tab in spaTabs(true) do
					local inTab = CosmeticsViewRules.tilesOf(tiles, tab.kind, true)
					expect(#inTab > 0).to.equal(true)
					for _, tile in inTab do
						if tab.kind == shopKind then
							expect(tile.state).to.equal("locked")
							expect(tile.from).to.equal(PatternLookRules.COIN_ICON)
						else
							expect(tile.state).never.to.equal("locked")
							count += 1
						end
					end
				end
				expect(count).to.equal(2) -- Mint (walls) and the Snowy roof (roof)
				for _, tab in spaTabs(true) do
					expect(tab.kind).never.to.equal(CosmeticsViewRules.DECOR_PREFIX .. "counter")
				end
			end
		)

		it(
			"puts the coin wallpapers not bought yet in a last Shop tab, only with the switch on",
			function()
				local on = spaTabs(true)
				local shopKind = CosmeticsViewRules.DECOR_PREFIX
					.. CosmeticsViewRules.SHOP_GROUP.key
				expect(on[#on].kind).to.equal(shopKind)
				expect(on[#on].icon).to.equal(CosmeticsViewRules.SHOP_ICON)
				local sold = 0
				for _, id in PatternLookRules.IDS do
					sold += if PatternLookRules.sold(id) then 1 else 0 -- (moreWalls) off here
				end
				expect(#CosmeticsViewRules.tilesOf(tiles, shopKind, true)).to.equal(sold)
				for _, tab in spaTabs(false) do
					expect(tab.kind).never.to.equal(shopKind)
				end
				expect(#CosmeticsViewRules.tilesOf(tiles, shopKind, false)).to.equal(0)
			end
		)

		it(
			"shows no tab at all with nothing owned and no shop, and has pictures for that",
			function()
				local none = { theme = CosmeticsViewRules.tiles("theme", nil, false, nil, false) }
				expect(
					#CosmeticsViewRules.tabsIn(
						CosmeticsViewRules.SPA_WINDOW,
						true,
						true,
						none,
						true
					)
				).to.equal(0)
				expect(#CosmeticsViewRules.emptyPictures() >= 2).to.equal(true)
			end
		)
	end)
end
