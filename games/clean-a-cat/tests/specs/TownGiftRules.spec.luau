--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local TownGiftRules = require(Shared.TownGiftRules)
	local LiveFlags = require(Shared.LiveFlags)
	local Remotes = require(Shared.Remotes)
	local CrateRules = require(Shared.CrateRules)

	describe("TownGiftRules (townGifts, issues 2560 to 2563)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(table.find(LiveFlags.KEYS, TownGiftRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownGiftRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ServerToClient, TownGiftRules.REMOTE)).to.be.ok()
		end)

		it("shows chances that add up to 100, and every pet and crate is real", function()
			local sum = 0
			for _, entry in TownGiftRules.REWARDS do
				sum += entry.chance
				expect(entry.chance > 0).to.equal(true)
				if entry.pet then
					expect(CrateRules.rarityOf(entry.pet)).to.equal(entry.rarity)
					expect((entry.worth or 0) > 0).to.equal(true)
				end
				if entry.crate then
					expect(CrateRules.cleanKind(entry.crate)).to.equal(entry.crate)
					expect((entry.worth or 0) > 0).to.equal(true)
				end
			end
			expect(sum).to.equal(100)
			expect(#TownGiftRules.oddsRows()).to.equal(#TownGiftRules.REWARDS)
		end)

		it("picks by the shown chances", function()
			expect(TownGiftRules.pick(0).id).to.equal(TownGiftRules.REWARDS[1].id)
			expect(TownGiftRules.pick(0.999).id).to.equal(
				TownGiftRules.REWARDS[#TownGiftRules.REWARDS].id
			)
			local counts: { [string]: number } = {}
			for k = 0, 9999 do
				local id = TownGiftRules.pick(k / 10000).id
				counts[id] = (counts[id] or 0) + 1
			end
			for _, entry in TownGiftRules.REWARDS do
				expect(counts[entry.id]).to.equal(entry.chance * 100)
			end
		end)

		it("hides the ! at the day's limit and says come back tomorrow (giftNoWait)", function()
			expect(TownGiftRules.markerLeft(0, true)).to.equal(false)
			expect(TownGiftRules.markerLeft(3, true)).to.equal(true)
			expect(TownGiftRules.markerLeft(nil, true)).to.equal(true)
			expect(TownGiftRules.markerLeft("0", true)).to.equal(true)
			expect(TownGiftRules.markerLeft(0, false)).to.equal(true)
			-- told on reaching a gift, not again while standing on it, again at the next gift or a minute later
			expect(TownGiftRules.capSays("1", nil, nil)).to.equal(true)
			expect(TownGiftRules.capSays("1", "1", 5)).to.equal(false)
			expect(TownGiftRules.capSays("2", "1", 5)).to.equal(true)
			expect(TownGiftRules.capSays("1", nil, 5)).to.equal(true)
			expect(TownGiftRules.capSays("1", "1", TownGiftRules.CAP_AGAIN)).to.equal(true)
			expect(string.find(TownGiftRules.CAP_TEXT, "tomorrow", 1, true)).to.be.ok()
		end)

		it("runs only with both switches on, inside the dates and with the ring", function()
			expect(TownGiftRules.running(true, true, true, true)).to.equal(true)
			expect(TownGiftRules.running(false, true, true, true)).to.equal(false)
			expect(TownGiftRules.running(true, false, true, true)).to.equal(false)
			expect(TownGiftRules.running(true, true, false, true)).to.equal(false)
			expect(TownGiftRules.running(true, true, true, false)).to.equal(false)
		end)

		it("caps gifts by active players, none when all are idle", function()
			expect(TownGiftRules.cap(0)).to.equal(0)
			expect(TownGiftRules.cap(1)).to.equal(TownGiftRules.PER_ACTIVE)
			expect(TownGiftRules.cap(50)).to.equal(TownGiftRules.MAX_GIFTS)
			expect(TownGiftRules.active(nil, 100)).to.equal(false)
			expect(TownGiftRules.active(100, 100 + TownGiftRules.IDLE_SECONDS - 1)).to.equal(true)
			expect(TownGiftRules.active(100, 100 + TownGiftRules.IDLE_SECONDS)).to.equal(false)
		end)

		it(
			"takes old gifts away unless someone is near, and always after the hard lifetime",
			function()
				expect(TownGiftRules.expired(TownGiftRules.LIFETIME - 1, false)).to.equal(false)
				expect(TownGiftRules.expired(TownGiftRules.LIFETIME, false)).to.equal(true)
				expect(TownGiftRules.expired(TownGiftRules.LIFETIME, true)).to.equal(false)
				expect(TownGiftRules.expired(TownGiftRules.HARD_LIFETIME, true)).to.equal(true)
			end
		)

		it("keeps a daily cap that a new UTC day resets, and a cooldown", function()
			local day = 20000
			local now = day * 86400 + 50
			local fresh = TownGiftRules.today(nil, now)
			expect(fresh.count).to.equal(0)
			local kept = TownGiftRules.today({ day = day, count = 5 }, now)
			expect(kept.count).to.equal(5)
			expect(TownGiftRules.today({ day = day - 1, count = 5 }, now).count).to.equal(0)
			expect(TownGiftRules.today({ day = day, count = 999 }, now).count).to.equal(
				TownGiftRules.DAILY_CAP
			)
			expect(TownGiftRules.today({ day = day, count = "x" }, now).count).to.equal(0)
			expect(TownGiftRules.blocked(kept, nil, 10)).to.equal(nil)
			expect(TownGiftRules.blocked(kept, 10, 10 + TownGiftRules.COOLDOWN - 1)).to.equal(
				"wait"
			)
			expect(TownGiftRules.blocked(kept, 10, 10 + TownGiftRules.COOLDOWN)).to.equal(nil)
			-- (giftNoWait, issue 3304) the next gift along, two seconds later, opens; the day's cap still holds
			expect(LiveFlags.OFF_BY_DEFAULT[TownGiftRules.QUICK_FLAG]).to.equal(true)
			expect(TownGiftRules.blocked(kept, 10, 12, true)).to.equal(nil)
			expect(TownGiftRules.blocked(kept, 10, 10.5, true)).to.equal("wait")
			expect(TownGiftRules.blocked(kept, 10, 12, false)).to.equal("wait")
			local full = { day = day, count = TownGiftRules.DAILY_CAP }
			expect(TownGiftRules.blocked(full, nil, 10)).to.equal("cap")
			expect(TownGiftRules.blocked(full, nil, 10, true)).to.equal("cap")
		end)

		it("spreads spawn points over the ring and keeps them apart", function()
			local centre = Vector3.new(-5, 0, -160)
			for _, ab in { { 0, 0 }, { 0.5, 0.999 }, { 0.3, 0.5 } } do
				local point = TownGiftRules.ringPoint(centre, ab[1], ab[2])
				local flat = (point - centre).Magnitude
				expect(flat >= TownGiftRules.INNER - 0.01).to.equal(true)
				expect(flat <= TownGiftRules.OUTER + 0.01).to.equal(true)
			end
			local a = Vector3.new(0, 0, 0)
			expect(TownGiftRules.farEnough(Vector3.new(TownGiftRules.MIN_GAP, 0, 0), { a })).to.equal(
				true
			)
			expect(TownGiftRules.farEnough(Vector3.new(TownGiftRules.MIN_GAP - 1, 5, 0), { a })).to.equal(
				false
			)
		end)

		it("shows the ! outside the spa, and inside only in sight", function()
			local spa = Vector3.new(0, 0, 0)
			local far = Vector3.new(TownGiftRules.SIGHT + 50, 0, 0)
			expect(
				TownGiftRules.markerShown(Vector3.new(TownGiftRules.SPA_RADIUS + 5, 0, 0), far, spa)
			).to.equal(true)
			expect(TownGiftRules.markerShown(Vector3.new(1, 0, 0), far, spa)).to.equal(false)
			expect(TownGiftRules.markerShown(Vector3.new(1, 0, 0), Vector3.new(20, 0, 0), spa)).to.equal(
				true
			)
			expect(TownGiftRules.markerShown(nil, far, spa)).to.equal(false)
			expect(TownGiftRules.markerShown(Vector3.new(1, 0, 0), far, nil)).to.equal(true)
		end)

		it("rolls a strip that lands on the reward with no rarer card beside it", function()
			local won = TownGiftRules.REWARDS[1]
			local k = 0
			local ids = TownGiftRules.strip(won, 40, 34, function()
				k += 1
				return (k * 0.37) % 1
			end)
			expect(#ids).to.equal(40)
			expect(ids[34]).to.equal(won.id)
			for _, index in { 33, 35 } do
				local beside = TownGiftRules.byId(ids[index])
				expect(beside).to.be.ok()
				expect(TownGiftRules.rank((beside :: any).rarity) <= TownGiftRules.rank(won.rarity)).to.equal(
					true
				)
			end
			expect(TownGiftRules.byId("nope")).to.equal(nil)
			expect(TownGiftRules.byId(5)).to.equal(nil)
		end)
	end)
end
