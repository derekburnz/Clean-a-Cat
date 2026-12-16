--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ClipStayRules = require(Shared:WaitForChild("ClipStayRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	-- a × b spelled out: the runner's Vector3 has no Cross
	local function cross(a: Vector3, b: Vector3): Vector3
		return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end

	local function rightHanded(pose: any)
		expect(pose.x.Magnitude).to.be.near(1, 1e-6)
		expect(pose.y.Magnitude).to.be.near(1, 1e-6)
		expect(pose.z.Magnitude).to.be.near(1, 1e-6)
		expect(pose.x:Dot(pose.y)).to.be.near(0, 1e-6)
		expect(pose.y:Dot(pose.z)).to.be.near(0, 1e-6)
		expect((cross(pose.x, pose.y) - pose.z).Magnitude).to.be.near(0, 1e-6)
	end

	describe("ClipStayRules (clipStay, issue 3325)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ClipStayRules.FLAG]).to.equal(true)
		end)
		it("lies flat to the screen with its grip down the screen, whatever the camera", function()
			local looks = {
				{ Vector3.new(0, 0, -1), Vector3.new(0, 1, 0) },
				{ Vector3.new(0, -0.64, -0.77).Unit, Vector3.new(0, 0.77, -0.64).Unit }, -- 40 degrees down
				{ Vector3.new(1, -0.5, 0.2).Unit, Vector3.new(0, 1, 0) }, -- an up that is not square to the look
				{ Vector3.new(0, -1, 0), Vector3.new(0, 0, -1) }, -- straight down
			}
			for _, pair in looks do
				local look, up = pair[1], pair[2]
				local pose = ClipStayRules.pose(Vector3.new(1, 2, 3), look, up, false)
				rightHanded(pose)
				expect(pose.y:Dot(look)).to.be.near(-1, 1e-6) -- the jaws' flat faces the player
				expect(pose.z:Dot(up) < 0).to.equal(true) -- the grip points down the screen
				expect(pose.z:Dot(look)).to.be.near(0, 1e-6) -- and never into the tub or out at the camera
			end
		end)
		it("rests under the claw, clear of it, and bites on it", function()
			local claw = Vector3.new(4, 1, -2)
			local look, up = Vector3.new(0, 0, -1), Vector3.new(0, 1, 0)
			local rest = ClipStayRules.pose(claw, look, up, false)
			local bite = ClipStayRules.pose(claw, look, up, true)
			expect((bite.at - claw).Magnitude).to.be.near(0, 1e-9)
			expect((rest.at - claw).Magnitude).to.be.near(ClipStayRules.REST, 1e-9)
			expect(rest.at.Y < claw.Y).to.equal(true) -- down the screen
			expect(rest.at.X).to.be.near(claw.X, 1e-9) -- not over the claw's neighbours to its side
		end)
		it("a camera that gives nothing still makes a frame", function()
			rightHanded(ClipStayRules.pose(Vector3.zero, Vector3.zero, Vector3.zero, false))
			rightHanded(
				ClipStayRules.pose(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(0, -1, 0), true)
			)
		end)
		it("the bite is seen and short", function()
			expect(ClipStayRules.JAW > 0.12).to.equal(true)
			expect(ClipStayRules.BITE >= ClipStayRules.JAW).to.equal(true)
			expect(ClipStayRules.BITE <= 0.4).to.equal(true) -- never slows a quick clipper down
		end)
		it("the next claw is the first long claw of the first paw still to do", function()
			local paw, claw = ClipStayRules.nextClaw({ { false, true, true }, { true } })
			expect(paw).to.equal(1)
			expect(claw).to.equal(2)
			paw, claw = ClipStayRules.nextClaw(
				{ { false, true }, { false, false, true } },
				{ true, false }
			)
			expect(paw).to.equal(2)
			expect(claw).to.equal(3)
			paw, claw = ClipStayRules.nextClaw({ { false }, {} })
			expect(paw).to.equal(nil)
			expect(claw).to.equal(nil)
		end)
	end)
end
