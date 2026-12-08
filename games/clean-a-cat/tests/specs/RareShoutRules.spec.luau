--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local RareShoutRules = require(Shared:WaitForChild("RareShoutRules"))
	local ToastRules = require(Shared:WaitForChild("ToastRules"))

	local function petRarity(name: string): string?
		return if name == "Blaze" then "Legendary" elseif name == "Mochi" then "Common" else nil
	end
	local function catRarity(name: string): string?
		return if name == "Starcoat" then "Legendary" else nil
	end
	local function decode(text: string): unknown
		if text == "json" then
			return { kind = "rare", who = "Ana", what = "Blaze", sort = "pet", tag = "t1" }
		end
		error("not JSON")
	end

	describe("RareShoutRules", function()
		it("reads a Legendary pet or cat shout", function()
			local shout = RareShoutRules.parse("json", decode, petRarity, catRarity)
			expect(shout).to.be.ok()
			expect((shout :: any).who).to.equal("Ana")
			local cat = RareShoutRules.parse(
				RareShoutRules.message("Bo 2", "Starcoat", "cat", "t2"),
				decode,
				petRarity,
				catRarity
			)
			expect((cat :: any).sort).to.equal("cat")
		end)

		it("ignores forged or plain shouts", function()
			local function parse(message: any)
				return RareShoutRules.parse(message, decode, petRarity, catRarity)
			end
			expect(parse("nonsense")).to.equal(nil)
			expect(parse({ kind = "rare", who = "Ana", what = "Mochi", sort = "pet", tag = "" })).to.equal(
				nil
			)
			expect(parse({ kind = "rare", who = "Ana", what = "Blaze", sort = "cat", tag = "" })).to.equal(
				nil
			)
			expect(
				parse({ kind = "rare", who = "<b>x</b>", what = "Blaze", sort = "pet", tag = "" })
			).to.equal(nil)
			expect(parse({
				kind = "rare",
				who = string.rep("a", 21),
				what = "Blaze",
				sort = "pet",
				tag = "",
			})).to.equal(nil)
			expect(parse({ kind = "rare", who = "Ana", what = "Blaze", sort = "pet" })).to.equal(
				nil
			)
		end)

		it("says who found what, and the toast knows it", function()
			local text = RareShoutRules.text("Ana", "Blaze", "pet")
			expect(text).to.equal("Ana found Blaze, a Legendary pet!")
			expect(RareShoutRules.isShout(text)).to.equal(true)
			expect(RareShoutRules.isShout(RareShoutRules.text("Someone", "Starcoat", "cat"))).to.equal(
				true
			)
			expect(RareShoutRules.isShout("You got Blaze! Legendary, +8%")).to.equal(false)
			expect(ToastRules.lookOf(text, "info")).to.equal("rare")
			local seconds, short = ToastRules.times(text, 3, 1.5)
			expect(seconds).to.equal(RareShoutRules.SHOW_SECONDS)
			expect(short).to.equal(RareShoutRules.SHOW_SECONDS)
			expect(ToastRules.times("+12 coins", 3, 1.5)).to.equal(3)
		end)

		it("shows at most one each 30 s, queued, dropping old news", function()
			local line = RareShoutRules.newLine()
			local a = { who = "A", what = "Blaze", sort = "pet", tag = "a" } :: RareShoutRules.Shout
			local b = { who = "B", what = "Blaze", sort = "pet", tag = "b" } :: RareShoutRules.Shout
			RareShoutRules.push(line, a, 0)
			RareShoutRules.push(line, b, 1)
			expect(RareShoutRules.take(line, 1)).to.equal(a)
			expect(RareShoutRules.take(line, 20)).to.equal(nil)
			expect(RareShoutRules.take(line, 31)).to.equal(b)
			for index = 1, RareShoutRules.QUEUE_MAX + 2 do
				RareShoutRules.push(line, a, 40 + index)
			end
			expect(#line.shouts).to.equal(RareShoutRules.QUEUE_MAX)
			expect(RareShoutRules.take(line, 40 + RareShoutRules.MAX_WAIT + 10)).to.equal(nil)
			expect(#line.shouts).to.equal(0)
		end)
	end)
end
