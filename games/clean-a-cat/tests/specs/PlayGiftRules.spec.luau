--!strict
return function()
	local PlayGiftRules = require(game:GetService("ReplicatedStorage").Shared.PlayGiftRules)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
	local SupplyRules = require(game:GetService("ReplicatedStorage").Shared.SupplyRules)

	local function record(day: number, seconds: number, got: number): any
		return { day = day, seconds = seconds, got = got }
	end

	describe("PlayGiftRules", function()
		it("has five gifts at 2, 5, 10, 20 and 30 minutes", function()
			expect(#PlayGiftRules.STEPS).to.equal(5)
			local minutes = { 2, 5, 10, 20, 30 }
			for index, step in PlayGiftRules.STEPS do
				expect(step.at).to.equal(minutes[index] * 60)
			end
		end)

		it("pays coins, supplies, coins, a Finish now and a crate that exists", function()
			local steps = PlayGiftRules.STEPS
			expect(steps[1].reward.coins).to.be.ok()
			expect(steps[2].reward.supplies).to.be.ok()
			expect(steps[3].reward.coins).to.be.ok()
			expect(steps[4].reward.credit).to.be.ok()
			expect(CrateRules.cleanKind(steps[5].reward.crate)).to.equal(steps[5].reward.crate)
		end)

		it(
			"gives Bubble Bombs in place of the Finish now with noSkipRewards on (issue 4736)",
			function()
				for _, pair in
					{
						{ PlayGiftRules.STEPS, PlayGiftRules.NO_SKIP_STEPS },
						{ PlayGiftRules.HOUR_STEPS, PlayGiftRules.NO_SKIP_HOUR_STEPS },
					}
				do
					local old, new = pair[1], pair[2]
					expect(#new).to.equal(#old)
					local changed = 0
					for index, step in new do
						expect(step.at).to.equal(old[index].at)
						expect(step.reward.credit).to.equal(nil)
						local was = old[index].reward
						if was.credit then
							changed += 1
							expect(step.at).to.equal(20 * 60)
							local gift = (step.reward.supplies :: any)[1]
							expect(gift.item).to.equal(SupplyRules.BOMB)
							-- worth at least the skip, by the lower of the two price lists
							local each = (SupplyRules.info(gift.item) :: SupplyRules.Info).worth
							expect(gift.uses * each >= (was.worth :: number)).to.equal(true)
						else
							expect(step.reward).to.equal(was)
						end
					end
					expect(changed).to.equal(1)
				end
			end
		)

		it("reads a missing or broken record as a fresh one", function()
			local clean = PlayGiftRules.clean(nil)
			expect(clean.day).to.equal(0)
			expect(clean.seconds).to.equal(0)
			expect(clean.got).to.equal(0)
			local broken = PlayGiftRules.clean({ day = "x", seconds = -5, got = 99 })
			expect(broken.day).to.equal(0)
			expect(broken.seconds).to.equal(0)
			expect(broken.got).to.equal(PlayGiftRules.MAX_STEPS)
			local nan = PlayGiftRules.clean({ day = 3, seconds = 0 / 0, got = 1.7 })
			expect(nan.seconds).to.equal(0)
			expect(nan.got).to.equal(1)
		end)

		it("starts again on a new day and keeps the same day", function()
			local today = record(10, 400, 2)
			expect(PlayGiftRules.forDay(today, 10)).to.equal(today)
			local fresh = PlayGiftRules.forDay(today, 11)
			expect(fresh.day).to.equal(11)
			expect(fresh.seconds).to.equal(0)
			expect(fresh.got).to.equal(0)
		end)

		it("adds play time, capping a long gap and never going back", function()
			expect(PlayGiftRules.add(record(1, 100, 0), 5).seconds).to.equal(105)
			expect(PlayGiftRules.add(record(1, 100, 0), 600).seconds).to.equal(
				100 + PlayGiftRules.MAX_TICK
			)
			expect(PlayGiftRules.add(record(1, 100, 0), -50).seconds).to.equal(100)
			expect(PlayGiftRules.add(record(1, 100, 0), 0 / 0).seconds).to.equal(100)
		end)

		it("gives gifts in order, only once their time has come", function()
			expect(PlayGiftRules.ready(record(1, 119, 0))).to.equal(nil)
			expect(PlayGiftRules.ready(record(1, 120, 0))).to.equal(1)
			expect(PlayGiftRules.ready(record(1, 120, 1))).to.equal(nil)
			expect(PlayGiftRules.ready(record(1, 1800, 1))).to.equal(2)
			expect(PlayGiftRules.ready(record(1, 1800, 4))).to.equal(5)
			expect(PlayGiftRules.ready(record(1, 5000, 5))).to.equal(nil)
		end)

		it("counts the gifts that wait", function()
			expect(PlayGiftRules.waiting(0, 0)).to.equal(0)
			expect(PlayGiftRules.waiting(300, 0)).to.equal(2)
			expect(PlayGiftRules.waiting(300, 1)).to.equal(1)
			expect(PlayGiftRules.waiting(1800, 5)).to.equal(0)
		end)

		it("fills the ring toward the next gift", function()
			expect(PlayGiftRules.ringFill(0, 0)).to.equal(0)
			expect(PlayGiftRules.ringFill(60, 0)).to.equal(0.5)
			expect(PlayGiftRules.ringFill(120, 0)).to.equal(1)
			expect(PlayGiftRules.ringFill(210, 1)).to.equal(0.5)
			expect(PlayGiftRules.ringFill(9999, 5)).to.equal(1)
		end)

		it("marks each tile taken, waiting, next or later", function()
			local tiles = PlayGiftRules.tiles(310, 1)
			expect(tiles[1]).to.equal("got")
			expect(tiles[2]).to.equal("ready")
			expect(tiles[3]).to.equal("next")
			expect(tiles[4]).to.equal("later")
			expect(tiles[5]).to.equal("later")
		end)

		it("has ten hour steps at steady gaps, each with short words", function()
			local steps = PlayGiftRules.HOUR_STEPS
			expect(#steps).to.equal(10)
			local minutes = { 1, 5, 10, 15, 20, 25, 30, 40, 50, 60 }
			for index, step in steps do
				expect(step.at).to.equal(minutes[index] * 60)
				expect(step.reward.text).to.be.a("string")
			end
			expect(PlayGiftRules.MAX_STEPS).to.equal(10)
			expect(CrateRules.cleanKind(steps[7].reward.crate)).to.equal(steps[7].reward.crate)
			expect(CrateRules.cleanKind(steps[10].reward.crate)).to.equal(steps[10].reward.crate)
		end)

		it("plays the five step ladder with playGiftSteps off", function()
			expect(PlayGiftRules.steps()).to.equal(PlayGiftRules.STEPS)
		end)

		it("calls the last gift's crate by its name in the Crates window (issue 4390)", function()
			local last = PlayGiftRules.HOUR_STEPS[#PlayGiftRules.HOUR_STEPS].reward
			local function live(_: string): boolean
				return true
			end
			expect(last.crate).to.equal("good")
			expect(PlayGiftRules.notice(last, live)).to.equal(
				`Play gift: {CrateRules.nameOf("good", true, true)}!`
			)
			expect(PlayGiftRules.notice(last, live)).to.equal("Play gift: Royal Crate!")
			expect(PlayGiftRules.notice({ coins = 50, text = "50 coins" }, live)).to.equal(
				"Play gift: 50 coins!"
			)
		end)

		it("finds every waiting gift for Claim all, in order", function()
			expect(PlayGiftRules.readyThrough(record(1, 100, 0))).to.equal(nil)
			expect(PlayGiftRules.readyThrough(record(1, 120, 0))).to.equal(1)
			expect(PlayGiftRules.readyThrough(record(1, 700, 0))).to.equal(3)
			expect(PlayGiftRules.readyThrough(record(1, 700, 3))).to.equal(nil)
			expect(PlayGiftRules.readyThrough(record(1, 9999, 2))).to.equal(5)
		end)

		it("reads the client attributes safely", function()
			expect(PlayGiftRules.secondsFrom(nil, 100)).to.equal(nil)
			expect(PlayGiftRules.secondsFrom(40, 100)).to.equal(60)
			expect(PlayGiftRules.secondsFrom(200, 100)).to.equal(0)
			expect(PlayGiftRules.gotFrom("2")).to.equal(0)
			expect(PlayGiftRules.gotFrom(3)).to.equal(3)
			expect(PlayGiftRules.clock(65)).to.equal("1:05")
			expect(PlayGiftRules.clock(0)).to.equal("")
			expect(PlayGiftRules.minutesText(1)).to.equal("2 min")
		end)
	end)
end
