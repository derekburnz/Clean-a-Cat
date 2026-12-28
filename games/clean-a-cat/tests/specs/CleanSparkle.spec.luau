--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Effects = Client:WaitForChild("Effects")
	local CleanSparkle = require(Effects:WaitForChild("CleanSparkle")) :: any
	local PresetData = require(Effects:WaitForChild("Presets")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags) :: any

	-- a tub cat, about 1.8 studs wide and 2.6 tall (ScrubSpotRules), seen from 38 degrees up (WashCamera.SCENE)
	local HALF = Vector3.new(0.9, 1.3, 0.9)
	local TO_CAMERA = Vector3.new(0, math.sin(math.rad(38)), math.cos(math.rad(38)))

	local function hidden(at: Vector3): boolean
		-- inside the cat, or the straight way from here to the camera goes through it
		for i = 0, 16 do
			local p = at + TO_CAMERA * (i * 0.2)
			if math.abs(p.X) < HALF.X and math.abs(p.Y) < HALF.Y and math.abs(p.Z) < HALF.Z then
				return true
			end
		end
		return false
	end

	-- The most a sparkle of `preset` shows (its size times how solid it is) on any way it can fly from `from`, for the
	-- average speed and life. Drag halves the speed `drag` times a second.
	local function mostSeen(preset: any, from: Vector3, axis: Vector3): number
		local speed = (preset.speed[1] + preset.speed[2]) / 2
		local life = (preset.lifetime[1] + preset.lifetime[2]) / 2
		local side = Vector3.new(1, 0, 0)
		local up = Vector3.new(0, axis.Z, -axis.Y) -- at right angles to both (the axis has no X)
		local most = 0
		for tilt = 0, preset.spread, 13 do
			for turn = 0, 330, 30 do
				local a, b = math.rad(tilt), math.rad(turn)
				local dir = axis * math.cos(a)
					+ (side * math.cos(b) + up * math.sin(b)) * math.sin(a)
				for step = 0, 10 do
					local share = step / 10
					local t = share * life
					local far = speed * (1 - 2 ^ (-preset.drag * t)) / (preset.drag * math.log(2))
					if not hidden(from + dir * far) then
						local size = preset.size[1] + (preset.size[2] - preset.size[1]) * share
						local clear = preset.transparency[1]
							+ (preset.transparency[2] - preset.transparency[1]) * share
						most = math.max(most, size * (1 - clear))
					end
				end
			end
		end
		return most
	end

	describe("CleanSparkle (cleanSparkle, issue 5054)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CleanSparkle.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CleanSparkle.FLAG]).to.equal(true)
		end)

		it("finds the cat's side along any way out", function()
			expect(CleanSparkle.exit(Vector3.new(1, 0, 0), HALF)).to.be.near(0.9, 1e-4)
			expect(CleanSparkle.exit(Vector3.new(0, -1, 0), HALF)).to.be.near(1.3, 1e-4)
			expect(CleanSparkle.exit(Vector3.new(0, 0.6, 0.8), HALF)).to.be.near(1.125, 1e-4)
		end)

		it("shows in front of the cat, where the old burst was gone before it was out", function()
			local out = CleanSparkle.exit(TO_CAMERA, HALF) + CleanSparkle.CLEAR
			for _, presets in PresetData.emitters do
				local old = mostSeen(presets.revealSparkle, Vector3.zero, TO_CAMERA)
				expect(old < 0.1).to.equal(true)
				for _, name in { CleanSparkle.NEAR, CleanSparkle.FAR } do
					expect(mostSeen(presets[name], TO_CAMERA * out, TO_CAMERA) >= 0.45).to.equal(
						true
					)
				end
			end
		end)
	end)
end
