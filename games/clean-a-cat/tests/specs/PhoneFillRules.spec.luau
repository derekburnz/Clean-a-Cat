--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PhoneFillRules = require(Shared:WaitForChild("PhoneFillRules"))

return function()
	describe("PhoneFillRules", function()
		it("is off by default (issue 3239)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PhoneFillRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, PhoneFillRules.FLAG) ~= nil).to.equal(true)
		end)

		it("needs windowFit too", function()
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(PhoneFillRules.on(only("phoneFill", "windowFit"))).to.equal(true)
			expect(PhoneFillRules.on(only("phoneFill"))).to.equal(false)
			expect(PhoneFillRules.on(only("windowFit"))).to.equal(false)
		end)

		it("lists the eleven small windows of the all menus pass", function()
			local count = 0
			for name, rule in PhoneFillRules.WINDOWS do
				count += 1
				expect(type(name)).to.equal("string")
				-- a pop up with one choice stays compact, but never under about 60% of a phone's free width
				expect(rule.least >= 0.6 and rule.least <= 0.95).to.equal(true)
			end
			expect(count).to.equal(11)
		end)

		it("applies only on a phone with the switch on", function()
			expect(PhoneFillRules.rule("Rename", true, true, true) ~= nil).to.equal(true)
			expect(PhoneFillRules.rule("Rename", false, true, true)).to.equal(nil) -- the switch off
			expect(PhoneFillRules.rule("Rename", true, false, true)).to.equal(nil) -- a short desktop window
			expect(PhoneFillRules.rule("Rename", true, true, false)).to.equal(nil) -- a tablet
			expect(PhoneFillRules.rule("Shop", true, true, true)).to.equal(nil) -- not a listed window
		end)

		it("asks for a wider card, never wider than the room", function()
			local rename = PhoneFillRules.WINDOWS.Rename
			expect(PhoneFillRules.width(rename, 520, 876)).to.equal(640)
			expect(PhoneFillRules.width(rename, 520, 600)).to.equal(600)
			expect(PhoneFillRules.width(rename, 700, 600)).to.equal(700) -- never narrower than it was
			expect(PhoneFillRules.width(rename, 520, 0)).to.equal(520) -- the room not known yet
			local gift = PhoneFillRules.WINDOWS.Gift
			expect(PhoneFillRules.width(gift, 760, 876)).to.equal(876)
			local queue = PhoneFillRules.WINDOWS.Queue
			expect(PhoneFillRules.width(queue, 668, 876)).to.equal(668) -- it only grows
		end)

		it("grows a window as far as the room allows both ways", function()
			local rename = PhoneFillRules.WINDOWS.Rename
			local side, edge = PhoneFillRules.SIDE, PhoneFillRules.EDGE
			-- a Galaxy A06: 705 x 276 under the top bar; the card 480 x 210 with its X
			local times = PhoneFillRules.grow(rename, 480, 210, 705, 276)
			expect(times > 1).to.equal(true)
			expect(480 * times <= 705 - 2 * side + 0.001).to.equal(true)
			expect(210 * times <= 276 - 2 * edge + 0.001).to.equal(true)
			-- the height stops it first here
			expect(math.abs(210 * times - (276 - 2 * edge)) < 0.001).to.equal(true)
			-- a wide flat card: the width stops it
			local wide = PhoneFillRules.grow(rename, 600, 150, 705, 276)
			expect(math.abs(600 * wide - (705 - 2 * side)) < 0.001).to.equal(true)
		end)

		it("never shrinks a window and never grows it past the cap", function()
			local rename = PhoneFillRules.WINDOWS.Rename
			expect(PhoneFillRules.grow(rename, 700, 270, 705, 276)).to.equal(1)
			expect(PhoneFillRules.grow(rename, 100, 50, 705, 276)).to.equal(PhoneFillRules.GROW_MAX)
			expect(PhoneFillRules.grow(rename, 0, 0, 705, 276)).to.equal(1)
		end)

		it("leaves a tab group's windows at the screen's own scale", function()
			-- Play gifts and Gift are tabs of one window: its tabs share one scale (tabRowStill)
			expect(PhoneFillRules.grow(PhoneFillRules.WINDOWS.PlayGifts, 100, 50, 705, 276)).to.equal(
				1
			)
			expect(PhoneFillRules.grow(PhoneFillRules.WINDOWS.Gift, 100, 50, 705, 276)).to.equal(1)
		end)

		it("measures a card's share of the free width", function()
			expect(PhoneFillRules.share(423, 705)).to.equal(0.6)
			expect(PhoneFillRules.share(423, 0)).to.equal(0)
		end)
	end)
end
