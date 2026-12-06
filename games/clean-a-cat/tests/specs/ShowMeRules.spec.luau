--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))
local ShowMeRules = require(Shared:WaitForChild("ShowMeRules"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

local function keyOf(row: string): string
	return row
end

return function()
	describe("ShowMeRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShowMeRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, ShowMeRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps a Show me card up longer only with the switch on", function()
			expect(ShowMeRules.stay(only(), true, 6)).to.equal(6)
			expect(ShowMeRules.stay(only("showMeRow"), false, 6)).to.equal(6) -- an OK card goes as before
			expect(ShowMeRules.stay(only("showMeRow"), true, 6)).to.equal(ShowMeRules.STAY_SECONDS)
			expect(ShowMeRules.stay(only("showMeRow"), true, 45)).to.equal(45) -- never shorter than before
			expect(ShowMeRules.STAY_SECONDS >= 15).to.equal(true)
		end)

		it("names no row with the switch off", function()
			for _, id in BubbleRules.IDS do
				expect(ShowMeRules.row(id, only())).to.equal(nil)
			end
		end)

		it("names the row each Build window card is about", function()
			local on = only("showMeRow")
			local soap = ShowMeRules.row("newSoap", on) :: ShowMeRules.Row
			expect(soap.kind).to.equal("tool")
			expect(soap.id).to.equal("BubbleSoap")
			expect(ShowMeRules.key(soap)).to.equal("tool_BubbleSoap")
			expect((ShowMeRules.row("wetCat", on) :: ShowMeRules.Row).id).to.equal("Dryer")
			expect((ShowMeRules.row("longBuild", on) :: ShowMeRules.Row).id).to.equal("VipRoom")
			expect((ShowMeRules.row("longBuildTub", on) :: ShowMeRules.Row).id).to.equal("ThirdTub")
			expect((ShowMeRules.row("build", on) :: ShowMeRules.Row).kind).to.equal("build")
		end)

		it("covers every card whose Show me opens the Build window", function()
			local on = only("showMeRow", "menuOnly", "buildWindow")
			for id, window in MenuRules.CARD_WINDOWS do
				if window == "Build" then
					expect(ShowMeRules.row(id, on) ~= nil).to.equal(true)
				else
					expect(ShowMeRules.row(id, on)).to.equal(nil)
				end
			end
		end)

		it("leaves the other cards alone", function()
			local on = only("showMeRow")
			for _, id in { "firstCustomer", "special", "crate", "hireJo", "hotel", "gift", "nope" } do
				expect(ShowMeRules.row(id, on)).to.equal(nil)
			end
		end)

		it("draws the marked row first and keeps the others in order", function()
			local rows = { "a", "b", "c", "d" }
			local first = ShowMeRules.first(rows, keyOf, "c")
			expect(table.concat(first, ",")).to.equal("c,a,b,d")
			expect(table.concat(rows, ",")).to.equal("a,b,c,d") -- the list given is not changed
			expect(ShowMeRules.first(rows, keyOf, nil)).to.equal(rows)
			expect(ShowMeRules.first(rows, keyOf, "zz")).to.equal(rows) -- not in this tab: nothing moves
		end)
	end)
end
