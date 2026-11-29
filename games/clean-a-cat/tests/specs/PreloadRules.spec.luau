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
	end)
end
