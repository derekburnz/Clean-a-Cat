--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RoomFillRules = require(Shared:WaitForChild("RoomFillRules"))

return function()
	describe("RoomFillRules.gap", function()
		it("shares the room evenly above, between and below the rows", function()
			expect(RoomFillRules.gap(90, 2, 80)).to.equal(30)
			expect(RoomFillRules.gap(100, 1, 80)).to.equal(50)
		end)

		it("never grows a share past a row's height or the most", function()
			expect(RoomFillRules.gap(400, 1, 60)).to.equal(120)
			expect(RoomFillRules.gap(1000, 1, 500)).to.equal(RoomFillRules.MOST_GAP)
		end)

		it("leaves little or bad room alone", function()
			expect(RoomFillRules.gap(RoomFillRules.LEAST - 1, 3, 80)).to.equal(0)
			expect(RoomFillRules.gap(-20, 3, 80)).to.equal(0)
			expect(RoomFillRules.gap(0 / 0, 3, 80)).to.equal(0)
			expect(RoomFillRules.gap(100, 0, 80)).to.equal(0)
		end)
	end)

	describe("RoomFillRules.gridZoom", function()
		it("draws a few cells bigger, as far as the box holds them", function()
			-- 3 cells of 100 x 100 in a box 600 x 300: one row at 1.5 is 150 tall
			expect(RoomFillRules.gridZoom(3, 600, 300, 100, 100, 10, 12)).to.equal(
				RoomFillRules.MOST_ZOOM
			)
			-- 12 cells in that box: 5 across at 1 (3 rows, 342 tall) do not fit
			expect(RoomFillRules.gridZoom(12, 600, 300, 100, 100, 10, 12)).to.equal(1)
			-- 6 cells: 4 across in 2 rows at 1.35 is 299.7 tall and fits; at 1.4 only 3 go across (310.8)
			expect(RoomFillRules.gridZoom(6, 600, 300, 100, 100, 10, 12)).to.equal(1.35)
		end)

		it("(looksOwned, issue 3921) grows up to the most a grid asks for", function()
			local few = RoomFillRules.FEW_ZOOM
			expect(RoomFillRules.gridZoom(3, 600, 300, 100, 100, 10, 12, few)).to.equal(few)
			-- still only as far as its rows fit
			expect(RoomFillRules.gridZoom(6, 600, 300, 100, 100, 10, 12, few)).to.equal(1.35)
		end)

		it("keeps 1 for nothing to draw or no room", function()
			expect(RoomFillRules.gridZoom(0, 600, 300, 100, 100, 10, 12)).to.equal(1)
			expect(RoomFillRules.gridZoom(3, 600, 0, 100, 100, 10, 12)).to.equal(1)
		end)
	end)

	describe("RoomFillRules.notePicture", function()
		it("takes three quarters of the room within its bounds", function()
			expect(RoomFillRules.notePicture(400, 200, 48, 160)).to.equal(150)
			expect(RoomFillRules.notePicture(400, 40, 48, 160)).to.equal(48)
			expect(RoomFillRules.notePicture(900, 700, 48, 160)).to.equal(160)
			expect(RoomFillRules.notePicture(0 / 0, 100, 48, 160)).to.equal(48)
		end)
	end)
end
