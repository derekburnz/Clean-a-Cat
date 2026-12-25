--!strict
return function()
	local DecorCrateRules = require(game:GetService("ReplicatedStorage").Shared.DecorCrateRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)
	local TownStallRules = require(game:GetService("ReplicatedStorage").Shared.TownStallRules)
	local CrateViewRules = require(game:GetService("ReplicatedStorage").Shared.CrateViewRules)

	describe("DecorCrateRules (decorCrates, issue 3582)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(table.find(LiveFlags.KEYS, DecorCrateRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[DecorCrateRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, DecorCrateRules.REMOTE)).to.be.ok()
		end)

		it("reads the held count safely", function()
			expect(DecorCrateRules.clean(nil)).to.equal(0)
			expect(DecorCrateRules.clean("3")).to.equal(0)
			expect(DecorCrateRules.clean(0 / 0)).to.equal(0)
			expect(DecorCrateRules.clean(-2)).to.equal(0)
			expect(DecorCrateRules.clean(2.7)).to.equal(2)
			expect(DecorCrateRules.clean(1e9)).to.equal(DecorCrateRules.MAX)
		end)

		it("gives each open piece the same chance", function()
			expect(DecorCrateRules.chanceText(4)).to.equal("25%")
			expect(DecorCrateRules.chanceText(3)).to.equal("33%")
			expect(DecorCrateRules.chanceText(0)).to.equal("")
		end)

		it("reads the pool attribute, known pieces once each", function()
			local pool = DecorCrateRules.readPool("FishTank,Nope,FishTank,RugSet")
			expect(#pool).to.equal(2)
			expect(pool[1]).to.equal("FishTank")
			expect(pool[2]).to.equal("RugSet")
			expect(#DecorCrateRules.readPool(7)).to.equal(0)
		end)

		it("marks the pieces still to get", function()
			local pieces = DecorCrateRules.pieces(
				{ "FishTank", "RugSet" },
				function(id: string): boolean
					return id == "RugSet"
				end
			)
			expect(pieces[1].open).to.equal(false)
			expect(pieces[2].open).to.equal(true)
			expect(pieces[2].icon).to.equal("ShopBuildRugSet")
		end)

		it(
			"shows the Decor Crate's odds on the stall, coins at 100% when every piece is built (issue 3708)",
			function()
				local odds = DecorCrateRules.stallOdds({ "FishTank", "RugSet" }, true)
				expect(#odds).to.equal(2)
				expect(odds[1].text).to.equal("50%")
				expect(odds[1].icon).to.equal("ShopBuildFishTank")
				for _, held in { true, false } do
					expect(#DecorCrateRules.stallOdds({ "RugSet" }, held)).to.equal(1)
				end
				local built = DecorCrateRules.stallOdds({}, true)
				expect(#built).to.equal(1)
				expect(built[1].text).to.equal("100%")
				expect(built[1].say).to.equal(`{DecorCrateRules.REFUND} coins 100%`)
				-- not held with no piece left: the card can not be bought, so it shows none
				expect(#DecorCrateRules.stallOdds({}, false)).to.equal(0)
			end
		)

		it("gives every random stall row its odds (rule 9, issue 3708)", function()
			local function all(_key: string): boolean
				return true
			end
			local seen = 0
			for w = 5000000, 5000200 do
				for _, offer in TownStallRules.stockOffers(w, all) do
					if not TownStallRules.isRandom(offer) then
						continue
					end
					seen += 1
					local kind = TownStallRules.kindOf(offer)
					if kind == TownStallRules.DECOR_CRATE then
						local shown = TownStallRules.decorCrateShown(all)
						expect(#DecorCrateRules.stallOdds(shown, false) > 0).to.equal(true)
						expect(#DecorCrateRules.stallOdds({}, true) > 0).to.equal(true)
					else
						expect(kind).to.equal(TownStallRules.CRATE)
						expect(#CrateViewRules.rarityChances(offer.id) > 0).to.equal(true)
					end
				end
			end
			expect(seen > 0).to.equal(true)
		end)

		it("rolls only what the crate could give and lands on the prize (issue 4508)", function()
			local RollRules = require(game:GetService("ReplicatedStorage").Shared.RollRules)
			local rng = Random.new(4508)
			local function random(): number
				return rng:NextNumber()
			end
			for _, pool in
				{
					{ "FishTank", "RugSet", "Chandelier" },
					{ "FishTank", "RugSet" },
					{ "FishTank" },
					{},
				}
			do
				local won = pool[1] or DecorCrateRules.COINS
				for _ = 1, 50 do
					local strip = DecorCrateRules.strip(pool, won, random)
					expect(#strip).to.equal(RollRules.CARDS)
					expect(strip[RollRules.LAND]).to.equal(won)
					for index, id in strip do
						expect(id == won or table.find(pool, id) ~= nil).to.equal(true)
						if #pool > 2 and index > 1 then
							expect(id ~= strip[index - 1]).to.equal(true)
						end
					end
				end
			end
		end)

		it("counts Decor Crates in the Pets window's crates row (decorRow, issue 4523)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DecorCrateRules.ROW_FLAG]).to.equal(true)
			local function row(kind: string?, count: number, decor: number): (string?, number)
				local rowKind, rowCount = DecorCrateRules.withRow(kind, count, decor)
				return CrateViewRules.petsRow(true, rowKind, rowCount, false)
			end
			local kind, count = row(nil, 0, 2)
			expect(kind).to.equal(DecorCrateRules.KIND)
			expect(count).to.equal(2)
			kind, count = row("gift", 1, 2) -- a pet crate keeps its own picture
			expect(kind).to.equal("gift")
			expect(count).to.equal(3)
			expect((row(nil, 0, 0))).to.equal(nil)
		end)

		it("shows the prize big, with its own picture (issue 4508)", function()
			local ToastRules = require(game:GetService("ReplicatedStorage").Shared.ToastRules)
			local ids: { string } = { DecorCrateRules.COINS }
			for _, id in TownStallRules.DECOR_CRATE_POOL do
				table.insert(ids, id)
			end
			for _, id in ids do
				local text, icon = DecorCrateRules.prizeText(id), DecorCrateRules.face(id).icon
				expect(DecorCrateRules.isPrize(id)).to.equal(true)
				expect(ToastRules.popOf(text, "info")).to.be.ok()
				local picture = ToastRules.pictureOf(text, icon, function(): boolean
					return false
				end)
				expect(picture and picture.name).to.equal(icon)
			end
			expect(DecorCrateRules.prizeText("FishTank")).to.equal(
				"Fish Tank is yours! In your spa now"
			)
			expect(DecorCrateRules.isPrize("CatHotel")).to.equal(false)
			expect(DecorCrateRules.isPrize(nil)).to.equal(false)
			expect(table.find(Remotes.ServerToClient, DecorCrateRules.OPENED)).to.be.ok()
		end)
	end)
end
