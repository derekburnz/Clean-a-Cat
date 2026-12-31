--!strict
return function()
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CatPassViewRules = require(game:GetService("ReplicatedStorage").Shared.CatPassViewRules)

	local SEASON = CatPassRules.SEASONS[1]
	local NOW = SEASON.startsAt + 3600

	local function stateAt(points: number, owned: boolean, paidOn: boolean): CatPassRules.State
		local pass = CatPassRules.clean(nil)
		CatPassRules.roll(pass, NOW)
		pass.points = points
		pass.owned = owned
		return CatPassRules.state(pass, SEASON, NOW, paidOn)
	end

	describe("CatPassViewRules", function()
		it("draws 30 columns, each with a picture and words on both tracks", function()
			local columns = CatPassViewRules.columns(stateAt(0, false, false))
			expect(#columns).to.equal(30)
			for index, column in columns do
				expect(column.level).to.equal(index)
				for _, cell in { column.free, column.paid } do
					expect(#cell.icon > 0).to.equal(true)
					expect(#cell.words > 0).to.equal(true)
					expect(#cell.words <= 16).to.equal(true) -- fits a tile in two lines
					expect(#cell.says > 0).to.equal(true)
				end
			end
		end)

		it("shows nothing for a season it does not know", function()
			local state = stateAt(0, false, false)
			state.season = 999
			expect(#CatPassViewRules.columns(state)).to.equal(0)
		end)

		it("marks what waits, what is claimed and what is ahead", function()
			local state = stateAt(250, false, false)
			state.free["1"] = true
			local columns = CatPassViewRules.columns(state)
			expect(columns[1].free.state).to.equal(CatPassViewRules.GOT)
			expect(columns[2].free.state).to.equal(CatPassViewRules.WAITS)
			expect(columns[3].free.state).to.equal(CatPassViewRules.AHEAD)
			expect(columns[2].reached).to.equal(true)
			expect(columns[3].reached).to.equal(false)
			expect(CatPassViewRules.waiting(columns)).to.equal(1)
			local one, two =
				function(_: string): boolean
					return true
				end, function(_: string): boolean
					return false
				end
			expect(CatPassViewRules.claimAll(columns, two)).to.equal(false)
			expect(CatPassViewRules.claimAll(columns, one)).to.equal(true)
			expect(CatPassViewRules.claimAll({}, one)).to.equal(false)
		end)

		it("keeps the paid track shut with a lock until it is bought", function()
			local columns = CatPassViewRules.columns(stateAt(250, false, true))
			for _, column in columns do
				expect(column.paid.state).to.equal(CatPassViewRules.SHUT)
			end
			local owned = CatPassViewRules.columns(stateAt(250, true, true))
			expect(owned[1].paid.state).to.equal(CatPassViewRules.WAITS)
			expect(owned[3].paid.state).to.equal(CatPassViewRules.AHEAD)
			expect(CatPassViewRules.waiting(owned)).to.equal(4)
			expect(CatPassViewRules.claimAll(owned, function(_: string): boolean
				return false
			end)).to.equal(true)
		end)

		it("sends Claim all's claims lowest level first, free before paid", function()
			local claims =
				CatPassViewRules.claims(CatPassViewRules.columns(stateAt(200, true, true)))
			expect(#claims).to.equal(4)
			expect(claims[1].track).to.equal("free")
			expect(claims[1].level).to.equal(1)
			expect(claims[2].track).to.equal("paid")
			expect(claims[2].level).to.equal(1)
			expect(claims[3].level).to.equal(2)
		end)

		it("says a reward in a few words", function()
			local free = CatPassRules.rewards(SEASON, "free")
			local paid = CatPassRules.rewards(SEASON, "paid")
			expect(CatPassViewRules.words(free[1])).to.equal("200")
			expect(CatPassViewRules.words(free[2])).to.equal("5 Shampoo")
			expect(CatPassViewRules.words(free[3])).to.equal("Crate")
			expect(CatPassViewRules.words(free[5])).to.equal("Finish 1 h")
			expect(CatPassViewRules.words(free[6])).to.equal("Bow tie")
			expect(CatPassViewRules.words(paid[7])).to.equal("2x Finish 1 h")
			-- (passShortWords, issue 3004) the short words on a phone's tile; one credit keeps "Finish"
			local short = function(flag: string): boolean
				return flag == CatPassViewRules.SHORT_WORDS_FLAG
			end
			expect(CatPassViewRules.words(paid[7], short)).to.equal("2x 1 h")
			expect(CatPassViewRules.words(free[5], short)).to.equal("Finish 1 h")
			-- (noSkipRewards, issue 4736) the minutes under the coin with the big x2
			local bare = CatPassRules.rewards(SEASON, CatPassRules.PAID, true, false, true)
			expect(CatPassViewRules.words(bare[2])).to.equal("30 min")
			expect(CatPassViewRules.words(bare[12])).to.equal("60 min")
			expect(CatPassViewRules.says(bare[12])).to.equal("60 min of 2x coins")
			expect(CatPassViewRules.words(free[30])).to.equal(SEASON.pet)
			expect(CatPassViewRules.words(paid[30])).to.equal(`{SEASON.pet} 2 stars`)
			expect(CatPassViewRules.says(paid[30])).to.equal(`{SEASON.pet}, 2 stars and Gold frame`)
		end)

		it("names a crate tile's crate, for its chance list", function()
			local columns = CatPassViewRules.columns(stateAt(0, false, false))
			expect(columns[3].free.crate).to.equal("normal")
			expect(columns[12].free.crate).to.equal("good")
			expect(columns[1].free.crate).to.equal(nil)
			for _, column in columns do
				expect(column.paid.crate).to.equal(nil)
			end
		end)

		it("shows the bar, the level and the days as plain numbers", function()
			local state = stateAt(740, false, false)
			expect(CatPassViewRules.levelText(state)).to.equal("Level 7")
			expect(CatPassViewRules.pointsText(state)).to.equal("40 / 100")
			expect(CatPassViewRules.fill(state)).to.equal(0.4)
			state.daysLeft = 23
			expect(CatPassViewRules.daysText(state)).to.equal("23 days")
			state.daysLeft = 1
			expect(CatPassViewRules.daysText(state)).to.equal("1 day")
			expect(string.find(CatPassViewRules.daysText(state), ":")).to.equal(nil) -- never a clock
		end)

		it("offers the paid track only while it sells and is not bought", function()
			expect(CatPassViewRules.canBuy(stateAt(0, false, true))).to.equal(true)
			expect(CatPassViewRules.canBuy(stateAt(0, false, false))).to.equal(false)
			expect(CatPassViewRules.canBuy(stateAt(0, true, true))).to.equal(false)
		end)

		it("opens on the first reward that waits, else the level being filled", function()
			local state = stateAt(350, false, false)
			state.free["1"] = true
			expect(CatPassViewRules.focus(state, CatPassViewRules.columns(state))).to.equal(2)
			state.free["2"] = true
			state.free["3"] = true
			expect(CatPassViewRules.focus(state, CatPassViewRules.columns(state))).to.equal(4)
			local full = stateAt(CatPassRules.MAX_POINTS, false, false)
			for level = 1, 30 do
				full.free[tostring(level)] = true
			end
			expect(CatPassViewRules.focus(full, CatPassViewRules.columns(full))).to.equal(30)
		end)
		it("(christmasEvent) shows the Christmas look only while the event runs", function()
			expect(CatPassViewRules.festive(true, true)).to.equal(true)
			expect(CatPassViewRules.festive(false, true)).to.equal(false)
			expect(CatPassViewRules.festive(true, false)).to.equal(false)
			expect(CatPassViewRules.festive(true, nil)).to.equal(false)
			expect(CatPassViewRules.festive(true, "yes")).to.equal(false)
		end)

		it("(christmasEvent) names the next big reward on a level not reached yet", function()
			local state = stateAt(340, false, true)
			local big = CatPassViewRules.nextBig(state)
			assert(big, "a big reward is ahead")
			expect(big.level > state.level).to.equal(true)
			local season = CatPassRules.season(state.season)
			assert(season)
			local track = if big.paid then CatPassRules.PAID else CatPassRules.FREE
			local reward = CatPassRules.rewards(season, track)[big.level]
			expect(CatPassViewRules.BIG_KINDS[reward.kind]).to.equal(true)
			expect(big.cell.state).to.equal(
				if big.paid then CatPassViewRules.SHUT else CatPassViewRules.AHEAD
			)
			-- nothing big comes before it on either row
			for level = state.level + 1, big.level - 1 do
				for _, row in { CatPassRules.FREE, CatPassRules.PAID } do
					expect(
						CatPassViewRules.BIG_KINDS[CatPassRules.rewards(season, row)[level].kind]
					).to.equal(nil)
				end
			end
			expect(CatPassViewRules.nextBig(stateAt(CatPassRules.MAX_POINTS, true, true))).to.equal(
				nil
			)
			local unknown = stateAt(0, false, false)
			unknown.season = 999
			expect(CatPassViewRules.nextBig(unknown)).to.equal(nil)
		end)

		it("(christmasEvent) says the points to the next level and the rewards waiting", function()
			local state = stateAt(340, false, false)
			expect(CatPassViewRules.toNext(state)).to.equal(
				`40 / {CatPassRules.LEVEL_POINTS} to Level 4`
			)
			local last = stateAt(CatPassRules.MAX_POINTS, false, false)
			expect(CatPassViewRules.toNext(last)).to.equal(CatPassViewRules.pointsText(last))
			expect(CatPassViewRules.countText(3)).to.equal("3")
			expect(CatPassViewRules.countText(12)).to.equal("9+")
		end)

		it("(christmasEvent) Claim all claims exactly the rewards claimed one by one", function()
			local state = stateAt(640, true, true)
			state.free["2"] = true
			local columns = CatPassViewRules.columns(state)
			local claims = CatPassViewRules.claims(columns)
			expect(#claims).to.equal(CatPassViewRules.waiting(columns))
			local seen: { [string]: boolean } = {}
			for _, claim in claims do
				local column = columns[claim.level]
				local tile = if claim.track == CatPassRules.PAID then column.paid else column.free
				expect(tile.state).to.equal(CatPassViewRules.WAITS)
				local key = `{claim.track}{claim.level}`
				expect(seen[key]).to.equal(nil)
				seen[key] = true
			end
		end)
		it(
			"gives every outfits and themes tile its own picture with wearPictures on (issue 3778)",
			function()
				local ReplicatedStorage = game:GetService("ReplicatedStorage")
				local LiveFlags = require(ReplicatedStorage.Shared.LiveFlags)
				local PassWearRules = require(ReplicatedStorage.Shared.PassWearRules)
				local CosmeticsViewRules = require(ReplicatedStorage.Shared.CosmeticsViewRules)
				expect(LiveFlags.OFF_BY_DEFAULT[CatPassViewRules.WEAR_PICTURES_FLAG]).to.equal(true)
				local state: PassWearRules.State = {
					owned = { outfit = { "BowTie", "CoolCap" }, theme = { "Mint", "Disco" } },
					wear = {},
				}
				local function wearOn(key: string): boolean
					return key == CatPassViewRules.WEAR_PICTURES_FLAG
				end
				for _, season in CatPassRules.SEASONS do -- each season's own looks while it runs
					local seen = 0
					for _, column in CatPassViewRules.wardrobe(state, wearOn, season.startsAt) do
						for _, tile in { column.top, column.bottom } do
							if tile then
								seen += 1
								local kind = tile.wearKind or ""
								expect(tile.icon).to.equal(
									CosmeticsViewRules.icon(kind, tile.wearItem or "")
								)
								expect(tile.icon ~= "Pets" and tile.icon ~= "Build").to.equal(true)
							end
						end
					end
					expect(seen >= 9).to.equal(true)
				end
			end
		)
	end)
end
