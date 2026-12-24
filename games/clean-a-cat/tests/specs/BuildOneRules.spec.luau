--!strict
return function()
	local BuildOneRules = require(game:GetService("ReplicatedStorage").Shared.BuildOneRules)

	local function flags(list: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(list, name) ~= nil
		end
	end

	describe("BuildOneRules (buildOne, issue 4141)", function()
		it("names its switch and words", function()
			expect(BuildOneRules.FLAG).to.equal("buildOne")
			expect(BuildOneRules.READY_WORD).to.equal("Ready")
			expect(BuildOneRules.READY_ICON).to.equal("Check")
		end)

		it("is on only with the strip and its cards", function()
			expect(BuildOneRules.on(flags({ "buildOne", "buildNow", "buildPin" }))).to.equal(true)
			expect(BuildOneRules.on(flags({ "buildNow", "buildPin" }))).to.equal(false)
			expect(BuildOneRules.on(flags({ "buildOne", "buildPin" }))).to.equal(false)
			expect(BuildOneRules.on(flags({ "buildOne", "buildNow" }))).to.equal(false)
		end)

		it("takes the finish words out of a ready row's line on every device", function()
			expect(BuildOneRules.readySay("2 tubs: Click to finish")).to.equal("2 tubs")
			expect(BuildOneRules.readySay("2 tubs: Tap to finish")).to.equal("2 tubs")
			expect(BuildOneRules.readySay("3 seats · Press to finish")).to.equal("3 seats")
			expect(BuildOneRules.readySay("Tap to finish")).to.equal("")
		end)

		it("leaves any other line alone", function()
			expect(BuildOneRules.readySay("2 tubs")).to.equal("2 tubs")
			expect(BuildOneRules.readySay("Ready in 30s")).to.equal("Ready in 30s")
			expect(BuildOneRules.readySay("Wait for the build to finish")).to.equal(
				"Wait for the build to finish"
			)
			expect(BuildOneRules.readySay("")).to.equal("")
		end)

		it("keeps the name and the words on one line only when both fit", function()
			expect(BuildOneRules.oneLine(600, 150, 180)).to.equal(true)
			expect(BuildOneRules.oneLine(330, 150, 180)).to.equal(true)
			-- a little short: both shrink alike and stay on the line; a lot short: the name goes over the words
			expect(BuildOneRules.oneLine(264, 150, 180)).to.equal(true)
			expect(BuildOneRules.oneLine(263, 150, 180)).to.equal(false)
			expect(BuildOneRules.oneLine(0 / 0, 150, 180)).to.equal(false)
		end)

		it("lets a ready bar grow only with the switch", function()
			expect(BuildOneRules.grows(false, false)).to.equal(true)
			expect(BuildOneRules.grows(true, false)).to.equal(false)
			expect(BuildOneRules.grows(true, true)).to.equal(true)
		end)
	end)
end
