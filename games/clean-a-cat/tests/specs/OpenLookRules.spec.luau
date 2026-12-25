--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local OpenLookRules = require(ReplicatedStorage.Shared.OpenLookRules)

	-- the first spa as built: the player by the tub, the counter's front cat and the doorway
	local HEAD = Vector3.new(-1, 7, 3)
	local COUNTER = Vector3.new(12.7, 3.4, -8.9)
	local DOOR = Vector3.new(-10, 0.5, -27)
	-- half of what a phone held sideways (844 x 390, a 70 degree view) sees to each side
	local HALF = math.deg(math.atan(math.tan(math.rad(35)) * 844 / 390))

	local function off(way: Vector3, spot: Vector3): number
		local to = Vector3.new(spot.X - HEAD.X, 0, spot.Z - HEAD.Z).Unit
		return math.deg(math.acos(math.clamp(way:Dot(to), -1, 1)))
	end

	describe("OpenLookRules (openLook)", function()
		it("has the counter and the door both in the picture", function()
			local way = OpenLookRules.toward(HEAD, { COUNTER, DOOR }) :: Vector3
			expect(off(way, COUNTER) < HALF - 10).to.equal(true)
			expect(off(way, DOOR) < HALF - 10).to.equal(true)
			expect(way.Y).to.equal(0)
		end)

		it("has no way with no spot, or with two on opposite sides", function()
			expect(OpenLookRules.toward(HEAD, {})).to.equal(nil)
			expect(OpenLookRules.toward(HEAD, { HEAD })).to.equal(nil)
			expect(
				OpenLookRules.toward(HEAD, { HEAD + Vector3.xAxis * 9, HEAD - Vector3.xAxis * 9 })
			).to.equal(nil)
		end)

		it("keeps the player's own tilt, but never the sky or the floor alone", function()
			local function tilt(degrees: number): number
				local was =
					Vector3.new(0, -math.sin(math.rad(degrees)), math.cos(math.rad(degrees)))
				return -math.deg(math.asin(OpenLookRules.look(-Vector3.zAxis, was).Y))
			end
			expect(tilt(15)).to.be.near(15, 0.01)
			expect(tilt(-30)).to.be.near(OpenLookRules.TILT.least, 0.01)
			expect(tilt(80)).to.be.near(OpenLookRules.TILT.most, 0.01)
			expect(OpenLookRules.look(-Vector3.zAxis, Vector3.zAxis).Z < 0).to.equal(true)
		end)

		it("stands as far off as the player's camera did, short of a wall", function()
			expect(OpenLookRules.distance(12.5, nil)).to.equal(12.5)
			expect(OpenLookRules.distance(12.5, 30)).to.equal(12.5)
			expect(OpenLookRules.distance(12.5, 9)).to.equal(8)
			expect(OpenLookRules.distance(12.5, 2)).to.equal(OpenLookRules.NEAR)
		end)
	end)
end
