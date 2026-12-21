--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local KidWordsRules = require(Shared:WaitForChild("KidWordsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StepWords = require(Shared:WaitForChild("StepWords"))
local WashMeter = require(Shared:WaitForChild("WashMeter"))

local function words(text: string): number
	local count = 0
	for _ in string.gmatch(text, "%S+") do
		count += 1
	end
	return count
end

return function()
	describe("KidWordsRules", function()
		it("is off by default (issue 3146)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[KidWordsRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, KidWordsRules.FLAG) ~= nil).to.equal(true)
		end)

		it("gives every wash meter step a line of at most two words", function()
			for _, step in WashMeter.STEPS do
				local say = KidWordsRules.say(StepWords.STAGE[step], step)
				expect(say ~= nil).to.equal(true)
				expect(words(say :: string) <= 2).to.equal(true)
			end
			for _, say in KidWordsRules.WORD do
				expect(words(say) <= 2).to.equal(true)
			end
		end)

		it("reads Rinse! on the bath's rinse half and Foam! on its lather", function()
			expect(KidWordsRules.say("bath", "rinse")).to.equal(KidWordsRules.RINSE)
			expect(KidWordsRules.say("bath", "lather")).to.equal("Foam!")
			expect(KidWordsRules.say("styled", nil)).to.equal("Photo!")
			expect(KidWordsRules.say(nil, nil)).to.equal(nil)
			expect(KidWordsRules.say("done", nil)).to.equal(nil)
		end)

		it("makes the perfume a hint game, by stage or meter step", function()
			expect(KidWordsRules.game("perfume", nil)).to.equal("perfume")
			expect(KidWordsRules.game(nil, "perfume")).to.equal("perfume")
			expect(KidWordsRules.game("dirty", "scrub")).to.equal(nil)
		end)

		it("hints sooner only in a player's first washes", function()
			expect(KidWordsRules.early(0, nil)).to.equal(true)
			expect(KidWordsRules.early(2, false)).to.equal(true)
			expect(KidWordsRules.early(3, false)).to.equal(false)
			expect(KidWordsRules.early(0, true)).to.equal(false)
			expect(KidWordsRules.wait(3, true)).to.equal(KidWordsRules.EARLY_WAIT)
			expect(KidWordsRules.wait(0.8, true)).to.equal(0.8)
			expect(KidWordsRules.wait(3, false)).to.equal(3)
		end)

		it("holds the finger down most of each loop", function()
			local down = 0
			for i = 0, 99 do
				local offset, pressed = KidWordsRules.hold(i * 0.016)
				expect(pressed >= 0 and pressed <= 1).to.equal(true)
				expect(offset.X >= 0 and offset.X <= 0.25).to.equal(true)
				if pressed == 1 then
					down += 1
				end
			end
			expect(down >= 60).to.equal(true)
			local _, nanPress = KidWordsRules.hold(0 / 0)
			expect(nanPress).to.equal(0)
		end)
	end)
	describe("KidWordsRules.icon (dryIcon, issue 3706)", function()
		it("shows the dryer while the cat dries, the step's own picture otherwise", function()
			expect(KidWordsRules.icon("Bow", "dry")).to.equal(KidWordsRules.DRY_ICON)
			expect(KidWordsRules.icon("Bow", nil)).to.equal("Bow")
			expect(KidWordsRules.icon("Smell", "rinse")).to.equal("Smell")
			expect(KidWordsRules.DRY_ICON).to.equal("ShopBuildDryer")
		end)
	end)
end
