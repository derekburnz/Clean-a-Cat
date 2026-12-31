--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
	local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
	local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))

	local SEASON = CatPassRules.SEASONS[1]
	local NOW = SEASON.startsAt + 3600

	local function passWith(items: { string }): CatPassRules.Pass
		local pass = CatPassRules.clean(nil)
		CatPassRules.roll(pass, NOW)
		for _, key in items do
			pass.items[key] = true
		end
		return pass
	end

	local function reward(kind: string, item: string): CatPassRules.Reward
		return { kind = kind, item = item, text = item, icon = "Pets" }
	end

	describe("PassWearRules", function()
		it("knows every outfit and theme the CatPass gives, and their models", function()
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				for _, given in CatPassRules.rewards(SEASON, track) do
					if given.kind == "outfit" or given.kind == "theme" then
						expect(PassWearRules.known(given.kind, given.item or "")).to.equal(true)
					end
				end
			end
			expect(PassWearRules.asset("outfit", "BowTie")).to.equal("CleanACat_Outfit_BowTie")
			expect(PassWearRules.asset("theme", "Mint")).to.equal("CleanACat_Theme_Mint")
			expect(PassWearRules.asset("theme", "BowTie")).to.equal(nil)
			expect(PassWearRules.asset("frame", "Gold")).to.equal(nil)
			for _, kind in PassWearRules.KINDS do
				for _, item in PassWearRules.ITEMS[kind] do
					expect(PassWearRules.NAMES[item] ~= nil).to.equal(true)
					expect(item ~= PassWearRules.NONE).to.equal(true)
				end
			end
		end)

		it("puts on only what the save owns", function()
			local pass = passWith({ "outfit:BowTie", "theme:Mint" })
			expect(PassWearRules.set(pass, "outfit", "Crown")).to.equal(false)
			expect(PassWearRules.set(pass, "outfit", "Mint")).to.equal(false)
			expect(PassWearRules.set(pass, "frame", "Gold")).to.equal(false)
			expect(PassWearRules.set(pass, "outfit", "")).to.equal(false)
			expect(PassWearRules.worn(pass, "outfit")).to.equal(nil)
			expect(PassWearRules.set(pass, "outfit", "BowTie")).to.equal(true)
			expect(PassWearRules.set(pass, "outfit", "BowTie")).to.equal(false) -- no change
			expect(PassWearRules.worn(pass, "outfit")).to.equal("BowTie")
			expect(PassWearRules.worn(pass, "theme")).to.equal(nil)
			expect(PassWearRules.set(pass, "theme", "Mint")).to.equal(true)
			expect(PassWearRules.worn(pass, "theme")).to.equal("Mint")
		end)

		it("knows the Winter Bells outfits and spa looks, and not the event pet", function()
			expect(PassWearRules.known("outfit", "SantaHat")).to.equal(true)
			expect(PassWearRules.known("theme", "GingerbreadCounter")).to.equal(true)
			expect(PassWearRules.known("outfit", "Wreath")).to.equal(false)
			expect(PassWearRules.known("outfit", "Jingle")).to.equal(false)
			expect(PassWearRules.asset("outfit", "ElfHat")).to.equal("CleanACat_Outfit_ElfHat")
			expect(PassWearRules.asset("theme", "LitTree")).to.equal("CleanACat_Theme_LitTree")
			expect(#PassWearRules.CHRISTMAS.outfit).to.equal(5)
			expect(#PassWearRules.CHRISTMAS.theme).to.equal(5)
			expect(PassWearRules.outfitOf("SnowflakeCollar")).to.equal("SnowflakeCollar")
		end)

		it("puts on a Winter Bells item only through the save's bells items", function()
			local pass = passWith({ "outfit:BowTie" })
			expect(PassWearRules.set(pass, "outfit", "SantaHat")).to.equal(false) -- the switch off: no view
			local view = PassWearRules.withOwned(pass, { "SantaHat", "Wreath", "Jingle" })
			expect(PassWearRules.set(view, "outfit", "ElfHat")).to.equal(false) -- not bought
			expect(PassWearRules.set(view, "theme", "SantaHat")).to.equal(false) -- wrong kind
			expect(PassWearRules.set(view, "outfit", "SantaHat")).to.equal(true)
			expect(PassWearRules.set(view, "theme", "Wreath")).to.equal(true)
			-- the pick lands in the pass, and the pass itself never owns a Christmas item
			expect(pass.wear.outfit).to.equal("SantaHat")
			expect(pass.items["outfit:SantaHat"]).to.equal(nil)
			expect(PassWearRules.worn(view, "outfit")).to.equal("SantaHat")
			expect(PassWearRules.worn(pass, "outfit")).to.equal(nil) -- christmasEvent off: not shown
			local state = PassWearRules.state(view)
			expect(table.find(state.owned.outfit, "SantaHat") ~= nil).to.equal(true)
			expect(table.find(state.owned.outfit, "BowTie") ~= nil).to.equal(true)
			expect(state.wear.theme).to.equal("Wreath")
			expect(PassWearRules.set(view, "outfit", PassWearRules.NONE)).to.equal(true)
			expect(pass.wear.outfit).to.equal(nil)
		end)

		it("owns the advent star only once door 24 is in the save", function()
			expect(PassWearRules.known("theme", "AdventStar")).to.equal(true)
			expect(PassWearRules.known("outfit", "AdventStar")).to.equal(false)
			expect(PassWearRules.isKept("theme", "AdventStar")).to.equal(true)
			expect(PassWearRules.isKept("theme", "Mint")).to.equal(false)
			expect(PassWearRules.asset("theme", "AdventStar")).to.equal(
				"CleanACat_Theme_AdventStar"
			)
			expect(#PassWearRules.kept({})).to.equal(0)
			expect(#PassWearRules.kept({ 12, 13, 23 })).to.equal(0)
			local kept = PassWearRules.kept({ 12, 24 })
			expect(#kept).to.equal(1)
			expect(kept[1]).to.equal("AdventStar")
		end)

		it("puts the advent star on only when the save keeps it", function()
			local pass = passWith({ "theme:Mint" })
			-- not owned: no door 24, or the switch off (no view)
			expect(PassWearRules.set(pass, "theme", "AdventStar")).to.equal(false)
			local none = PassWearRules.withKept(pass, PassWearRules.kept({ 20, 21 }))
			expect(PassWearRules.set(none, "theme", "AdventStar")).to.equal(false)
			expect(table.find(PassWearRules.state(none).owned.theme, "AdventStar")).to.equal(nil)
			-- owned: door 24 opened
			local view = PassWearRules.withKept(pass, PassWearRules.kept({ 24 }))
			expect(PassWearRules.owns(view, "theme", "AdventStar")).to.equal(true)
			expect(PassWearRules.set(view, "outfit", "AdventStar")).to.equal(false) -- wrong kind
			-- worn: the pick lands in the pass, and the pass itself never owns the star
			expect(PassWearRules.set(view, "theme", "AdventStar")).to.equal(true)
			expect(pass.wear.theme).to.equal("AdventStar")
			expect(pass.items["theme:AdventStar"]).to.equal(nil)
			expect(PassWearRules.worn(view, "theme")).to.equal("AdventStar")
			expect(PassWearRules.worn(pass, "theme")).to.equal(nil) -- adventStar off: not shown
			local state = PassWearRules.state(view)
			expect(table.find(state.owned.theme, "AdventStar") ~= nil).to.equal(true)
			expect(state.wear.theme).to.equal("AdventStar")
			expect(PassWearRules.cleanState(state).wear.theme).to.equal("AdventStar")
			-- taken off
			expect(PassWearRules.set(view, "theme", PassWearRules.NONE)).to.equal(true)
			expect(pass.wear.theme).to.equal(nil)
			expect(PassWearRules.worn(view, "theme")).to.equal(nil)
		end)

		it(
			"puts the advent star on by itself only while no theme is on, beside the Winter Bells looks",
			function()
				local pass = passWith({ "theme:Mint" })
				local view = PassWearRules.withKept(
					PassWearRules.withOwned(pass, { "Wreath" }),
					{ "AdventStar" }
				)
				expect(PassWearRules.owns(view, "theme", "Wreath")).to.equal(true)
				expect(PassWearRules.putOn(view, "theme", "AdventStar")).to.equal(true)
				expect(pass.wear.theme).to.equal("AdventStar")
				expect(PassWearRules.set(view, "theme", "Mint")).to.equal(true)
				expect(PassWearRules.putOn(view, "theme", "AdventStar")).to.equal(false) -- Mint is on
				expect(pass.wear.theme).to.equal("Mint")
			end
		)

		it("lists the advent star on the outfits and themes page only once owned", function()
			local function listed(state: PassWearRules.State): boolean
				for _, column in CatPassViewRules.wardrobe(state, nil, NOW) do
					if column.bottom and column.bottom.wearItem == "AdventStar" then
						expect(column.bottom.icon).to.equal("Star")
						return true
					end
				end
				return false
			end
			local pass = passWith({ "theme:Mint" })
			expect(listed(PassWearRules.state(pass))).to.equal(false)
			expect(listed(PassWearRules.state(PassWearRules.withKept(pass, { "AdventStar" })))).to.equal(
				true
			)
		end)

		it("puts a bought item on only while nothing of its kind is on", function()
			local pass = passWith({ "outfit:BowTie" })
			local view = PassWearRules.withOwned(pass, { "KnitScarf", "SnowyRoof" })
			expect(PassWearRules.putOn(view, "theme", "SnowyRoof")).to.equal(true)
			expect(PassWearRules.putOn(view, "outfit", "KnitScarf")).to.equal(true)
			expect(PassWearRules.putOn(view, "outfit", "BowTie")).to.equal(false) -- the scarf is on
			expect(PassWearRules.putOn(view, "pet", "Jingle")).to.equal(false)
			expect(pass.wear.outfit).to.equal("KnitScarf")
		end)

		it("takes a kind off, and only when something is on", function()
			local pass = passWith({ "outfit:BowTie" })
			expect(PassWearRules.set(pass, "outfit", PassWearRules.NONE)).to.equal(false)
			PassWearRules.set(pass, "outfit", "BowTie")
			expect(PassWearRules.set(pass, "outfit", PassWearRules.NONE)).to.equal(true)
			expect(PassWearRules.worn(pass, "outfit")).to.equal(nil)
		end)

		it("never shows a pick the save does not own", function()
			local pass = passWith({})
			pass.wear.outfit = "Crown" -- a damaged or edited record
			pass.wear.theme = "NoSuchTheme"
			expect(PassWearRules.worn(pass, "outfit")).to.equal(nil)
			expect(PassWearRules.worn(pass, "theme")).to.equal(nil)
			expect(next(PassWearRules.state(pass).wear)).to.equal(nil)
		end)

		it("puts a first outfit or theme on by itself, and leaves a second one off", function()
			local pass = passWith({})
			pass.items["outfit:BowTie"] = true
			expect(PassWearRules.onGiven(pass, reward("outfit", "BowTie"))).to.equal(true)
			pass.items["outfit:Crown"] = true
			expect(PassWearRules.onGiven(pass, reward("outfit", "Crown"))).to.equal(false)
			expect(PassWearRules.worn(pass, "outfit")).to.equal("BowTie")
			pass.items["theme:Mint"] = true
			expect(PassWearRules.onGiven(pass, reward("theme", "Mint"))).to.equal(true)
			expect(PassWearRules.worn(pass, "theme")).to.equal("Mint")
			expect(PassWearRules.onGiven(pass, reward("frame", "Gold"))).to.equal(false)
			expect(PassWearRules.onGiven(pass, reward("outfit", "Scarf"))).to.equal(false) -- not owned
		end)

		it("keeps what is on through the save and into the next season", function()
			local pass = passWith({ "outfit:BowTie", "theme:Mint" })
			PassWearRules.set(pass, "outfit", "BowTie")
			PassWearRules.set(pass, "theme", "Mint")
			local again = CatPassRules.clean(pass)
			expect(PassWearRules.worn(again, "outfit")).to.equal("BowTie")
			CatPassRules.roll(again, SEASON.endsAt + 10)
			expect(again.season).to.equal(2)
			expect(PassWearRules.worn(again, "outfit")).to.equal("BowTie")
			local last = CatPassRules.SEASONS[#CatPassRules.SEASONS]
			CatPassRules.roll(again, last.endsAt + 10) -- no season runs
			expect(again.season).to.equal(0)
			expect(PassWearRules.worn(again, "outfit")).to.equal("BowTie")
			expect(PassWearRules.worn(again, "theme")).to.equal("Mint")
		end)

		it("cleans a damaged wear record", function()
			local raw: { [string]: any } = {
				wear = { outfit = 5, theme = string.rep("x", 40), [3] = "Mint", frame = "Gold" },
			}
			local pass = CatPassRules.clean(raw)
			expect(pass.wear.outfit).to.equal(nil)
			expect(pass.wear.theme).to.equal(nil)
			expect(pass.wear.frame).to.equal("Gold") -- kept as text; PassWearRules never shows it
			expect(next(CatPassRules.clean(nil).wear)).to.equal(nil)
			expect(next(CatPassRules.clean({ wear = "BowTie" }).wear)).to.equal(nil)
		end)

		it("sends the client what is owned, in the window's order, and what is on", function()
			local pass = passWith({ "outfit:Crown", "outfit:BowTie", "theme:Lilac", "frame:Gold" })
			PassWearRules.set(pass, "outfit", "Crown")
			local state = PassWearRules.state(pass)
			expect(#state.owned.outfit).to.equal(2)
			expect(state.owned.outfit[1]).to.equal("BowTie")
			expect(state.owned.outfit[2]).to.equal("Crown")
			expect(state.owned.theme[1]).to.equal("Lilac")
			expect(state.wear.outfit).to.equal("Crown")
			expect(state.wear.theme).to.equal(nil)
		end)

		it("reads the state on the client with care", function()
			local clean = PassWearRules.cleanState({
				owned = { outfit = { "BowTie", "Nope", 7 }, theme = "Mint" },
				wear = { outfit = "Crown", theme = "Mint" },
			})
			expect(#clean.owned.outfit).to.equal(1)
			expect(#clean.owned.theme).to.equal(0)
			expect(clean.wear.outfit).to.equal(nil) -- not in the owned list
			expect(clean.wear.theme).to.equal(nil)
			local none = PassWearRules.cleanState(nil)
			expect(#none.owned.outfit).to.equal(0)
			expect(PassWearRules.outfitOf("BowTie")).to.equal("BowTie")
			expect(PassWearRules.outfitOf("Mint")).to.equal(nil)
			expect(PassWearRules.outfitOf(5)).to.equal(nil)
		end)

		it(
			"owns a built wall look only while its build is built (wallLooks, issue 2578)",
			function()
				expect(PassWearRules.isBuilt("theme", "BubbleWallpaper")).to.equal(true)
				expect(PassWearRules.isBuilt("theme", "Mint")).to.equal(false)
				expect(PassWearRules.asset("theme", "BubbleWallpaper")).to.equal(
					"CleanACat_Build_BubbleWallpaper"
				)
				expect(#PassWearRules.built({})).to.equal(0)
				expect(#PassWearRules.built(nil)).to.equal(0)
				expect(PassWearRules.built({ BubbleWallpaper = true })[1]).to.equal(
					"BubbleWallpaper"
				)
				local pass = passWith({ "theme:Mint" })
				-- not built: it cannot go on
				local bare = PassWearRules.withBuilt(pass, PassWearRules.built({}))
				expect(PassWearRules.set(bare, "theme", "BubbleWallpaper")).to.equal(false)
				-- built: it goes on, the pick lands in the save's pass, and the save never owns it
				local view =
					PassWearRules.withBuilt(pass, PassWearRules.built({ BubbleWallpaper = true }))
				expect(PassWearRules.set(view, "theme", "BubbleWallpaper")).to.equal(true)
				expect(pass.wear.theme).to.equal("BubbleWallpaper")
				expect(pass.items["theme:BubbleWallpaper"]).to.equal(nil)
				expect(PassWearRules.worn(view, "theme")).to.equal("BubbleWallpaper")
				-- switch off or build gone: the pick stays saved but nothing is worn, so the walls are plain
				expect(PassWearRules.worn(pass, "theme")).to.equal(nil)
				expect(PassWearRules.state(pass).wear.theme).to.equal(nil)
				-- back to plain from the window
				expect(PassWearRules.set(view, "theme", PassWearRules.NONE)).to.equal(true)
				expect(pass.wear.theme).to.equal(nil)
			end
		)
		it(
			"puts a finished wallpaper build on by itself only while no wallpaper is on (wallpaperOn, issue 3994)",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(table.find(LiveFlags.KEYS, PassWearRules.BUILT_ON_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[PassWearRules.BUILT_ON_FLAG]).to.equal(true)
				expect(PassWearRules.isBuilt("theme", "BubbleWallpaper")).to.equal(true)
				expect(PassWearRules.isBuilt("theme", "Mint")).to.equal(false)
				-- plain walls: it goes on, in the save's own pass
				local plain = passWith({ "theme:Mint" })
				local view =
					PassWearRules.withBuilt(plain, PassWearRules.built({ BubbleWallpaper = true }))
				expect(PassWearRules.putOn(view, "theme", "BubbleWallpaper")).to.equal(true)
				expect(plain.wear.theme).to.equal("BubbleWallpaper")
				-- a look the player picked stays on
				local picked = passWith({ "theme:Mint" })
				local viewPicked =
					PassWearRules.withBuilt(picked, PassWearRules.built({ BubbleWallpaper = true }))
				expect(PassWearRules.set(viewPicked, "theme", "Mint")).to.equal(true)
				expect(PassWearRules.putOn(viewPicked, "theme", "BubbleWallpaper")).to.equal(false)
				expect(picked.wear.theme).to.equal("Mint")
				-- a build that is not built cannot go on
				local bare = PassWearRules.withBuilt(passWith({}), PassWearRules.built({}))
				expect(PassWearRules.putOn(bare, "theme", "BubbleWallpaper")).to.equal(false)
			end
		)

		it("leaves built looks off the CatPass page", function()
			local wear = PassWearRules.state(passWith({}))
			for _, column in CatPassViewRules.wardrobe(wear, nil, NOW) do
				if column.bottom then
					expect(column.bottom.wearItem ~= "BubbleWallpaper").to.equal(true)
				end
			end
		end)

		it(
			"keeps owned built, pack and pattern looks off the CatPass page with passPageOwn (issue 3762)",
			function()
				local wear: PassWearRules.State = {
					owned = { outfit = { "BowTie" }, theme = { "Mint", "BubbleWallpaper" } },
					wear = { theme = "BubbleWallpaper" },
				}
				local function has(page: { CatPassViewRules.WearColumn }): boolean
					for _, column in page do
						if column.bottom and column.bottom.wearItem == "BubbleWallpaper" then
							return true
						end
					end
					return false
				end
				-- switch off: listed once owned, as before
				expect(has(CatPassViewRules.wardrobe(wear, nil, NOW))).to.equal(true)
				local on = function(flag: string): boolean
					return flag == CatPassViewRules.PAGE_OWN_FLAG
				end
				local page = CatPassViewRules.wardrobe(wear, on, NOW)
				expect(has(page)).to.equal(false)
				-- no tile on the page falls back to the stand-in hammer
				for _, column in page do
					for _, cell in { column.top, column.bottom } do
						if cell then
							expect(cell.icon ~= "Build").to.equal(true)
						end
					end
				end
			end
		)

		it("tells the client which Winter Bells items came from Robux (issue 2258)", function()
			local paid = PassWearRules.paidOf(
				{ "SantaHat", "ElfHat", "Nope" },
				{ SantaHat = "robux", ElfHat = "bells", Nope = "robux" }
			)
			expect(#paid).to.equal(1)
			expect(paid[1]).to.equal("SantaHat")
			expect(#PassWearRules.paidOf(nil, nil)).to.equal(0)
			local view =
				PassWearRules.withOwned(passWith({ "outfit:BowTie" }), { "SantaHat", "ElfHat" })
			local state = PassWearRules.state(view, { "SantaHat", "BowTie", "Reindeer" })
			expect(#(state.paid or {})).to.equal(1) -- only owned Winter Bells items
			expect(PassWearRules.isPaid(state, "SantaHat")).to.equal(true)
			expect(PassWearRules.isPaid(state, "ElfHat")).to.equal(false)
			local clean = PassWearRules.cleanState(state)
			expect(PassWearRules.isPaid(clean, "SantaHat")).to.equal(true)
			local forged = PassWearRules.cleanState({
				owned = { outfit = { "BowTie" } },
				paid = { "BowTie", 4 },
			})
			expect(#(forged.paid or {})).to.equal(0)
			expect(PassWearRules.isPaid(PassWearRules.cleanState({ owned = {} }), "SantaHat")).to.equal(
				false
			)
			expect(PassWearRules.isPaid(nil, "SantaHat")).to.equal(false)
		end)

		it("places a hat on the crown and a collar in front of the chest", function()
			-- a pet at cat size, facing -Z (Model-Agent's numbers)
			local head = Vector3.new(0, 1.17, -0.52)
			local headSize = Vector3.new(1.0, 0.84, 0.8)
			local body = Vector3.new(0, 0.62, 0.12)
			local bodySize = Vector3.new(0.78, 0.58, 0.95)
			local neck = Vector3.new(0, 0.85, -0.3)
			local hat = PassWearRules.place("Head", head, headSize, body, bodySize, neck)
			local top = 1.17 + 0.42
			expect(hat.Y < top).to.equal(true) -- sunk into the crown, never floating
			expect(hat.Y > top - 0.1).to.equal(true)
			expect(math.abs(hat.Z - -0.52) < 1e-4).to.equal(true)
			local collar = PassWearRules.place("Neck", head, headSize, body, bodySize, neck)
			expect(math.abs(collar.Y - 0.85) < 1e-4).to.equal(true)
			expect(collar.Z < 0.12 - 0.95 / 2).to.equal(true) -- in front of the chest
			expect(collar.Z > -0.52 - 0.4).to.equal(true) -- and behind the face's front
		end)
	end)

	describe("CatPass window tiles with passWear", function()
		local function stateAt(points: number): CatPassRules.State
			local pass = CatPassRules.clean(nil)
			CatPassRules.roll(pass, NOW)
			pass.points = points
			pass.owned = true
			local state = CatPassRules.state(pass, SEASON, NOW, false)
			for level = 1, 10 do
				state.free[tostring(level)] = true
			end
			state.paid["5"] = true
			return state
		end
		local wear: PassWearRules.State = {
			owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
			wear = { outfit = "BowTie" },
		}

		it("makes a claimed outfit or theme a button, and no other tile", function()
			local columns = CatPassViewRules.columns(stateAt(1000))
			expect(CatPassViewRules.wearOf(columns[6].free, wear)).to.equal(CatPassViewRules.WORN)
			expect(CatPassViewRules.wearOf(columns[5].paid, wear)).to.equal(CatPassViewRules.OWNED)
			expect(CatPassViewRules.wearOf(columns[10].free, wear)).to.equal(CatPassViewRules.OWNED)
			expect(CatPassViewRules.wearOf(columns[1].free, wear)).to.equal(nil) -- coins
			expect(CatPassViewRules.wearOf(columns[18].free, wear)).to.equal(nil) -- not claimed
			expect(CatPassViewRules.wearOf(columns[10].paid, wear)).to.equal(nil) -- waits for its Claim
			expect(CatPassViewRules.wearOf(columns[6].free, nil)).to.equal(nil) -- the switch off
		end)

		-- (passNoWear, issue 5342)
		it(
			"has the buttons unless passNoWear is on and Looks is there to take their place",
			function()
				local function here(on: { string }): boolean
					return CatPassViewRules.wearsHere(function(flag: string): boolean
						return table.find(on, flag) ~= nil
					end)
				end
				expect(here({ "cosmeticsMenu" })).to.equal(true)
				expect(here({ "passNoWear" })).to.equal(true)
				expect(here({ "passNoWear", "cosmeticsMenu" })).to.equal(false)
			end
		)

		it(
			"gives every look of every season a tile in Looks once owned, also after its season",
			function()
				local seen = 0
				for _, season in CatPassRules.SEASONS do
					for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
						for _, given in CatPassRules.rewards(season, track) do
							local kind, item = given.kind, given.item
							if item == nil or PassWearRules.ITEMS[kind] == nil then
								continue
							end
							seen += 1
							local mine: PassWearRules.State =
								{ owned = { [kind] = { item } }, wear = {} }
							local tabbed = false
							for _, tab in CosmeticsViewRules.tabsNow(true) do
								tabbed = tabbed
									or table.find(tab.kinds or { tab.kind }, kind) ~= nil
							end
							expect(tabbed).to.equal(true)
							for _, at in { season.startsAt, season.startsAt + 400 * 86400 } do
								local state: string? = nil
								for _, tile in
									CosmeticsViewRules.tiles(kind, mine, false, nil, true, at)
								do
									if tile.id == item then
										state = tile.state
									end
								end
								expect(state).to.equal("owned")
							end
						end
					end
				end
				expect(seen > 10).to.equal(true)
			end
		)

		it("is not a button for a claim the server does not list as owned", function()
			local columns = CatPassViewRules.columns(stateAt(1000))
			local none: PassWearRules.State = { owned = { outfit = {}, theme = {} }, wear = {} }
			expect(CatPassViewRules.wearOf(columns[6].free, none)).to.equal(nil)
		end)

		it(
			"lists every outfit and theme on the page, owned ones as buttons and the rest locked",
			function()
				local page = CatPassViewRules.wardrobe(wear, nil, NOW)
				expect(#page).to.equal(6)
				local bow = page[1].top :: CatPassViewRules.Cell
				local sailor = page[2].top :: CatPassViewRules.Cell
				local mint = page[1].bottom :: CatPassViewRules.Cell
				local peach = page[2].bottom :: CatPassViewRules.Cell
				expect(bow.words).to.equal("Bow tie")
				expect(bow.icon).to.equal("OutfitBowTie") -- the track's own picture
				expect(CatPassViewRules.wearOf(bow, wear)).to.equal(CatPassViewRules.WORN)
				expect(sailor.state).to.equal(CatPassViewRules.SHUT)
				expect(CatPassViewRules.wearOf(sailor, wear)).to.equal(nil)
				expect(CatPassViewRules.wearOf(mint, wear)).to.equal(CatPassViewRules.OWNED)
				expect(peach.state).to.equal(CatPassViewRules.SHUT)
				expect(page[4].bottom).to.equal(nil) -- three themes
				expect(page[6].top ~= nil).to.equal(true)
			end
		)

		it(
			"shows a Winter Bells item on the page only once owned, with its shop picture",
			function()
				local page = CatPassViewRules.wardrobe(wear, nil, NOW)
				for _, column in page do
					for _, cell in { column.top, column.bottom } do
						if cell then
							expect(
								PassWearRules.isChristmas(cell.wearKind or "", cell.wearItem or "")
							).to.equal(false)
						end
					end
				end
				local xmas: PassWearRules.State = {
					owned = { outfit = { "BowTie", "ReindeerAntlers" }, theme = { "StringLights" } },
					wear = { outfit = "ReindeerAntlers" },
				}
				local more = CatPassViewRules.wardrobe(xmas, nil, NOW)
				expect(#more).to.equal(7)
				local antlers = more[7].top :: CatPassViewRules.Cell
				expect(antlers.wearItem).to.equal("ReindeerAntlers")
				expect(antlers.icon).to.equal("BellsReindeerAntlers")
				expect(CatPassViewRules.wearOf(antlers, xmas)).to.equal(CatPassViewRules.WORN)
				local lights = more[4].bottom :: CatPassViewRules.Cell
				expect(lights.wearItem).to.equal("StringLights")
				expect(CatPassViewRules.wearOf(lights, xmas)).to.equal(CatPassViewRules.OWNED)
			end
		)

		-- (issue 4769) season 2: its own looks, the accessories on the pets' row, last season's only once owned
		it("lists the season running, and another season's look only once owned", function()
			local two = CatPassRules.SEASONS[2]
			local function rows(at: number, accessories: boolean): (string, string)
				local function isOn(flag: string): boolean
					return accessories and flag == PassWearRules.ACCESSORY_FLAG
				end
				local tops: { string } = {}
				local bottoms: { string } = {}
				for _, column in CatPassViewRules.wardrobe(wear, isOn, at) do
					if column.top then
						table.insert(tops, column.top.wearItem or "")
					end
					if column.bottom then
						table.insert(bottoms, column.bottom.wearItem or "")
					end
				end
				return table.concat(tops, " "), table.concat(bottoms, " ")
			end
			local tops, bottoms = rows(two.startsAt, true)
			expect(tops).to.equal(
				"BowTie FlowerCrown MoonCollar NightCap ShootingStar StargazerHat StarShades RainbowCloud"
			)
			expect(bottoms).to.equal("Mint Moonbeam Rainbow StarryNight")
			-- with petAccessories off no pet can show the two accessories, so the page does not offer them
			expect((rows(two.startsAt, false))).to.equal(
				"BowTie FlowerCrown MoonCollar NightCap ShootingStar StargazerHat"
			)
			expect((rows(two.endsAt, true))).to.equal("BowTie FlowerCrown")
		end)

		it("wears season 2's looks in the slots they belong to", function()
			local two = CatPassRules.SEASONS[2]
			local pass = CatPassRules.clean(nil)
			for _, list in { two.free, two.paid } do
				for _, look in list do
					pass.items[`{look.kind}:{look.item}`] = true
					expect(PassWearRules.owns(pass, look.kind, look.item)).to.equal(true)
					expect(PassWearRules.NAMES[look.item]).to.equal(look.text)
					expect(PassWearRules.set(pass, look.kind, look.item, true)).to.equal(true)
				end
			end
			local outfits = PassWearRules.wornAll(pass, "outfit", true)
			expect(outfits.outfitNeck).to.equal("MoonCollar") -- beside a hat
			expect(outfits.outfit).to.equal("StargazerHat")
			expect(PassWearRules.worn(pass, "face", true)).to.equal("StarShades")
			expect(PassWearRules.worn(pass, "back", true)).to.equal("RainbowCloud")
			expect(PassWearRules.worn(pass, "theme", true)).to.equal("StarryNight")
			expect(PassWearRules.asset("back", "RainbowCloud")).to.equal(
				"CleanACat_Outfit_RainbowCloud"
			)
		end)

		it("says On, Wear or Use, and asks for the item or to take it off", function()
			local columns = CatPassViewRules.columns(stateAt(1000))
			local bow, crown, mint = columns[6].free, columns[5].paid, columns[10].free
			expect(CatPassViewRules.wearWords(bow, CatPassViewRules.WORN)).to.equal("On")
			expect(CatPassViewRules.wearWords(crown, CatPassViewRules.OWNED)).to.equal("Wear")
			expect(CatPassViewRules.wearWords(mint, CatPassViewRules.OWNED)).to.equal("Use")
			-- (wearSlots) a bow tie is worn round the neck: its take-off names that slot, which a server with the
			-- switch off reads as NONE
			expect(CatPassViewRules.wearAsk(bow, CatPassViewRules.WORN)).to.equal("none_neck")
			expect(PassWearRules.offSlot("outfit", "none_neck", false)).to.equal("outfit")
			expect(CatPassViewRules.wearAsk(mint, CatPassViewRules.WORN)).to.equal(
				PassWearRules.NONE
			)
			expect(CatPassViewRules.wearAsk(crown, CatPassViewRules.OWNED)).to.equal("FlowerCrown")
			expect(CatPassViewRules.wearSays(bow, CatPassViewRules.WORN)).to.equal(
				"Take off Bow tie"
			)
			expect(CatPassViewRules.wearSays(mint, CatPassViewRules.OWNED)).to.equal(
				"Put on Mint walls"
			)
		end)

		it(
			"(petAccessories, issue 2995) wears a face and a back accessory beside the outfit",
			function()
				local pass = passWith({})
				local view = PassWearRules.withPacks(pass, { "AdventurePack", "DreamyPack" })
				expect(PassWearRules.owns(view, PassWearRules.FACE, "RoundSpecs")).to.equal(true)
				expect(PassWearRules.owns(view, PassWearRules.BACK, "FairyWings")).to.equal(true)
				expect(PassWearRules.owns(view, PassWearRules.OUTFIT, "Bandana")).to.equal(true)
				expect(PassWearRules.set(view, PassWearRules.FACE, "RoundSpecs")).to.equal(true)
				expect(PassWearRules.set(view, PassWearRules.BACK, "FairyWings")).to.equal(true)
				expect(PassWearRules.set(view, PassWearRules.OUTFIT, "Bandana")).to.equal(true)
				-- a face item is not a back item
				expect(PassWearRules.set(view, PassWearRules.BACK, "HeartShades")).to.equal(false)
				expect(pass.wear.face).to.equal("RoundSpecs")
				expect(pass.wear.back).to.equal("FairyWings")
				local state = PassWearRules.state(view, nil)
				expect(state.wear.face).to.equal("RoundSpecs")
				local clean = PassWearRules.cleanState(state)
				expect(clean.wear.back).to.equal("FairyWings")
				expect(#clean.owned.face).to.equal(2)
				expect(PassWearRules.asset(PassWearRules.FACE, "RoundSpecs")).to.equal(
					"CleanACat_Outfit_RoundSpecs"
				)
				expect(PassWearRules.wornOf(PassWearRules.FACE, "RoundSpecs")).to.equal(
					"RoundSpecs"
				)
				expect(PassWearRules.wornOf(PassWearRules.FACE, "FairyWings")).to.equal(nil)
				expect(PassWearRules.wornOf(PassWearRules.BACK, 7)).to.equal(nil)
				-- the Winter Bells pair
				expect(PassWearRules.isChristmas(PassWearRules.FACE, "SnowGoggles")).to.equal(true)
				expect(PassWearRules.isChristmas(PassWearRules.BACK, "CozyCape")).to.equal(true)
				for id in PassWearRules.ACCESSORIES do
					expect(PassWearRules.NAMES[id]).to.be.ok()
					local season = CatPassRules.seasonOf(id) -- a season's look is listed while it runs
					local at = if season then season.startsAt else NOW
					expect(PassWearRules.listed(id, false, at)).to.equal(false)
					expect(PassWearRules.listed(id, true, at)).to.equal(true)
				end
				expect(PassWearRules.listed("Crown", false, NOW)).to.equal(true)
			end
		)

		it(
			"(petAccessories) puts each accessory on its own pet slot, sized by the pet's scale",
			function()
				expect(PassWearRules.accessorySlot("Face")).to.equal(PassWearRules.FACE_SLOT)
				expect(select(2, PassWearRules.accessorySlot("Face"))).to.equal(true)
				expect(PassWearRules.accessorySlot("Back")).to.equal(PassWearRules.BACK_SLOT)
				expect(PassWearRules.accessorySlot("Chest")).to.equal(PassWearRules.CHEST_SLOT)
				expect(select(2, PassWearRules.accessorySlot("Chest"))).to.equal(false)
				expect(PassWearRules.accessorySlot("Head")).to.equal(nil)
				expect(PassWearRules.scaleOf(0.8)).to.equal(0.8)
				expect(PassWearRules.scaleOf(0 / 0)).to.equal(1)
				expect(PassWearRules.scaleOf("big")).to.equal(1)
				expect(PassWearRules.scaleOf(-2)).to.equal(1)
			end
		)

		describe("(wearSlots) one look per slot", function()
			local items = {
				"theme:Mint",
				"theme:Peach",
				"theme:GingerbreadCounter",
				"theme:StringLights",
				"theme:Wreath",
				"theme:LitTree",
				"outfit:Crown",
				"outfit:TopHat",
				"outfit:BowTie",
				"outfit:Bandana",
			}

			it("keeps a wall look and a counter look on together", function()
				local pass = passWith(items)
				expect(PassWearRules.set(pass, "theme", "GingerbreadCounter", true)).to.equal(true)
				expect(PassWearRules.set(pass, "theme", "Mint", true)).to.equal(true)
				expect(PassWearRules.set(pass, "theme", "StringLights", true)).to.equal(true)
				local on = PassWearRules.wornAll(pass, "theme", true)
				expect(on.theme).to.equal("Mint")
				expect(on.themeCounter).to.equal("GingerbreadCounter")
				expect(on.themeLights).to.equal("StringLights")
				-- one per slot: a second holiday look takes the first off, the walls stay
				expect(PassWearRules.set(pass, "theme", "Wreath", true)).to.equal(true)
				expect(PassWearRules.set(pass, "theme", "LitTree", true)).to.equal(true)
				on = PassWearRules.wornAll(pass, "theme", true)
				expect(on.themeHoliday).to.equal("LitTree")
				expect(on.theme).to.equal("Mint")
				expect(PassWearRules.set(pass, "theme", "Peach", true)).to.equal(true)
				expect(PassWearRules.wornAll(pass, "theme", true).themeCounter).to.equal(
					"GingerbreadCounter"
				)
			end)

			it("takes off only the slot a take-off names", function()
				local pass = passWith(items)
				PassWearRules.set(pass, "theme", "Mint", true)
				PassWearRules.set(pass, "theme", "GingerbreadCounter", true)
				local ask = PassWearRules.offAsk("theme", "GingerbreadCounter")
				expect(ask).to.equal("none_counter")
				expect(PassWearRules.offAsk("theme", "Mint")).to.equal(PassWearRules.NONE)
				expect(PassWearRules.set(pass, "theme", ask, true)).to.equal(true)
				local on = PassWearRules.wornAll(pass, "theme", true)
				expect(on.theme).to.equal("Mint")
				expect(on.themeCounter).to.equal(nil)
				expect(PassWearRules.set(pass, "theme", ask, true)).to.equal(false) -- nothing there now
				-- a slot of another kind, or a made-up group, is no take-off
				expect(PassWearRules.offSlot("theme", "none_neck", true)).to.equal(nil)
				expect(PassWearRules.offSlot("theme", "none_attic", true)).to.equal(nil)
				expect(PassWearRules.set(pass, "theme", "none_neck", true)).to.equal(false)
				-- with the switch off a slot's take-off is the kind's
				expect(PassWearRules.offSlot("theme", "none_counter", false)).to.equal("theme")
			end)

			it("keeps a hat and a collar on together", function()
				local pass = passWith(items)
				expect(PassWearRules.set(pass, "outfit", "Crown", true)).to.equal(true)
				expect(PassWearRules.set(pass, "outfit", "Bandana", true)).to.equal(true)
				expect(PassWearRules.worn(pass, "outfit", true)).to.equal("Crown")
				expect(PassWearRules.wornIn(pass, "outfit", "outfitNeck", true)).to.equal("Bandana")
				expect(PassWearRules.set(pass, "outfit", "BowTie", true)).to.equal(true)
				expect(PassWearRules.set(pass, "outfit", "TopHat", true)).to.equal(true)
				local on = PassWearRules.wornAll(pass, "outfit", true)
				expect(on.outfit).to.equal("TopHat")
				expect(on.outfitNeck).to.equal("BowTie")
				expect(PassWearRules.offAsk("outfit", "BowTie")).to.equal("none_neck")
				expect(PassWearRules.offAsk("outfit", "TopHat")).to.equal(PassWearRules.NONE)
			end)

			it("keeps an old save's one look on, in its slot", function()
				local pass = passWith(items)
				pass.wear.theme = "GingerbreadCounter" -- saved before the switch
				expect(PassWearRules.worn(pass, "theme", true)).to.equal(nil) -- not a wall look
				expect(PassWearRules.wornAll(pass, "theme", true).themeCounter).to.equal(
					"GingerbreadCounter"
				)
				expect(PassWearRules.worn(pass, "theme", false)).to.equal("GingerbreadCounter") -- switch off: as before
				-- the next pick moves it to its slot, so a wallpaper does not take it off
				expect(PassWearRules.set(pass, "theme", "Mint", true)).to.equal(true)
				expect(pass.wear.theme).to.equal("Mint")
				expect(pass.wear.themeCounter).to.equal("GingerbreadCounter")
				-- an old collar the same
				pass.wear.outfit = "Bandana"
				expect(PassWearRules.set(pass, "outfit", "Crown", true)).to.equal(true)
				expect(pass.wear.outfitNeck).to.equal("Bandana")
				-- every slot key fits the save's short text keys
				for _, keys in PassWearRules.SLOT_KEYS do
					for _, key in keys do
						expect(#key <= 16).to.equal(true)
					end
				end
			end)

			it("puts a new look on by itself only while its slot is empty", function()
				local pass = passWith(items)
				PassWearRules.set(pass, "theme", "Mint", true)
				expect(PassWearRules.putOn(pass, "theme", "GingerbreadCounter", true)).to.equal(
					true
				)
				expect(PassWearRules.putOn(pass, "theme", "Peach", true)).to.equal(false)
				expect(PassWearRules.worn(pass, "theme", true)).to.equal("Mint")
			end)

			it("sends every slot's look and reads them back", function()
				local pass = passWith(items)
				PassWearRules.set(pass, "theme", "Mint", true)
				PassWearRules.set(pass, "theme", "GingerbreadCounter", true)
				PassWearRules.set(pass, "outfit", "Bandana", true)
				local state = PassWearRules.state(pass, nil, true)
				expect(state.wear.theme).to.equal("Mint")
				expect(PassWearRules.isOn(state, "theme", "GingerbreadCounter")).to.equal(true)
				expect(PassWearRules.isOn(state, "theme", "Mint")).to.equal(true)
				expect(PassWearRules.isOn(state, "theme", "Peach")).to.equal(false)
				expect(PassWearRules.isOn(state, "outfit", "Bandana")).to.equal(true)
				local clean = PassWearRules.cleanState(state)
				expect(PassWearRules.isOn(clean, "theme", "GingerbreadCounter")).to.equal(true)
				expect(PassWearRules.isOn(clean, "outfit", "Bandana")).to.equal(true)
				-- a look in a slot it does not belong to is dropped
				local bad = PassWearRules.cleanState({
					owned = { theme = { "Mint" } },
					wear = {},
					more = { themeCounter = "Mint" },
				})
				expect(PassWearRules.isOn(bad, "theme", "Mint")).to.equal(false)
				-- switch off: one look, sent as before
				local off = PassWearRules.state(pass, nil, false)
				expect(next(off.more :: any)).to.equal(nil)
			end)
		end)

		it("stands the Lit tree by the window, off every walk (treeAside)", function()
			local on = function(flag: string): boolean
				return flag == "treeAside"
			end
			local off = function(_flag: string): boolean
				return false
			end
			expect(PassWearRules.aside("LitTree", true, off)).to.equal(nil)
			expect(PassWearRules.aside("LitTree", false, on)).to.equal(nil) -- the seats are there
			expect(PassWearRules.aside("Wreath", true, on)).to.equal(nil)
			local move = PassWearRules.aside("LitTree", true, on) :: Vector3
			local tree = Vector3.new(-9, 0, -2) + move -- where the model has it, moved
			local reach = 1.7 -- its widest ring
			expect(tree.Z - reach > -15.7).to.equal(true) -- clear of the front wall's rail
			expect(tree.X - reach > 3).to.equal(true) -- and the plant
			expect(tree.X + reach < 10.8).to.equal(true) -- and the bed
			-- a person's half width clear of the walk from the doorway to each counter place
			local door = Vector3.new(-5, 0, -14.5)
			for place = 0, 6 do
				local leg = Vector3.new(24 - 4.2 * (place + 0.5), 0, -3.4) - door
				local share = math.clamp((tree - door):Dot(leg) / leg:Dot(leg), 0, 1)
				expect((tree - (door + leg * share)).Magnitude > reach + 1).to.equal(true)
			end
		end)
	end)
end
