--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local DeviceWordsRules = require(Shared:WaitForChild("DeviceWordsRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local now = DeviceWordsRules.now
local TOUCH, MOUSE, PAD = DeviceWordsRules.TOUCH, DeviceWordsRules.MOUSE, DeviceWordsRules.GAMEPAD

return function()
	describe("DeviceWordsRules", function()
		it("is off by default (issue 3265)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DeviceWordsRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, DeviceWordsRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps every line as written on touch and on an input it does not know", function()
			for _, line in { "Tap to close", "Drag the bow onto the cat", "Empty: tap, then a pet" } do
				expect(now(line, TOUCH)).to.equal(line)
				expect(now(line, "Unknown")).to.equal(line)
				expect(now(line, "")).to.equal(line)
			end
		end)

		it("reads Press on a controller and Click with a mouse", function()
			expect(now("Tap to close", PAD)).to.equal("Press to close")
			expect(now("Tap to close", MOUSE)).to.equal("Click to close")
			expect(now(BuildTrackRules.READY_SAY, PAD)).to.equal("Press to finish")
			expect(now(BuildViewRules.READY_SAY, MOUSE)).to.equal("Click to finish")
			expect(now(FinishPillRules.CONFIRM_TOP, PAD)).to.equal("Press again")
			expect(now(ShowHowRules.SAY.claws, PAD)).to.equal("Press each claw")
			expect(now(ShowHowRules.SAY.styled, MOUSE)).to.equal("Click the camera")
			expect(now(ShowHowRules.SAY_BOW_TAP, PAD)).to.equal("Press the bow")
		end)

		it("reads Move for Drag on a controller only: a mouse drags too", function()
			expect(now(ShowHowRules.SAY.fluffed, PAD)).to.equal("Move the bow onto the cat")
			expect(now(ShowHowRules.SAY.fluffed, MOUSE)).to.equal(ShowHowRules.SAY.fluffed)
			expect(now("Drag the bow to the yellow outline", PAD)).to.equal(
				"Move the bow to the yellow outline"
			)
		end)

		it("keeps the word's capital and swaps every one in the line", function()
			expect(now("Empty. Tap here, then tap a pet", PAD)).to.equal(
				"Empty. Press here, then press a pet"
			)
			expect(now("Empty. Tap here, then tap a pet", MOUSE)).to.equal(
				"Empty. Click here, then click a pet"
			)
			expect(now("TAP!", PAD)).to.equal("PRESS!")
			expect(now("✓ Tap to finish", PAD)).to.equal("✓ Press to finish")
		end)

		it("swaps whole words only", function()
			for _, line in
				{ "Tapped", "Tapping the tub", "Dragon bow", "Staple", "tape", "Catapult" }
			do
				expect(now(line, PAD)).to.equal(line)
				expect(now(line, MOUSE)).to.equal(line)
			end
			expect(now("Tap-tap", PAD)).to.equal("Press-press")
		end)

		it("leaves a line with none of the words alone", function()
			for _, line in
				{ "", "Rub the mud off", "Finish now", "120 Robux", "Step 2 of 6 · Scrub the cat" }
			do
				for _, input in DeviceWordsRules.INPUTS do
					expect(now(line, input)).to.equal(line)
				end
			end
		end)
	end)
end
