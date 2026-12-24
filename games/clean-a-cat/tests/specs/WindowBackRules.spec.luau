--!strict
return function()
	local WindowBackRules = require(game:GetService("ReplicatedStorage").Shared.WindowBackRules)

	local function openSet(names: { string }): (string) -> boolean
		return function(window: string): boolean
			return table.find(names, window) ~= nil
		end
	end

	describe("WindowBackRules.parentFor", function()
		it("goes back to the window each child is opened from", function()
			expect(WindowBackRules.parentFor("CrateShelf", openSet({ "Pets" }))).to.equal("Pets")
			expect(WindowBackRules.parentFor("Feedback", openSet({ "Settings" }))).to.equal(
				"Settings"
			)
			expect(WindowBackRules.parentFor("HelperLook", openSet({ "Helpers" }))).to.equal(
				"Helpers"
			)
			expect(WindowBackRules.parentFor("Rename", openSet({ "Helpers" }))).to.equal("Helpers")
			expect(WindowBackRules.parentFor("Pets", openSet({ "Helpers" }))).to.equal("Helpers")
			expect(WindowBackRules.parentFor("Shop", openSet({ "Helpers" }))).to.equal("Helpers")
			expect(WindowBackRules.parentFor("Advent", openSet({ "EventBooth" }))).to.equal(
				"EventBooth"
			)
			expect(WindowBackRules.parentFor("SnowGlobe", openSet({ "EventBooth" }))).to.equal(
				"EventBooth"
			)
			expect(WindowBackRules.parentFor("Crate", openSet({ "CrateShelf" }))).to.equal(
				"CrateShelf"
			)
			-- issue 2771: windows the Shop opens go back to the Shop
			expect(WindowBackRules.parentFor("Crate", openSet({ "Shop" }))).to.equal("Shop")
			expect(WindowBackRules.parentFor("CatPass", openSet({ "Shop" }))).to.equal("Shop")
			expect(WindowBackRules.parentFor("Starter", openSet({ "Shop" }))).to.equal("Shop")
		end)

		it("sends Profile back to Settings only with padKeep on (issue 3294)", function()
			local function isOn(key: string): boolean
				return key == "padKeep"
			end
			local function isOff(_key: string): boolean
				return false
			end
			expect(WindowBackRules.parentFor("Profile", openSet({ "Settings" }), isOn)).to.equal(
				"Settings"
			)
			expect(WindowBackRules.parentFor("Profile", openSet({ "Settings" }), isOff)).to.equal(
				nil
			)
			expect(WindowBackRules.parentFor("Profile", openSet({ "Settings" }))).to.equal(nil)
			expect(WindowBackRules.parentFor("Feedback", openSet({ "Settings" }), isOff)).to.equal(
				"Settings"
			)
		end)

		it("has no parent when opened from the HUD or another window", function()
			expect(WindowBackRules.parentFor("Pets", openSet({}))).to.equal(nil)
			expect(WindowBackRules.parentFor("Advent", openSet({ "Checkin" }))).to.equal(nil)
			expect(WindowBackRules.parentFor("Crate", openSet({ "Quests" }))).to.equal(nil)
			expect(WindowBackRules.parentFor("Settings", openSet({ "Pets" }))).to.equal(nil)
			expect(WindowBackRules.parentFor("CatPass", openSet({ "Quests" }))).to.equal(nil)
			expect(WindowBackRules.parentFor("Starter", openSet({}))).to.equal(nil)
		end)

		it("never points a window at itself and has no loops", function()
			for child in WindowBackRules.PARENTS do
				local seen = { [child] = true }
				local at: string? = child
				for _ = 1, 20 do
					local parents = WindowBackRules.PARENTS[at :: string]
					if parents == nil then
						at = nil
						break
					end
					at = parents[1]
					expect(seen[at :: string]).to.equal(nil)
					seen[at :: string] = true
				end
				expect(at).to.equal(nil)
			end
		end)
	end)

	describe("WindowBackRules.byX", function()
		it("counts a close right after the X press only", function()
			expect(WindowBackRules.byX(10, 10.1)).to.equal(true)
			expect(WindowBackRules.byX(10, 11)).to.equal(false)
			expect(WindowBackRules.byX(nil, 10)).to.equal(false)
			expect(WindowBackRules.byX(11, 10)).to.equal(false)
		end)
	end)

	describe("WindowBackRules.oneStep", function()
		it("goes back one step on B or the X whatever tapOutBack says", function()
			expect(WindowBackRules.oneStep(true, nil, nil, 10, false)).to.equal(true)
			expect(WindowBackRules.oneStep(false, 10, nil, 10.1, false)).to.equal(true)
			expect(WindowBackRules.oneStep(false, 10, nil, 10.1, true)).to.equal(true)
		end)

		it("counts a tap on the dim outside only with tapOutBack on (issue 4140)", function()
			expect(WindowBackRules.oneStep(false, nil, 10, 10.1, false)).to.equal(false)
			expect(WindowBackRules.oneStep(false, nil, 10, 10.1, true)).to.equal(true)
			expect(WindowBackRules.oneStep(false, nil, 10, 11, true)).to.equal(false)
			expect(WindowBackRules.oneStep(false, nil, nil, 10, true)).to.equal(false)
		end)
	end)
end
