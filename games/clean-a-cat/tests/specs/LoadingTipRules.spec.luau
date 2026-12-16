--!strict
-- LoadingTipRules (switch loadingTips, issue 3313): the loading screen's line of tips and updates: short true lines,
-- the newest updates whose switch is on, a different one each join and every few seconds.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("LoadingTipRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local function all(): boolean
		return true
	end

	describe("LoadingTipRules", function()
		it("keeps every tip short, with a picture", function()
			expect(#Rules.TIPS >= 5).to.equal(true)
			for _, tip in Rules.TIPS do
				expect(type(tip.icon)).to.equal("string")
				expect(tip.icon ~= "").to.equal(true)
				expect(#tip.say <= Rules.MAX_LETTERS).to.equal(true)
				expect(tip.new).to.equal(false)
			end
		end)

		it("puts the newest updates whose switch is on before the tips, one each", function()
			local updates = {
				{ icon = "Paw", name = "Old thing", date = "2026-12-01" },
				{ icon = "Brush", name = "Newest", date = "2026-12-15", flag = "a" },
				{ icon = "Star", name = "Off", date = "2026-12-16", flag = "off" },
				{ icon = "Gift", name = "Second", date = "2026-12-14" },
				{ icon = "Gift", name = "Third", date = "2026-12-13" },
				{ icon = "Gift", name = "Fourth", date = "2026-12-12" },
				"junk",
				{ icon = 4, name = "Bad", date = "2026-12-16" },
			}
			local list = Rules.items(updates, function(flag: string): boolean
				return flag ~= "off"
			end, all)
			expect(list[1].say).to.equal("New: Newest")
			expect(list[1].icon).to.equal("Brush")
			expect(list[1].new).to.equal(true)
			expect(list[2]).to.equal(Rules.TIPS[1])
			expect(list[3].say).to.equal("New: Second")
			expect(list[5].say).to.equal("New: Third")
			expect(list[7]).to.equal(Rules.TIPS[4]) -- only NEWS updates
			expect(#list).to.equal(#Rules.TIPS + Rules.NEWS)
		end)

		it("leaves out a picture the device does not know and is never empty", function()
			local list = Rules.items(
				{ { icon = "Nope", name = "X", date = "2026-12-15" } },
				all,
				function(icon: string): boolean
					return icon == "Star"
				end
			)
			expect(#list).to.equal(1)
			expect(list[1].icon).to.equal("Star")
			local none = Rules.items({}, all, function(): boolean
				return false
			end)
			expect(#none).to.equal(1)
		end)

		it("cuts a long update name on a word", function()
			local line = Rules.newLine("A very long name for one small update here")
			expect(#line <= Rules.MAX_LETTERS).to.equal(true)
			expect(line).to.equal("New: A very long name for one")
			expect(Rules.newLine("Short")).to.equal("New: Short")
		end)

		it("turns with each join and every few seconds", function()
			expect(Rules.index(5, 2, 0)).to.equal(3)
			expect(Rules.index(5, 3, 0)).to.equal(4)
			expect(Rules.index(5, 2, Rules.SECONDS - 0.1)).to.equal(3)
			expect(Rules.index(5, 2, Rules.SECONDS)).to.equal(4)
			expect(Rules.index(5, 4, Rules.SECONDS)).to.equal(1) -- wraps
			expect(Rules.index(5, nil, 0)).to.equal(1)
			expect(Rules.index(5, 0 / 0, 0 / 0)).to.equal(1)
			expect(Rules.index(0, 2, 0)).to.equal(1)
		end)

		it("ships off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)
	end)
end
