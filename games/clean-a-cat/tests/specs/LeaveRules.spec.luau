--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaveRules = require(Shared:WaitForChild("LeaveRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))
local WashMeter = require(Shared:WaitForChild("WashMeter"))

local function stepOf(name: string): number
	return table.find(LeaveRules.WASH_STEPS, name) :: number
end

return function()
	describe("LeaveRules (issue 2634)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[LeaveRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, LeaveRules.FLAG) ~= nil).to.equal(true)
		end)

		it("has valid names and fits Roblox's 100 steps", function()
			expect(TelemetryRules.validName(LeaveRules.WASH)).to.equal(true)
			expect(TelemetryRules.validName(LeaveRules.EVENT)).to.equal(true)
			expect(#LeaveRules.WASH_STEPS <= 100).to.equal(true)
			for _, name in LeaveRules.WASH_STEPS do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)

		it("takes every wash_v2 client report, so the old reports still reach wash_v3", function()
			for _, name in TelemetryRules.WASH_V2_REPORTS do
				expect(table.find(LeaveRules.REPORTS, name) ~= nil).to.equal(true)
			end
			for _, name in LeaveRules.REPORTS do
				expect(LeaveRules.CLIENT_AFTER[name] ~= nil).to.equal(true)
				expect(stepOf(LeaveRules.CLIENT_AFTER[name]) < stepOf(name)).to.equal(true)
			end
		end)

		it("names a wash_v3 step for every bar it reports, and only meter bars", function()
			for bar, name in LeaveRules.BAR_STEPS do
				expect(table.find(WashMeter.STEPS, bar) ~= nil).to.equal(true)
				expect(table.find(LeaveRules.REPORTS, name) ~= nil).to.equal(true)
			end
		end)

		it("fills in skipped steps so a cat with no claws shows no drop", function()
			local due = LeaveRules.due(stepOf("rinsed"), "brushed", false)
			expect(#due).to.equal(2)
			expect(due[1]).to.equal(stepOf("clipped"))
			expect(due[2]).to.equal(stepOf("brushed"))
		end)

		it("never logs a step twice or out of order", function()
			expect(#LeaveRules.due(stepOf("brushed"), "rinsed", true)).to.equal(0)
			expect(#LeaveRules.due(stepOf("brushed"), "brushed", false)).to.equal(0)
			expect(#LeaveRules.due(0, "nope", false)).to.equal(0)
		end)

		it("keeps a client report from starting a run or passing a server step", function()
			expect(#LeaveRules.due(stepOf("in_tub"), "foamed", true)).to.equal(0)
			expect(#LeaveRules.due(stepOf("brushed"), "perfumed", true)).to.equal(0)
			local due = LeaveRules.due(stepOf("bow_tied"), "perfumed", true)
			expect(#due).to.equal(1)
			expect(#LeaveRules.due(stepOf("photo_taken"), "recap_closed", true)).to.equal(0)
			-- a client step after the scrub fills only client steps before it
			for _, step in LeaveRules.due(stepOf("scrubbed"), "clipped", true) do
				expect(LeaveRules.CLIENT_AFTER[LeaveRules.WASH_STEPS[step]] ~= nil).to.equal(true)
			end
		end)

		it("has the perfume before the bow in wash_v4, for sprayFirst (issue 4360)", function()
			local name, steps = LeaveRules.washFunnel(true)
			expect(name ~= LeaveRules.WASH).to.equal(true)
			expect(TelemetryRules.validName(name)).to.equal(true)
			local function at(step: string): number
				return table.find(steps, step) :: number
			end
			expect(at("perfumed") + 1).to.equal(at("bow_tied"))
			-- the same steps as wash_v3, no more and no fewer
			expect(#steps).to.equal(#LeaveRules.WASH_STEPS)
			for _, step in LeaveRules.WASH_STEPS do
				expect(table.find(steps, step) ~= nil).to.equal(true)
			end
			-- the device's report counts where it happens, then the server's bow
			expect(LeaveRules.due(at("brushed"), "perfumed", true, true)).to.deepEqual({
				at("perfumed"),
			})
			expect(LeaveRules.due(at("perfumed"), "bow_tied", false, true)).to.deepEqual({
				at("bow_tied"),
			})
			-- a cat with no perfume shows no drop, and no report starts a run
			expect(LeaveRules.due(at("brushed"), "bow_tied", false, true)).to.deepEqual({
				at("perfumed"),
				at("bow_tied"),
			})
			expect(#LeaveRules.due(at("in_tub"), "perfumed", true, true)).to.equal(0)
			for _, report in LeaveRules.REPORTS do
				expect(at(LeaveRules.SPRAY_CLIENT_AFTER[report]) < at(report)).to.equal(true)
			end
			-- off, nothing changes
			expect((LeaveRules.washFunnel(false))).to.equal("wash_v3")
		end)

		it("names the wash step from the step bar and the meter", function()
			expect(LeaveRules.washAt(nil, nil)).to.equal("none")
			expect(LeaveRules.washAt("dirty", "scrub")).to.equal("scrub")
			expect(LeaveRules.washAt("bath", "lather")).to.equal("foam")
			expect(LeaveRules.washAt("bath", nil)).to.equal("foam")
			expect(LeaveRules.washAt("bath", "rinse")).to.equal("rinse")
			expect(LeaveRules.washAt("claws", "claws")).to.equal("clip")
			expect(LeaveRules.washAt("clean", "brush")).to.equal("brush")
			expect(LeaveRules.washAt("fluffed", nil)).to.equal("bow")
			expect(LeaveRules.washAt("perfume", "perfume")).to.equal("perfume")
			expect(LeaveRules.washAt("styled", nil)).to.equal("photo")
			expect(LeaveRules.washAt("odd", nil)).to.equal("none")
			for _, at in { "scrub", "foam", "rinse", "clip", "brush", "bow", "perfume", "photo" } do
				expect(table.find(LeaveRules.WASH_AT, at) ~= nil).to.equal(true)
			end
		end)

		it("sends only listed window names", function()
			expect(LeaveRules.window(nil)).to.equal("none")
			expect(LeaveRules.window("Shop")).to.equal("Shop")
			expect(LeaveRules.window("SomethingNew")).to.equal("other")
		end)

		it("says what the player was doing, wash step first", function()
			local base: LeaveRules.Leave = {
				closing = false,
				loaded = true,
				kitten = false,
				carrying = false,
				washAt = "none",
				inTub = false,
				window = "none",
			}
			local function with(change: { [string]: any }): (string, string)
				local leave = table.clone(base) :: any
				for key, value in change do
					leave[key] = value
				end
				return LeaveRules.activity(leave)
			end
			expect((with({}))).to.equal("idle")
			expect((with({ closing = true }))).to.equal("server_close")
			expect((with({ loaded = false }))).to.equal("loading")
			expect((with({ kitten = true }))).to.equal("opening")
			expect((with({ carrying = true }))).to.equal("carrying")
			local activity, detail = with({ washAt = "rinse", window = "Shop" })
			expect(activity).to.equal("washing")
			expect(detail).to.equal("rinse")
			activity, detail = with({ inTub = true })
			expect(activity).to.equal("washing")
			expect(detail).to.equal("unknown")
			activity, detail = with({ window = "Shop" })
			expect(activity).to.equal("window")
			expect(detail).to.equal("Shop")
			for _, name in LeaveRules.ACTIVITIES do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)

		it("bands the session minutes, first and later apart", function()
			expect(LeaveRules.band(0, true)).to.equal("first_0_10s")
			expect(LeaveRules.band(9.9, true)).to.equal("first_0_10s")
			expect(LeaveRules.band(9.9, false)).to.equal("later_0_10s")
			expect(LeaveRules.band(10, true)).to.equal("first_10_60s")
			expect(LeaveRules.band(59.9, true)).to.equal("first_10_60s")
			expect(LeaveRules.band(60, true)).to.equal("first_1_3m")
			expect(LeaveRules.band(150, false)).to.equal("later_1_3m")
			expect(LeaveRules.band(600, true)).to.equal("first_10_20m")
			expect(LeaveRules.band(99999, false)).to.equal("later_40m_up")
			expect(LeaveRules.band(-5, true)).to.equal("first_0_10s")
			expect(LeaveRules.minutes(90)).to.equal(1.5)
			expect(LeaveRules.minutes(-1)).to.equal(0)
		end)

		it("stays well under Roblox's 8000 field combinations", function()
			local combos = #LeaveRules.ACTIVITIES
				* (#LeaveRules.WASH_AT + #LeaveRules.WINDOWS + 1)
				* #LeaveRules.BANDS
				* 2
			expect(combos < 8000).to.equal(true)
			expect(LeaveRules.rarity(nil)).to.equal("common")
			expect(LeaveRules.rarity("Epic")).to.equal("epic")
		end)
	end)
end
