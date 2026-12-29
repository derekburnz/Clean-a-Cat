--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WashShowRules = require(Shared:WaitForChild("WashShowRules"))

return function()
	-- an Epic cat with every step, as ScrubController makes its plan today
	local FULL = { "bath", "claws", "brushLast", "perfume", "sprayFirst" }

	describe("WashShowRules (switch washShow, issue 5237)", function()
		it("puts the steps in the order the washer has them", function()
			expect(table.concat(WashShowRules.steps(FULL), " ")).to.equal(
				"dirty bath claws clean perfume fluffed styled"
			)
			expect(table.concat(WashShowRules.steps({}), " ")).to.equal(
				"dirty clean fluffed styled"
			)
			expect(table.concat(WashShowRules.steps({ "noBows" }), " ")).to.equal(
				"dirty clean styled"
			)
		end)

		it("only goes up through a whole wash", function()
			local last = -1
			for _, at in
				{
					{ "dirty", "scrub" },
					{ "bath", "lather" },
					{ "bath", "rinse" },
					{ "claws", "claws" },
					{ "clean", "brush" },
					{ "perfume", "perfume" },
					{ "fluffed", nil },
					{ "styled", nil },
					{ "done", nil },
				} :: { { any } }
			do
				for _, fill in { 0, 0.5, 1 } do
					local done, clean, foam = WashShowRules.report(at[1], FULL, at[2], fill)
					expect(done >= last).to.equal(true)
					expect(done % 1 == 0 and done <= WashShowRules.DONE).to.equal(true)
					expect(clean >= 0 and clean <= WashShowRules.PARTS).to.equal(true)
					expect(foam ~= nil and foam >= 0 and foam <= WashShowRules.PARTS).to.equal(true)
					last = done
				end
			end
			expect(last).to.equal(WashShowRules.DONE)
		end)

		it("takes the mud off in the scrub and puts foam on and off in the bath", function()
			local function parts(stage: string, bar: string?, fill: number): string
				local _, clean, foam = WashShowRules.report(stage, FULL, bar, fill)
				return `{clean} {foam}`
			end
			expect(parts("dirty", "scrub", 0)).to.equal("0 0")
			expect(parts("dirty", "scrub", 0.5)).to.equal("2 0")
			expect(parts("bath", "lather", 0.1)).to.equal("4 1")
			expect(parts("bath", "lather", 1)).to.equal("4 4")
			expect(parts("bath", "rinse", 0)).to.equal("4 4")
			expect(parts("bath", "rinse", 1)).to.equal("4 0")
			expect(parts("bath", nil, 0)).to.equal("4 nil") -- between two tools: the foam stays
			expect(parts("clean", "brush", 0 / 0)).to.equal("4 0")
		end)

		it("reads back what it writes, and nothing else", function()
			local show: WashShowRules.Show = {
				id = 12,
				asset = "CleanACat_Cat_LilacCloud_Dirty_Sit",
				dirt = 3,
				done = 7,
				clean = 2,
				foam = 0,
			}
			local back = WashShowRules.read(WashShowRules.pack(show))
			expect(back ~= nil and WashShowRules.pack(back) == WashShowRules.pack(show)).to.equal(
				true
			)
			for _, raw in { nil, 5, "", "1|a b|1|1|1|1", "1|a|1|1|1", "x|a|1|1|1|1" } :: { any } do
				expect(WashShowRules.read(raw)).to.equal(nil)
			end
			expect(WashShowRules.read(nil)).to.equal(nil)
		end)

		it("leaves less mud as the scrub goes on, and none after it", function()
			local function level(dirt: number, clean: number): number
				return WashShowRules.level({
					id = 1,
					asset = "a",
					dirt = dirt,
					done = 0,
					clean = clean,
					foam = 0,
				})
			end
			expect(level(4, 0)).to.equal(4)
			expect(level(4, 2)).to.equal(2)
			expect(level(1, 3)).to.equal(1)
			expect(level(4, 4)).to.equal(0)
			expect(level(0, 3)).to.equal(1)
			expect(level(0, 4)).to.equal(0)
		end)
	end)
end
