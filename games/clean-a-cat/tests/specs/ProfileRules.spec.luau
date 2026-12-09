--!strict
return function()
	local ProfileRules = require(game:GetService("ReplicatedStorage").Shared.ProfileRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	local facts = { playSeconds = 3725, badgeWashes = 0, pets = 4, builds = 6 }

	describe("ProfileRules (profile, issue 2192)", function()
		it("ships behind a switch that starts off, with its two remotes listed", function()
			expect(table.find(LiveFlags.KEYS, ProfileRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ProfileRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, ProfileRules.REQUEST)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, ProfileRules.REMOTE)).to.be.ok()
		end)

		it("has a tile with a picture for every counter, and a counter for every tile", function()
			local seen = {}
			for _, tile in ProfileRules.TILES do
				expect(ProfileRules.KINDS[tile.key]).to.be.ok()
				expect(#tile.icon > 0).to.equal(true)
				seen[tile.key] = true
			end
			for key in ProfileRules.KINDS do
				expect(seen[key]).to.equal(true)
			end
		end)

		it(
			"starts an old save at 0 and keeps all time but not the week when the week turns",
			function()
				local fresh = ProfileRules.clean(nil, 10)
				expect(fresh.week).to.equal(10)
				expect(next(fresh.all)).to.equal(nil)
				ProfileRules.add(fresh, "washes", 3)
				local saved = { week = fresh.week, all = fresh.all, wk = fresh.wk, later = true }
				local same = ProfileRules.clean(saved, 10)
				expect(same.all.washes).to.equal(3)
				expect(same.wk.washes).to.equal(3)
				local next_ = ProfileRules.clean(saved, 11)
				expect(next_.all.washes).to.equal(3)
				expect(next_.wk.washes).to.equal(nil)
			end
		)

		it("adds up, keeps the best stars and ignores unknown keys and bad numbers", function()
			local record =
				ProfileRules.clean({ all = { washes = 0 / 0, coins = math.huge, newer = 5 } }, 1)
			expect(record.all.washes).to.equal(0)
			expect(record.all.coins).to.equal(0)
			expect(record.all.newer).to.equal(5) -- a newer server's counter is kept
			ProfileRules.add(record, "coins", 120)
			ProfileRules.add(record, "coins", 30)
			ProfileRules.add(record, "bestStars", 4)
			ProfileRules.add(record, "bestStars", 2)
			ProfileRules.add(record, "bogus", 9)
			ProfileRules.add(record, "washes", -4)
			expect(record.all.coins).to.equal(150)
			expect(record.wk.coins).to.equal(150)
			expect(record.all.bestStars).to.equal(4)
			expect(record.all.bogus).to.equal(nil)
			expect(record.all.washes).to.equal(0)
		end)

		it(
			"reads time, pets and builds from the save and washes from the badges when higher",
			function()
				local record = ProfileRules.clean(nil, 1)
				ProfileRules.add(record, "washes", 2)
				ProfileRules.add(record, "pets", 1)
				local view = ProfileRules.view("Me", record, {
					playSeconds = facts.playSeconds,
					badgeWashes = 40,
					pets = facts.pets,
					builds = facts.builds,
				})
				expect(view.name).to.equal("Me")
				expect(view.all.seconds).to.equal(3725)
				expect(view.all.washes).to.equal(40)
				expect(view.week.washes).to.equal(2)
				expect(view.all.pets).to.equal(4)
				expect(view.week.pets).to.equal(1)
				expect(view.all.builds).to.equal(6)
				expect(view.week.friendWashes).to.equal(0)
			end
		)

		it("writes time, stars and big numbers the short way", function()
			expect(ProfileRules.text("seconds", 844)).to.equal("14m 04s")
			expect(ProfileRules.text("seconds", 3725)).to.equal("1h 02m")
			expect(ProfileRules.text("bestStars", 0)).to.equal("-")
			expect(ProfileRules.text("bestStars", 4)).to.equal("4 / 5")
			expect(ProfileRules.text("coins", 2072)).to.equal("2,072")
			expect(ProfileRules.text("coins", 1234567)).to.equal("1,234,567")
			expect(ProfileRules.text("washes", 7)).to.equal("7")
		end)

		it("skips coins that came from Robux, keeps earned ones (issue 2257)", function()
			expect(ProfileRules.fromRobux("IAP", "coin_pack")).to.equal(true)
			expect(ProfileRules.fromRobux("Gameplay", "catpass_paid")).to.equal(true)
			expect(ProfileRules.fromRobux("Gameplay", "tip_jar")).to.equal(false)
			expect(ProfileRules.fromRobux("Gameplay", "quest_reward")).to.equal(false)
		end)
	end)
end
