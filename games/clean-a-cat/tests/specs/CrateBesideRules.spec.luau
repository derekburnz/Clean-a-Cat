--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateBesideRules = require(Shared:WaitForChild("CrateBesideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("CrateBesideRules", function()
		it("ships off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateBesideRules.FLAG]).to.equal(true)
		end)

		it("says the count as a number beside the crate's picture", function()
			expect(CrateBesideRules.count(9)).to.equal("x9")
			expect(CrateBesideRules.count(12)).to.equal("x12")
			expect(CrateBesideRules.count(-1)).to.equal("x0")
		end)

		it("is wanted only on a short screen with Fuse all showing and a crate held", function()
			expect(CrateBesideRules.wanted(true, true, true, 9)).to.equal(true)
			expect(CrateBesideRules.wanted(false, true, true, 9)).to.equal(false) -- the switch
			expect(CrateBesideRules.wanted(true, false, true, 9)).to.equal(false) -- a tablet or a PC has the room
			expect(CrateBesideRules.wanted(true, true, false, 9)).to.equal(false) -- the card takes the heading's place
			expect(CrateBesideRules.wanted(true, true, true, 0)).to.equal(false) -- "No crates yet" keeps its words
		end)

		it("fits the card beside Fuse all on a Galaxy A06", function()
			-- 705 x 338 at scale 0.75: a column 470 wide, Fuse all 167, a 59 px tap, Open with its "i"
			local row = CrateBesideRules.row(470, 167, 59, 90, true, 26, 6)
			assert(row, "the card fits")
			expect(row.card).to.equal(287)
			expect(row.high).to.equal(65) -- the tap and 3 px above and below it
			expect(row.button).to.equal(90)
			expect(row.info).to.equal(59)
			-- picture and "!" 56, the count, 6, the i 59, 8, Open 90, 6
			expect(row.line).to.equal(287 - 56 - 6 - 59 - 8 - 90 - 6)
			expect(row.line >= 26).to.equal(true)
		end)

		it("keeps every button a full tap wide", function()
			local row = CrateBesideRules.row(470, 167, 59, 40, false, 26, 6)
			assert(row, "the card fits")
			expect(row.button).to.equal(59)
			expect(row.info).to.equal(0)
			expect(row.line).to.equal(287 - 56 - 6 - 59 - 6)
		end)

		it("leaves the rows stacked when the count has no room", function()
			expect(CrateBesideRules.row(360, 167, 59, 90, true, 26, 6)).to.equal(nil)
			-- one px short, then just enough
			local base = 56 + 6 + 59 + 8 + 90 + 6 + 167 + 10 + 6
			expect(CrateBesideRules.row(base + 25, 167, 59, 90, true, 26, 6)).to.equal(nil)
			expect(CrateBesideRules.row(base + 26, 167, 59, 90, true, 26, 6) ~= nil).to.equal(true)
		end)
	end)
end
