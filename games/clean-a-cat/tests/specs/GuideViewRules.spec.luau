--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))

return function()
	describe("GuideViewRules.pictureOf (goalPics, issue 2002)", function()
		local function on(): boolean
			return true
		end
		local function off(): boolean
			return false
		end

		it("keeps the step's own picture with the switch off", function()
			local line = GuideViewRules.line(1, 0)
			assert(line, "a line")
			expect(GuideViewRules.pictureOf(line, off)).to.equal(GuideRules.STEPS[1].picture)
		end)

		it("shows a cat in a bath for a wash goal and the helper's face for a hire", function()
			local wash = GuideViewRules.line(1, 0)
			local hire = GuideViewRules.line(2, 0)
			assert(wash and hire, "two lines")
			expect(GuideViewRules.pictureOf(wash, on)).to.equal("QuestWash")
			expect(GuideViewRules.pictureOf(hire, on)).to.equal("StaffJo")
		end)

		it("keeps the picture of a step with no better one", function()
			for at, step in GuideRules.STEPS do
				local line = GuideViewRules.line(at, 0)
				assert(line, "a line")
				local picture = GuideViewRules.pictureOf(line, on)
				expect(type(picture)).to.equal("string")
				if step.id == "crate1" then
					expect(picture).to.equal(step.picture)
				end
			end
		end)
	end)

	describe("GuideViewRules.line", function()
		it("shows the first step with its count, picture and coins", function()
			local line = GuideViewRules.line(1, 0)
			expect(line and line.text).to.equal("Wash 3 cats")
			expect(line and line.progress).to.equal("0 / 3")
			expect(line and line.picture).to.equal(GuideRules.STEPS[1].picture)
			expect(line and line.reward).to.equal(`+{GuideRules.STEPS[1].coins}`)
		end)

		it("has no count for a step done in one go", function()
			local line = GuideViewRules.line(2, 0)
			expect(line and line.text).to.equal("Hire Jo")
			expect(line and line.progress).to.equal(nil)
		end)

		it("keeps the count inside 0 and the goal", function()
			local line = GuideViewRules.line(1, 99)
			expect(line and line.progress).to.equal("3 / 3")
			local low = GuideViewRules.line(1, -4)
			expect(low and low.progress).to.equal("0 / 3")
			local junk = GuideViewRules.line(1, "x")
			expect(junk and junk.progress).to.equal("0 / 3")
		end)

		it("goes on past the chain with Wash N cats", function()
			local line = GuideViewRules.line(#GuideRules.STEPS + 1, 12)
			expect(line and line.text).to.equal(`Wash {GuideRules.MORE_FIRST} cats`)
			expect(line and line.progress).to.equal(`12 / {GuideRules.MORE_FIRST}`)
		end)

		it(
			"has no line past the chain under goalEnd, and keeps the fixed goals (issue 3734)",
			function()
				local n = #GuideRules.STEPS
				expect(GuideViewRules.line(n + 1, 12, nil, nil, nil, nil, nil, nil, true)).to.equal(
					nil
				)
				expect(GuideViewRules.line(n + 1, 12, nil, nil, nil, nil, nil, nil, false)).never.to.equal(
					nil
				)
				expect(GuideViewRules.line(n, 0, nil, nil, nil, nil, nil, nil, true)).never.to.equal(
					nil
				)
			end
		)

		it("is nil with no step", function()
			expect(GuideViewRules.line(nil, 0)).to.equal(nil)
			expect(GuideViewRules.line(0, 0)).to.equal(nil)
			expect(GuideViewRules.line("2", 0)).to.equal(nil)
		end)

		it("carries the step's id and whether it waits for Claim (issue 1895)", function()
			local line = GuideViewRules.line(2, 0, false, true)
			expect(line ~= nil and line.id).to.equal("hireJo")
			expect(line ~= nil and line.ready).to.equal(true)
			local open = GuideViewRules.line(2, 0)
			expect(open ~= nil and open.ready).to.equal(false)
		end)

		it("knows where Go takes each step (issue 1894)", function()
			expect(GuideViewRules.go("thirdTub").window).to.equal("Build")
			expect(GuideViewRules.go("hireJo").window).to.equal("Helpers")
			expect(GuideViewRules.go("wash3").window).to.equal(nil)
			-- (issue 2960) the play gift step leads to the line until goPlayGift is on, then opens the gifts card
			expect(GuideViewRules.go("playGift", function()
				return false
			end).window).to.equal(nil)
			expect(GuideViewRules.go("playGift", function(name: string)
				return name == "goPlayGift"
			end).window).to.equal("PlayGifts")
			expect(GuideViewRules.go("wash3").spot).to.equal("line")
			expect(GuideViewRules.go(nil).spot).to.equal("line")
			for _, step in GuideRules.STEPS do
				expect(GuideViewRules.go(step.id).spot ~= "").to.equal(true)
			end
		end)

		it("gives every step a picture the panel can draw", function()
			for index = 1, #GuideRules.STEPS do
				local line = GuideViewRules.line(index, 0)
				expect(line ~= nil and line.picture ~= "").to.equal(true)
			end
		end)
	end)

	describe("GuideViewRules.target (goArrow, issue 2640)", function()
		it("points Give Jo a pet at Jo's pet slot, not the helper tub", function()
			local t = GuideViewRules.target("petJo")
			expect(t and t.slot).to.equal("Jo1")
			expect(GuideViewRules.go("petJo").window).to.equal("Pets")
		end)

		it("points the helper goals at Hire or Level up on that helper", function()
			local hire = GuideViewRules.target("hireJo")
			expect(hire and hire.helper).to.equal("Jo")
			expect(hire and hire.button).to.equal("Hire")
			local level = GuideViewRules.target("joLevel2")
			expect(level and level.button).to.equal("Level")
			local sam = GuideViewRules.target("hireSam")
			expect(sam and sam.helper).to.equal("Sam")
		end)

		it("points every Build goal at its own Build window row", function()
			local soap = GuideViewRules.target("sponge2")
			expect(soap and soap.kind).to.equal("tool")
			expect(soap and soap.row).to.equal("BubbleSoap")
			for _, list in { GuideRules.STEPS, GuideRules.PATH } do
				for _, which in list do
					if which.build ~= nil then
						local t = GuideViewRules.target(which.id)
						expect(t and t.kind).to.equal("build")
						expect(t and t.row).to.equal(which.build)
						expect(GuideViewRules.go(which.id).window).to.equal("Build")
					end
				end
			end
		end)

		it("has no button for a wash goal or no goal", function()
			expect(GuideViewRules.target("wash3")).to.equal(nil)
			expect(GuideViewRules.target(nil)).to.equal(nil)
		end)

		it("ships behind its own switch, off by default", function()
			expect(GuideViewRules.ARROW_FLAG).to.equal("goArrow")
		end)
	end)
end
