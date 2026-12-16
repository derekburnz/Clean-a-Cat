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

	describe("SettingsRules.startDefaults (halfVolume, issue 2530)", function()
		it("starts both sliders at half with the switch on and full with it off", function()
			local half = SettingsRules.startDefaults(true)
			expect(half.music).to.equal(0.5)
			expect(half.sounds).to.equal(0.5)
			expect(half.lessShake).to.equal(false)
			local full = SettingsRules.startDefaults(false)
			expect(full.music).to.equal(1)
			expect(full.sounds).to.equal(1)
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
	-- (saveSettings, issue 2316) the saved field and what a client sends
	describe("SettingsRules.clean", function()
		it("reads a missing or broken saved field as the defaults", function()
			for _, raw in { nil :: any, 5, "x", {} } do
				local s = SettingsRules.clean(raw)
				expect(SettingsRules.same(s, SettingsRules.defaults())).to.equal(true)
			end
		end)
		it("keeps good saved values, clamps levels and drops unknown keys", function()
			local s = SettingsRules.clean({
				music = 0.25,
				sounds = 7,
				lessShake = true,
				lessSparkle = "yes",
				hudSize = "large",
				rareShouts = false,
				hints = false,
				gems = 99,
			}) :: any
			expect(s.music).to.equal(0.25)
			expect(s.sounds).to.equal(1)
			expect(s.lessShake).to.equal(true)
			expect(s.lessSparkle).to.equal(false)
			expect(s.hudSize).to.equal("large")
			expect(s.rareShouts).to.equal(false)
			expect(s.hints).to.equal(false)
			expect(s.gems).to.equal(nil)
		end)
		it("gives a key an old save lacks its default", function()
			local s = SettingsRules.clean({ music = 0, sounds = 0.5 })
			expect(s.music).to.equal(0)
			expect(s.sounds).to.equal(0.5)
			expect(s.hudSize).to.equal("normal")
			expect(s.rareShouts).to.equal(true)
			expect(s.hints).to.equal(true) -- (hintsToggle) an old save keeps its hints
			expect(SettingsRules.clean({ music = 0 / 0 }).music).to.equal(1)
			expect(SettingsRules.clean({ hudSize = "huge" }).hudSize).to.equal("normal")
		end)
	end)

	describe("SettingsRules.parse", function()
		local function good(): { [string]: any }
			return {
				music = 0.5,
				sounds = 0,
				lessShake = true,
				lessSparkle = false,
				hudSize = "small",
				rareShouts = false,
				hints = false,
			}
		end
		it("takes a full, good table", function()
			local s = SettingsRules.parse(good())
			expect(s).to.be.ok()
			expect((s :: any).music).to.equal(0.5)
			expect((s :: any).hudSize).to.equal("small")
			expect(SettingsRules.same(s :: any, SettingsRules.clean(good()))).to.equal(true)
		end)
		it("refuses anything that is not a table", function()
			expect(SettingsRules.parse(nil)).to.equal(nil)
			expect(SettingsRules.parse("music")).to.equal(nil)
			expect(SettingsRules.parse(1)).to.equal(nil)
		end)
		it("refuses a missing, extra or unknown key", function()
			local missing = good()
			missing.rareShouts = nil
			expect(SettingsRules.parse(missing)).to.equal(nil)
			local extra = good()
			extra.coins = 5
			expect(SettingsRules.parse(extra)).to.equal(nil)
			local numbered = good() :: { [any]: any }
			numbered[1] = true
			expect(SettingsRules.parse(numbered)).to.equal(nil)
		end)
		it("refuses bad values instead of storing them", function()
			local cases: { { string | any } } = {
				{ "music", 1.5 },
				{ "music", -0.1 },
				{ "music", 0 / 0 },
				{ "sounds", math.huge },
				{ "sounds", "1" },
				{ "lessShake", 1 },
				{ "lessSparkle", "true" },
				{ "rareShouts", {} },
				{ "hints", "off" },
				{ "hudSize", "huge" },
				{ "hudSize", 2 },
			}
			for _, case in cases do
				local t = good()
				t[case[1] :: string] = case[2]
				expect(SettingsRules.parse(t)).to.equal(nil)
			end
		end)
	end)

	describe("SettingsRules.same", function()
		it("compares every key", function()
			local a = SettingsRules.defaults()
			local b = SettingsRules.defaults()
			expect(SettingsRules.same(a, b)).to.equal(true)
			b.hudSize = "large"
			expect(SettingsRules.same(a, b)).to.equal(false)
			expect(#SettingsRules.KEYS).to.equal(7)
		end)
	end)
	describe("SettingsRules.nudge (padGuides, issue 3295)", function()
		it("moves one tenth each way and stops at the ends", function()
			expect(math.abs(SettingsRules.nudge(0.5, 1) - 0.6) < 1e-6).to.equal(true)
			expect(math.abs(SettingsRules.nudge(0.5, -1) - 0.4) < 1e-6).to.equal(true)
			expect(SettingsRules.nudge(1, 1)).to.equal(1)
			expect(SettingsRules.nudge(0, -1)).to.equal(0)
			expect(math.abs(SettingsRules.nudge(0.95, 1) - 1) < 1e-6).to.equal(true)
		end)
		it("lands on the grid from a level between steps", function()
			expect(math.abs(SettingsRules.nudge(0.55, 1) - 0.6) < 1e-6).to.equal(true)
			expect(math.abs(SettingsRules.nudge(0.55, -1) - 0.5) < 1e-6).to.equal(true)
		end)
	end)
end
