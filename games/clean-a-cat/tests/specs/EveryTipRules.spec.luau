--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EveryTipRules = require(Shared:WaitForChild("EveryTipRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))
local StepWords = require(Shared:WaitForChild("StepWords"))
local WashMeter = require(Shared:WaitForChild("WashMeter"))

local function tipMotion(stage: string?, meterStep: string?): string?
	local game = EveryTipRules.game(stage, meterStep, ShowHowRules.game(stage, meterStep))
	return EveryTipRules.motion(game, if game then ShowHowRules.HINT_MOTION[game] else nil)
end

return function()
	describe("EveryTipRules", function()
		it("is off by default (issue 3502)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[EveryTipRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, EveryTipRules.FLAG) ~= nil).to.equal(true)
		end)

		it("gives every wash meter step a tip with a motion (the audit)", function()
			for _, step in WashMeter.STEPS do
				local motion = tipMotion(StepWords.STAGE[step], step)
				expect(motion ~= nil).to.equal(true)
			end
			-- the bow and the photo have no meter step
			expect(tipMotion("fluffed", nil)).to.equal("drag")
			expect(tipMotion("styled", nil)).to.equal("tap")
		end)

		it("makes the hand dry its own press and hold, not a bow drag", function()
			expect(EveryTipRules.game("fluffed", "dry", "fluffed")).to.equal("dry")
			expect(EveryTipRules.motion("dry", nil)).to.equal(EveryTipRules.HOLD)
			expect(EveryTipRules.game("fluffed", nil, "fluffed")).to.equal("fluffed")
			expect(EveryTipRules.game(nil, "dry", nil)).to.equal(nil)
		end)

		it("gives the perfume its hold without kidWords", function()
			expect(EveryTipRules.game("perfume", nil, nil)).to.equal("perfume")
			expect(EveryTipRules.game("claws", "perfume", "claws")).to.equal("perfume")
			expect(EveryTipRules.motion("perfume", nil)).to.equal(EveryTipRules.HOLD)
			expect(EveryTipRules.motion("dirty", "circles")).to.equal("circles")
		end)

		it("waits 2 s once met and the first meeting's wait before", function()
			expect(EveryTipRules.IDLE_WAIT).to.equal(2)
			expect(EveryTipRules.wait(true, 0.8, false, 1.5)).to.equal(2)
			expect(EveryTipRules.wait(false, 0.8, false, 1.5)).to.equal(0.8)
			expect(EveryTipRules.wait(true, 0.8, true, 1.5)).to.equal(1.5)
			expect(EveryTipRules.due("tap", true, 1.9, false, 0.8, false, 1.5)).to.equal(false)
			expect(EveryTipRules.due("tap", true, 2, false, 0.8, false, 1.5)).to.equal(true)
			expect(EveryTipRules.due("tap", true, 5, true, 0.8, false, 1.5)).to.equal(false)
			expect(EveryTipRules.due(nil, true, 5, false, 0.8, false, 1.5)).to.equal(false)
			expect(EveryTipRules.due("tap", true, 0 / 0, false, 0.8, false, 1.5)).to.equal(false)
		end)

		it("hides the photo's tip only when the camera snaps by itself", function()
			expect(EveryTipRules.photoHidden("styled", true, false)).to.equal(true)
			expect(EveryTipRules.photoHidden("styled", true, true)).to.equal(false)
			expect(EveryTipRules.photoHidden("styled", false, false)).to.equal(false)
			expect(EveryTipRules.photoHidden("dirty", true, false)).to.equal(false)
		end)

		it("keeps the finger off the photo while the camera's own arrow is up", function()
			expect(EveryTipRules.photoOne("styled", true, true)).to.equal(true)
			expect(EveryTipRules.photoOne("styled", true, false)).to.equal(false)
			expect(EveryTipRules.photoOne("styled", false, true)).to.equal(false)
			expect(EveryTipRules.photoOne("perfume", true, true)).to.equal(false)
			expect(EveryTipRules.photoOne(nil, true, true)).to.equal(false)
		end)

		it("points again at Take and Tub after 2 s standing still", function()
			expect(EveryTipRules.taskDue("tip", true, 0, 0)).to.equal(true)
			expect(EveryTipRules.taskDue("takeCat", false, 3, 2)).to.equal(true)
			expect(EveryTipRules.taskDue("tubCat", false, 3, 1)).to.equal(false)
			expect(EveryTipRules.taskDue("takeCat", false, 1, 5)).to.equal(false)
			expect(EveryTipRules.taskDue("tip", false, 9, 9)).to.equal(false)
			expect(EveryTipRules.taskDue(nil, false, 9, 9)).to.equal(false)
		end)
	end)
end
