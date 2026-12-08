--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SettingsRules"))

return function()
	describe("SettingsRules.defaults", function()
		it("starts with full volume and both comfort toggles off, as a fresh copy", function()
			local s = SettingsRules.defaults()
			expect(s.music).to.equal(1)
			expect(s.sounds).to.equal(1)
			expect(s.lessShake).to.equal(false)
			expect(s.lessSparkle).to.equal(false)
			expect(s.hudSize).to.equal("normal")
			s.music = 0
			expect(SettingsRules.DEFAULTS.music).to.equal(1)
		end)
	end)

	describe("SettingsRules.level", function()
		it("keeps a level inside 0 to 1 and reads a broken one as the default", function()
			expect(SettingsRules.level(0.4, 1)).to.equal(0.4)
			expect(SettingsRules.level(-2, 1)).to.equal(0)
			expect(SettingsRules.level(3, 1)).to.equal(1)
			expect(SettingsRules.level(0 / 0, 0.5)).to.equal(0.5)
			expect(SettingsRules.level("1", 0.5)).to.equal(0.5)
			expect(SettingsRules.level(nil, 1)).to.equal(1)
		end)
	end)

	describe("SettingsRules.fromPointer and thumbCentre", function()
		it("maps the thumb's travel to 0..1 and back", function()
			-- a 200 px track at x 100 with a 40 px thumb: the thumb's middle travels from 120 to 280
			expect(SettingsRules.fromPointer(120, 100, 200, 40)).to.equal(0)
			expect(SettingsRules.fromPointer(280, 100, 200, 40)).to.equal(1)
			expect(SettingsRules.fromPointer(200, 100, 200, 40)).to.equal(0.5)
			expect(SettingsRules.fromPointer(0, 100, 200, 40)).to.equal(0)
			expect(SettingsRules.fromPointer(999, 100, 200, 40)).to.equal(1)
			expect(SettingsRules.thumbCentre(0, 200, 40)).to.equal(20)
			expect(SettingsRules.thumbCentre(1, 200, 40)).to.equal(180)
			expect(SettingsRules.thumbCentre(0.5, 200, 40)).to.equal(100)
		end)

		it("never divides by zero on a track no wider than its thumb", function()
			expect(SettingsRules.fromPointer(50, 0, 40, 40)).to.equal(0)
			expect(SettingsRules.thumbCentre(1, 30, 40)).to.equal(20)
		end)
	end)

	describe("SettingsRules.step", function()
		it(
			"walks down from full to 0 a quarter at a time, then back up, never jumping to silence",
			function()
				local level, dir = 1, 1
				local seen = {}
				for _ = 1, 6 do
					level, dir = SettingsRules.step(level, dir)
					table.insert(seen, level)
				end
				expect(table.concat(seen, ",")).to.equal("0.75,0.5,0.25,0,0.25,0.5")
			end
		)

		it("goes up from a level between steps to the next step", function()
			local level, dir = SettingsRules.step(0.6, 1)
			expect(level).to.equal(0.75)
			expect(dir).to.equal(1)
			level, dir = SettingsRules.step(0.6, -1)
			expect(level).to.equal(0.5)
			expect(dir).to.equal(-1)
		end)
	end)
	describe("SettingsRules HUD size (issue 2216)", function()
		it("reads a broken size as normal", function()
			expect(SettingsRules.hudSize("small")).to.equal("small")
			expect(SettingsRules.hudSize("large")).to.equal("large")
			expect(SettingsRules.hudSize("huge")).to.equal("normal")
			expect(SettingsRules.hudSize(nil)).to.equal("normal")
			expect(SettingsRules.hudSize(2)).to.equal("normal")
		end)
		it("scales smallest to largest", function()
			expect(SettingsRules.hudScale("small") < SettingsRules.hudScale("normal")).to.equal(
				true
			)
			expect(SettingsRules.hudScale("normal")).to.equal(1)
			expect(SettingsRules.hudScale("large") > 1).to.equal(true)
		end)
		it("never takes a quick menu picture under the 44 px tap", function()
			-- the short screen's 60 design px at the small phone's 0.75: Small would be 51, 38 real px
			local side = SettingsRules.quickSize(60, "small", 0.75)
			expect(side * 0.75 >= 44).to.equal(true)
			expect(SettingsRules.quickSize(84, "normal", 1)).to.equal(84)
			expect(SettingsRules.quickSize(84, "large", 1)).to.equal(101)
			expect(SettingsRules.quickSize(84, "small", 1.3)).to.equal(71)
		end)
	end)
end
