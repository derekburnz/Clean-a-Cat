--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))

return function()
	local function look(over: { [string]: boolean }?): PopsWaitRules.Look
		local l: PopsWaitRules.Look = {
			window = false,
			recap = false,
			wash = false,
			tub = false,
			arms = false,
			fetch = false,
			walk = false,
			finale = false,
		}
		for k, v in over or {} do
			(l :: any)[k] = v
		end
		return l
	end

	describe("PopsWaitRules", function()
		it("is off by default (issue 3193)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PopsWaitRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, PopsWaitRules.FLAG) ~= nil).to.equal(true)
		end)

		it("holds a reward popup through every part of the wash loop", function()
			expect(PopsWaitRules.holds(look(), true)).to.equal(false)
			for _, part in { "recap", "wash", "tub", "arms", "fetch", "walk" } do
				expect(PopsWaitRules.holds(look({ [part] = true }), true)).to.equal(true)
				expect(PopsWaitRules.holds(look({ [part] = true }), false)).to.equal(false)
			end
		end)

		it("does not hold a popup over an open window", function()
			expect(PopsWaitRules.holds(look({ window = true }), true)).to.equal(false)
			expect(PopsWaitRules.holds(look({ window = true, tub = true }), true)).to.equal(false)
		end)

		it(
			"holds a popup for the Main Quest's final scene, over an open window too (issue 4990)",
			function()
				expect(PopsWaitRules.holds(look({ finale = true }), true)).to.equal(true)
				expect(PopsWaitRules.holds(look({ finale = true, window = true }), true)).to.equal(
					true
				)
				expect(PopsWaitRules.holds(look({ finale = true }), false)).to.equal(false)
			end
		)

		it("shows a held popup once the player has stood free a moment", function()
			local since = PopsWaitRules.track(nil, true, 10)
			expect(since).to.equal(nil)
			since = PopsWaitRules.track(since, false, 11)
			expect(since).to.equal(11)
			since = PopsWaitRules.track(since, false, 12)
			expect(since).to.equal(11)
			expect(PopsWaitRules.ready(since, 11 + PopsWaitRules.STILL / 2)).to.equal(false)
			expect(PopsWaitRules.ready(since, 11 + PopsWaitRules.STILL)).to.equal(true)
			-- a new hold starts the wait over
			since = PopsWaitRules.track(since, true, 12.2)
			expect(PopsWaitRules.ready(since, 99)).to.equal(false)
		end)

		it("counts the moment after the wash screen closes as the wash", function()
			expect(PopsWaitRules.afterWash(nil, 5)).to.equal(false)
			expect(PopsWaitRules.afterWash(5, 5 + PopsWaitRules.AFTER_WASH / 2)).to.equal(true)
			expect(PopsWaitRules.afterWash(5, 5 + PopsWaitRules.AFTER_WASH)).to.equal(false)
		end)

		it("keeps a Tap to close popup until it is tapped, only with the switch on", function()
			expect(PopsWaitRules.stays(true)).to.equal(true)
			expect(PopsWaitRules.stays(false)).to.equal(false)
		end)

		it("asks for a favourite only after the visit's first finished wash", function()
			expect(PopsWaitRules.favouriteDue(true, 0, true)).to.equal(false)
			expect(PopsWaitRules.favouriteDue(true, 1, true)).to.equal(true)
			expect(PopsWaitRules.favouriteDue(false, 3, true)).to.equal(false)
			expect(PopsWaitRules.favouriteDue(true, 0, false)).to.equal(true) -- off: at join, as before
		end)

		it("keeps asks out of a Next cat fetch and its walk", function()
			expect(PopsWaitRules.askFree(false, false, true)).to.equal(true)
			expect(PopsWaitRules.askFree(true, false, true)).to.equal(false)
			expect(PopsWaitRules.askFree(false, true, true)).to.equal(false)
			expect(PopsWaitRules.askFree(true, true, false)).to.equal(true)
		end)

		it("starts the hint's wait again as a finger lifts", function()
			expect(PopsWaitRules.hintSince(3, true, false, 9, true)).to.equal(9)
			expect(PopsWaitRules.hintSince(3, true, true, 9, true)).to.equal(3)
			expect(PopsWaitRules.hintSince(3, false, false, 9, true)).to.equal(3)
			expect(PopsWaitRules.hintSince(3, true, false, 9, false)).to.equal(3)
		end)
	end)
end
