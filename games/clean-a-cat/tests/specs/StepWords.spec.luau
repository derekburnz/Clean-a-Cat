--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StepWords = require(Shared:WaitForChild("StepWords"))
local WashMeter = require(Shared:WaitForChild("WashMeter"))

local function on(_key: string): boolean
	return true
end
local function off(_key: string): boolean
	return false
end

-- the step bar's words by stage, as the HUD has them
local WORDS = {
	dirty = "Scrub the mud",
	clean = "Brush the fur",
	bath = "Foam up the cat",
	claws = "Trim the claws",
	perfume = "Spritz the perfume",
	fluffed = "Pick a bow", -- (dryHold, issue 3327) the player's own dry runs in the bow's stage
}

return function()
	describe("StepWords", function()
		it("is off by default (issue 1880)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StepWords.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, StepWords.FLAG) ~= nil).to.equal(true)
		end)

		it("knows the stage of every step the wash meter has", function()
			for _, step in WashMeter.STEPS do
				expect(type(StepWords.STAGE[step])).to.equal("string")
				expect(WORDS[StepWords.STAGE[step]] ~= nil).to.equal(true)
			end
		end)

		it("gives every hand step its own words, walking the whole wash", function()
			local seen: { [string]: string } = {}
			for _, step in WashMeter.STEPS do
				local stage = StepWords.STAGE[step]
				local say = StepWords.say(stage, step, WORDS[stage], on)
				expect(seen[say]).to.equal(nil) -- no two jobs share a line
				seen[say] = step
			end
			expect(seen[StepWords.RINSE]).to.equal("rinse")
			expect(seen[WORDS.bath]).to.equal("lather")
		end)

		it("reads the rinse's words only at the bath's rinse", function()
			expect(StepWords.say("bath", "rinse", WORDS.bath, on)).to.equal(StepWords.RINSE)
			expect(StepWords.say("bath", "lather", WORDS.bath, on)).to.equal(WORDS.bath)
			expect(StepWords.say("bath", nil, WORDS.bath, on)).to.equal(WORDS.bath)
			-- a bar held full from the step before never renames another stage
			expect(StepWords.say("claws", "rinse", WORDS.claws, on)).to.equal(WORDS.claws)
			expect(StepWords.say("clean", "rinse", WORDS.clean, on)).to.equal(WORDS.clean)
		end)

		it("changes nothing with the switch off", function()
			expect(StepWords.say("bath", "rinse", WORDS.bath, off)).to.equal(WORDS.bath)
		end)

		it("asks for a new line only when the rinse starts or ends", function()
			expect(StepWords.changed("lather", "rinse")).to.equal(true)
			expect(StepWords.changed("rinse", nil)).to.equal(true)
			expect(StepWords.changed("rinse", "rinse")).to.equal(false)
			expect(StepWords.changed("scrub", "brush")).to.equal(false)
			expect(StepWords.changed(nil, "lather")).to.equal(false)
		end)
	end)
end
