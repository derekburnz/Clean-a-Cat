--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CodeRules = require(Shared:WaitForChild("CodeRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	local DAY = 24 * 3600
	-- 2026-12-08 00:00 UTC
	local DEC8 = 1767225600 + 341 * DAY

	describe("CodeRules (issue 1769, switch codes)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CodeRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, CodeRules.FLAG) ~= nil).to.equal(true)
		end)

		it("reads typed text as capitals and digits only", function()
			expect(CodeRules.normalize(" cat cafe 1 ")).to.equal("CATCAFE1")
			expect(CodeRules.normalize("Spa2026")).to.equal("SPA2026")
			expect(CodeRules.normalize("ab")).to.equal(nil)
			expect(CodeRules.normalize("cat-cafe")).to.equal(nil)
			expect(CodeRules.normalize(string.rep("A", 21))).to.equal(nil)
			expect(CodeRules.normalize(string.rep("A", 500))).to.equal(nil)
			expect(CodeRules.normalize(5)).to.equal(nil)
			expect(CodeRules.normalize(nil)).to.equal(nil)
		end)

		it("keeps only codes with a known reward and an end day", function()
			local list = CodeRules.cleanList({
				LAUNCH = { coins = 500, ends = "2026-12-31" },
				CRATES = { crate = "Basic", count = 50, ends = "2026-12-31" },
				SOAP = { supply = "Soap", count = 5, ends = "2026-12-31" },
				NOEND = { coins = 10 },
				BADDAY = { coins = 10, ends = "2026-13-01" },
				lower = { coins = 10, ends = "2026-12-31" },
				TOOMUCH = { coins = 10 ^ 9, ends = "2026-12-31" },
				NOTHING = { ends = "2026-12-31" },
				BADNAME = { crate = "../x", ends = "2026-12-31" },
			})
			expect(list.LAUNCH.reward.coins).to.equal(500)
			expect(list.LAUNCH.ends).to.equal(1767225600 + 365 * DAY)
			expect(list.CRATES.reward.crate).to.equal("Basic")
			expect(list.CRATES.reward.count).to.equal(1)
			expect(list.SOAP.reward.supply).to.equal("Soap")
			expect(list.SOAP.reward.count).to.equal(5)
			for _, gone in { "NOEND", "BADDAY", "LOWER", "lower", "TOOMUCH", "NOTHING", "BADNAME" } do
				expect(list[gone]).to.equal(nil)
			end
			expect(next(CodeRules.cleanList("nope"))).to.equal(nil)
		end)

		it("pays a code once and never after its end day", function()
			local list = CodeRules.cleanList({ LAUNCH = { coins = 500, ends = "2026-12-08" } })
			local reward = CodeRules.check(list, {}, "LAUNCH", DEC8 + DAY - 1)
			expect(reward and reward.coins).to.equal(500)
			expect(CodeRules.check(list, {}, "LAUNCH", DEC8 + DAY)).to.equal(nil)
			expect(CodeRules.check(list, { "LAUNCH" }, "LAUNCH", DEC8)).to.equal(nil)
			expect(CodeRules.check(list, {}, "OTHER", DEC8)).to.equal(nil)
			expect(CodeRules.check(list, {}, nil, DEC8)).to.equal(nil)
			expect(CodeRules.picture({ coins = 1, count = 1 })).to.equal("Coins")
			expect(CodeRules.picture({ crate = "Basic", count = 1 })).to.equal("Crate")
			expect(CodeRules.picture({ supply = "Soap", count = 1 })).to.equal("Gift")
		end)

		it("keeps at most USED_MAX used codes, newest last, no repeats", function()
			local used: { string } = {}
			for i = 1, CodeRules.USED_MAX + 5 do
				used = CodeRules.remember(used, "CODE" .. i)
			end
			expect(#used).to.equal(CodeRules.USED_MAX)
			expect(used[1]).to.equal("CODE6")
			expect(used[#used]).to.equal("CODE" .. (CodeRules.USED_MAX + 5))
			local clean = CodeRules.cleanUsed({ "AAA", "aaa", "BBB", 5, "x" })
			expect(#clean).to.equal(2)
			expect(clean[1]).to.equal("AAA")
			expect(clean[2]).to.equal("BBB")
		end)

		it("drops ended and removed codes from the used list, only with a list read", function()
			local list = CodeRules.cleanList({
				LIVE = { coins = 5, ends = "2026-12-31" },
				OLD = { coins = 5, ends = "2026-12-01" },
			})
			local kept = CodeRules.prune({ "LIVE", "OLD", "GONE" }, list, DEC8)
			expect(#kept).to.equal(1)
			expect(kept[1]).to.equal("LIVE")
			expect(#CodeRules.prune({ "LIVE", "OLD" }, {}, DEC8)).to.equal(2)
		end)

		it("names why a code pays nothing (issue 2772, switch codeWhy)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CodeRules.WHY_FLAG]).to.equal(true)
			local list = CodeRules.cleanList({
				LIVE = { coins = 100, ends = "2026-12-31" },
				OLD = { coins = 100, ends = "2026-12-01" },
			})
			expect(CodeRules.why(list, {}, "NOPE", DEC8)).to.equal("bad")
			expect(CodeRules.why(list, {}, nil, DEC8)).to.equal("bad")
			expect(CodeRules.why(list, {}, "OLD", DEC8)).to.equal("ended")
			expect(CodeRules.why(list, { "LIVE" }, "LIVE", DEC8)).to.equal("used")
			expect(CodeRules.why({}, {}, "LIVE", DEC8)).to.equal("bad")
			for _, why in { "bad", "ended", "used", "wait" } do
				expect(table.find(CodeRules.WHY, why) ~= nil).to.equal(true)
			end
		end)

		it("says exactly what a code gives (issue 4617, switch codeRewards)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CodeRules.REWARDS_FLAG]).to.equal(true)
			local function on(flag: string): boolean
				return flag == "cratePics" or flag == "crateTypes" or flag == "crateKinds"
			end
			local function shows(reward: CodeRules.Reward): string
				local s = CodeRules.shown(reward, on)
				return `{s.icon} {s.amount} {s.name}`
			end
			expect(shows({ coins = 500, count = 1 })).to.equal("Coins 500 Coins")
			expect(shows({ coins = 100000, count = 1 })).to.equal("Coins 100,000 Coins")
			expect(CodeRules.shown({ crate = "normal", count = 3 }, on).icon).to.equal(
				"CrateBubble"
			)
			expect(CodeRules.shown({ crate = "good", count = 1 }, on).icon).to.equal("CrateRoyal")
			expect(CodeRules.shown({ crate = "garden", count = 1 }, on).icon).to.equal(
				"CrateGarden"
			)
			expect(CodeRules.shown({ crate = "garden", count = 2 }, on).amount).to.equal("x2")
			expect(shows({ supply = "SpeedySoap", count = 5 })).to.equal(
				"SupplySoap x5 Speedy Soap"
			)
			expect(shows({ supply = "Nope", count = 1 })).to.equal("Gift x1 Gift")
			expect(CodeRules.gotWords({ coins = 1500, count = 1 })).to.equal("1,500 coins")
			expect(CodeRules.gotWords({ crate = "garden", count = 1 })).to.equal("1 Garden Crate")
			expect(CodeRules.gotWords({ crate = "garden", count = 3 })).to.equal("3 Garden Crates")
			local soap: CodeRules.Reward = { supply = "SpeedySoap", count = 5 }
			expect(CodeRules.gotWords(soap)).to.equal("5 Speedy Soap")
			expect(CodeRules.gotWords(soap, 2, 30)).to.equal("2 Speedy Soap and 30 coins")
			expect(CodeRules.gotWords(soap, 0, 50)).to.equal("50 coins")
		end)

		it("limits tries to one each TRY_GAP seconds and TRIES_PER_MINUTE a minute", function()
			local ok, tries = CodeRules.canTry({}, 100)
			expect(ok).to.equal(true)
			ok, tries = CodeRules.canTry(tries, 101)
			expect(ok).to.equal(false)
			local at = 100
			local allowed = 1
			for _ = 1, 30 do
				at += CodeRules.TRY_GAP
				local yes
				yes, tries = CodeRules.canTry(tries, at)
				if yes then
					allowed += 1
				end
			end
			expect(allowed <= CodeRules.TRIES_PER_MINUTE + 1).to.equal(true)
			ok = CodeRules.canTry(tries, at + 61)
			expect(ok).to.equal(true)
		end)
	end)
end
