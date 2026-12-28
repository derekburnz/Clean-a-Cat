--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CarryStayRules = require(Shared:WaitForChild("CarryStayRules")) :: any
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local TownMapRules = require(Shared:WaitForChild("TownMapRules")) :: any
	local CarryRules = require(Shared:WaitForChild("CarryRules")) :: any

	local function at(x: number, z: number): Vector3
		return Vector3.new(x, 3.5, z)
	end
	local DOOR = SpaLayout.INSIDE_SPOTS[SpaLayout.DOOR_SPOT].position
	local BACK = SpaLayout.INSIDE_SPOTS.SpotGardenDoor.position

	-- Walks from `from` to `to` in small steps as the controller looks, and stops at a solid wall as a body would.
	-- Returns where the walk ended.
	local function walk(from: Vector3, to: Vector3): Vector3
		local pos, solid = from, false
		local step = (to - from).Unit * 0.4
		for _ = 1, math.ceil((to - from).Magnitude / 0.4) do
			solid = CarryStayRules.solid(pos, solid)
			local nextPos = pos + step
			if solid then
				for _, wall in CarryStayRules.walls() do
					local low, high = wall.at - wall.size / 2, wall.at + wall.size / 2
					if
						nextPos.X > low.X - 0.5
						and nextPos.X < high.X + 0.5
						and nextPos.Z > low.Z - 0.5
						and nextPos.Z < high.Z + 0.5
					then
						return pos
					end
				end
			end
			pos = nextPos
		end
		return pos
	end

	describe("CarryStayRules (carryStay, issue 4701)", function()
		it("the front doorway and the back door both stop a player who carries a cat", function()
			local front = walk(at(DOOR.X, 0), at(DOOR.X, -30))
			expect(front.Z > DOOR.Z).to.equal(true)
			expect(CarryStayRules.outside(front)).to.equal(false)
			local back = walk(at(BACK.X, 20), at(BACK.X, 45))
			expect(back.Z < BACK.Z).to.equal(true)
			expect(CarryStayRules.outside(back)).to.equal(false)
		end)

		it("the walls stand across both doorways, from the floor to over a jump", function()
			local walls = CarryStayRules.walls()
			expect(#walls).to.equal(2)
			for index, door in { DOOR, BACK } do
				local wall = walls[index]
				local low, high = wall.at - wall.size / 2, wall.at + wall.size / 2
				expect(low.X < door.X - 4 and high.X > door.X + 4).to.equal(true)
				expect(low.Z <= door.Z and high.Z >= door.Z).to.equal(true)
				expect(low.Y <= 0 and high.Y >= 20).to.equal(true)
			end
		end)

		it("a player outside with a cat walks in through either door", function()
			expect(walk(at(DOOR.X, -26), at(DOOR.X, 0)).Z > -1).to.equal(true)
			expect(walk(at(BACK.X, 45), at(BACK.X, 20)).Z < 21).to.equal(true)
		end)

		it("a wall never turns solid on a player who stands in it", function()
			expect(CarryStayRules.solid(at(DOOR.X, CarryStayRules.FRONT), false)).to.equal(false)
			expect(CarryStayRules.solid(at(DOOR.X, CarryStayRules.FRONT + 0.6), false)).to.equal(
				false
			)
			expect(CarryStayRules.solid(at(BACK.X, CarryStayRules.BACK - 0.6), false)).to.equal(
				false
			)
			-- but one it holds is still held right against it
			expect(CarryStayRules.solid(at(DOOR.X, CarryStayRules.FRONT + 0.6), true)).to.equal(
				true
			)
		end)

		it("the tub, the counter and the helpers' places are not at a door", function()
			for _, name in
				{
					"SpotTub",
					"SpotSpawn",
					"SpotStation4",
					"SpotCounter1",
					"SpotCounter6",
					"SpotPickup",
					"SpotGrooming",
				}
			do
				local spot = SpaLayout.INSIDE_SPOTS[name].position
				expect(CarryStayRules.leaving(spot, false)).to.equal(false)
				expect(CarryStayRules.leaving(spot, true)).to.equal(false)
				expect(CarryStayRules.solid(spot, false)).to.equal(true)
			end
			for place = 1, 6 do
				local spot = SpaLayout.WALL_SPOTS[`SpotCounter{place}`].position
				expect(CarryStayRules.leaving(spot, false)).to.equal(false)
			end
		end)

		it(
			"a player stopped at a door counts as leaving, and does not flicker at the edge",
			function()
				expect(CarryStayRules.leaving(walk(at(DOOR.X, 0), at(DOOR.X, -30)), false)).to.equal(
					true
				)
				expect(CarryStayRules.leaving(walk(at(BACK.X, 20), at(BACK.X, 45)), false)).to.equal(
					true
				)
				local edge = at(DOOR.X, CarryStayRules.FRONT + CarryStayRules.DOOR_DEPTH + 1)
				expect(CarryStayRules.leaving(edge, false)).to.equal(false)
				expect(CarryStayRules.leaving(edge, true)).to.equal(true)
				expect(CarryStayRules.leaving(at(DOOR.X, -30), false)).to.equal(true)
			end
		)

		it("the line shows at once, then not again for a while", function()
			expect(CarryStayRules.says(true, 5, -math.huge)).to.equal(true)
			expect(CarryStayRules.says(true, 5 + CarryStayRules.AGAIN_SECONDS - 0.1, 5)).to.equal(
				false
			)
			expect(CarryStayRules.says(true, 5 + CarryStayRules.AGAIN_SECONDS, 5)).to.equal(true)
			expect(CarryStayRules.says(false, 500, 5)).to.equal(false)
		end)

		it("the map's trips refuse a player with a cat in their arms", function()
			for _, doorFlag in { true, false } do
				expect(TownMapRules.carried(CarryRules.ARMS, doorFlag)).to.equal(true)
			end
		end)
	end)
end
