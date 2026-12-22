--!strict
-- SceneView (issue 3944, switch sceneSure): the pure parts of the camera pick. The pick itself is run on every build
-- and Spa Level in the placed spa by tools/cloudcheck/scenecheck.
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local SceneView = require(Client:WaitForChild("Effects"):WaitForChild("SceneView")) :: any

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-4
	end

	describe("the scene camera pick", function()
		it("tries the player's side at the framing distance first", function()
			local order = SceneView.order()
			expect(order[1].turn).to.equal(0)
			expect(order[1].out).to.equal(1)
			expect(#order).to.equal(#SceneView.TURNS * #SceneView.STEPS)
		end)
		it("tries every side before it moves the camera nearer or higher", function()
			local order = SceneView.order()
			for i = 1, #SceneView.TURNS do
				expect(order[i].out).to.equal(SceneView.STEPS[1].out)
				expect(order[i].up).to.equal(SceneView.STEPS[1].up)
			end
			expect(order[#SceneView.TURNS + 1].turn).to.equal(0)
		end)
		it("never stands nearer than three fifths of the framing distance", function()
			for _, step in SceneView.STEPS do
				expect(step.out >= 0.6).to.equal(true)
				expect(step.out <= 1).to.equal(true)
			end
		end)
		it("takes its own turns and steps when given", function()
			local order = SceneView.order({ 0, 15 }, { { out = 1, up = 0.2 } })
			expect(#order).to.equal(2)
			expect(order[2].turn).to.equal(15)
			expect(order[2].up).to.equal(0.2)
		end)
		it("needs most of the box in sight, and more to stop looking", function()
			expect(SceneView.LEAST >= 0.6).to.equal(true)
			expect(SceneView.SEEN > SceneView.LEAST).to.equal(true)
			expect(SceneView.ROOM >= 1).to.equal(true)
		end)
	end)

	describe("turning a way round the up axis", function()
		it("keeps its length and height", function()
			local v = SceneView.turned(Vector3.new(3, 2, 4), 70)
			expect(near(v.Y, 2)).to.equal(true)
			expect(near(Vector3.new(v.X, 0, v.Z).Magnitude, 5)).to.equal(true)
		end)
		it("turns a quarter and a half", function()
			local quarter = SceneView.turned(Vector3.new(0, 0, 1), 90)
			expect(near(quarter.X, 1)).to.equal(true)
			expect(near(quarter.Z, 0)).to.equal(true)
			local half = SceneView.turned(Vector3.new(0, 0, 1), 180)
			expect(near(half.Z, -1)).to.equal(true)
		end)
	end)

	describe("where the camera stands for a try", function()
		it("is out along the way, to its side and up", function()
			local eye = SceneView.eye(
				Vector3.new(10, 5, 0),
				Vector3.new(0, 0, 1),
				{ turn = 0, out = 1, up = 0.15 },
				20,
				3
			)
			expect(near(eye.Z, 20)).to.equal(true)
			expect(near(eye.Y, 5 + 3)).to.equal(true)
			expect(near(math.abs(eye.X - 10), 3)).to.equal(true)
		end)
		it("comes nearer on every axis for a nearer try", function()
			local focus = Vector3.new(0, 0, 0)
			local far =
				SceneView.eye(focus, Vector3.new(1, 0, 0), { turn = 0, out = 1, up = 0.4 }, 10, 3)
			local close =
				SceneView.eye(focus, Vector3.new(1, 0, 0), { turn = 0, out = 0.5, up = 0.4 }, 10, 3)
			expect(near(close.X, far.X / 2)).to.equal(true)
			expect(near(close.Y, far.Y / 2)).to.equal(true)
			expect(near(close.Z, far.Z / 2)).to.equal(true)
		end)
		it("stands under the focus for a try from below", function()
			local eye = SceneView.eye(
				Vector3.new(0, 10, 0),
				Vector3.new(1, 0, 0),
				{ turn = 0, out = 1, up = -0.4 },
				10,
				0
			)
			expect(eye.Y < 10).to.equal(true)
		end)
	end)

	describe("the box points that must be seen", function()
		it("are the middle first, then the corners and face middles, inside the box", function()
			local half = Vector3.new(4, 2, 1)
			local points = SceneView.points(half)
			expect(#points).to.equal(15)
			expect(points[1].Magnitude).to.equal(0)
			for _, p in points do
				expect(math.abs(p.X) < half.X).to.equal(true)
				expect(math.abs(p.Y) < half.Y).to.equal(true)
				expect(math.abs(p.Z) < half.Z).to.equal(true)
			end
		end)
	end)

	describe("where a ray enters a box", function()
		local half = Vector3.new(1, 1, 1)
		it("is part way along for a ray from outside", function()
			local t = SceneView.enter(Vector3.new(-5, 0, 0), Vector3.new(10, 0, 0), half)
			expect(near(t, 0.4)).to.equal(true)
		end)
		it("is the start for a ray that begins inside", function()
			expect(SceneView.enter(Vector3.new(0, 0, 0), Vector3.new(10, 0, 0), half)).to.equal(0)
		end)
		it("is the end for a ray that misses or stops short", function()
			expect(SceneView.enter(Vector3.new(-5, 3, 0), Vector3.new(10, 0, 0), half)).to.equal(1)
			expect(SceneView.enter(Vector3.new(-5, 0, 0), Vector3.new(2, 0, 0), half)).to.equal(1)
		end)
	end)

	describe("the screen rays", function()
		it("are nine, the middle first, and stay inside the screen", function()
			local rays = SceneView.grid(1.2, 0.7)
			expect(#rays).to.equal(9)
			expect(rays[1].X).to.equal(0)
			expect(rays[1].Y).to.equal(0)
			for _, ray in rays do
				expect(ray.Z).to.equal(-1)
				expect(math.abs(ray.X) < 1.2).to.equal(true)
				expect(math.abs(ray.Y) < 0.7).to.equal(true)
			end
		end)
	end)
end
