--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestRoomRules = require(Shared:WaitForChild("QuestRoomRules"))

local function screen(wide: number, freeLeft: number, freeRight: number): QuestRoomRules.Screen
	return {
		left = 47,
		right = 47 + wide,
		top = 0,
		bar = 58,
		bottom = 390,
		freeLeft = freeLeft,
		freeRight = freeRight,
	}
end

return function()
	describe("QuestRoomRules", function()
		it("is off by default (issue 5340)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[QuestRoomRules.FLAG]).to.equal(true)
		end)

		it("stands beside Roblox's buttons, from the top, where the width is enough", function()
			local room = QuestRoomRules.pick(screen(750, 219, 781), 566)
			expect(room.beside).to.equal(true)
			expect(room.left).to.equal(223)
			expect(room.right).to.equal(793)
			expect(room.top).to.equal(4)
			expect(room.bottom).to.equal(388)
		end)

		it("stands under them at the whole width where it is not", function()
			local room = QuestRoomRules.pick(screen(750, 219, 781), 571)
			expect(room.beside).to.equal(false)
			expect(room.left).to.equal(71)
			expect(room.right).to.equal(773)
			expect(room.top).to.equal(60)
		end)

		it("keeps clear of a button at the top bar's right end", function()
			local room = QuestRoomRules.pick(screen(750, 219, 740), 400)
			expect(room.right).to.equal(736)
		end)

		it("goes under the bar when the free part is not known", function()
			expect(QuestRoomRules.pick(screen(750, 0, 0), 100).beside).to.equal(false)
		end)
	end)
end
