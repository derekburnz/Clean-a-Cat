--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PillLayout = require(Client:WaitForChild("Spa"):WaitForChild("PillLayout"))

	local SIZE = Vector2.new(160, 44)
	local function pill(key: string, x: number, y: number, distance: number, wins: boolean?): any
		return {
			key = key,
			center = Vector2.new(x, y),
			size = SIZE,
			wins = wins == true,
			distance = distance,
		}
	end

	describe("PillLayout.keep", function()
		it("shows at most `limit` pills, nearest first, with a winner first of all", function()
			local kept = PillLayout.keep({
				pill("a", 0, 0, 3),
				pill("b", 0, 100, 1),
				pill("c", 0, 200, 2),
				pill("take", 0, 300, 9, true),
			}, 2)
			expect(kept.take).to.equal(true)
			expect(kept.b).to.equal(true)
			expect(kept.c).to.equal(nil)
			expect(kept.a).to.equal(nil)
		end)

		it("leaves out pills past `near`, unless they win", function()
			local kept = PillLayout.keep(
				{ pill("near", 0, 0, 4), pill("far", 0, 100, 14), pill("take", 0, 200, 20, true) },
				nil,
				10
			)
			expect(kept.near).to.equal(true)
			expect(kept.far).to.equal(nil)
			expect(kept.take).to.equal(true)
		end)

		it("shows pills that stand apart", function()
			local kept = PillLayout.keep({ pill("crate", 100, 100, 6), pill("brush", 100, 200, 4) })
			expect(kept.crate).to.equal(true)
			expect(kept.brush).to.equal(true)
		end)

		it("hides the farther of two overlapping pills", function()
			local kept = PillLayout.keep({ pill("crate", 100, 100, 3), pill("brush", 130, 110, 5) })
			expect(kept.crate).to.equal(true)
			expect(kept.brush).to.equal(nil)
		end)

		it("lets a winning pill beat a nearer one", function()
			local kept =
				PillLayout.keep({ pill("crate", 100, 100, 2), pill("take", 120, 100, 9, true) })
			expect(kept.take).to.equal(true)
			expect(kept.crate).to.equal(nil)
		end)

		it("keeps the margin between pills", function()
			local touching = PillLayout.keep({ pill("a", 0, 0, 1), pill("b", 162, 0, 2) })
			expect(touching.b).to.equal(nil)
			local apart = PillLayout.keep({ pill("a", 0, 0, 1), pill("b", 165, 0, 2) })
			expect(apart.b).to.equal(true)
		end)

		it("checks a pill against every kept one", function()
			local kept =
				PillLayout.keep({ pill("a", 0, 0, 1), pill("b", 0, 100, 2), pill("c", 20, 90, 3) })
			expect(kept.a).to.equal(true)
			expect(kept.b).to.equal(true)
			expect(kept.c).to.equal(nil)
		end)
	end)

	describe("clearing the jump button (pillJumpClear)", function()
		local from, to = Vector2.new(700, 280), Vector2.new(770, 350)
		it("lifts a pill on the button until it is just clear, wherever it touches", function()
			for _, center in { Vector2.new(640, 300), Vector2.new(735, 340), Vector2.new(780, 270) } do
				local up = PillLayout.lift(center, SIZE, from, to)
				expect(up > 0).to.equal(true)
				local bottom = center.Y - up + SIZE.Y / 2
				expect(bottom).to.equal(from.Y - PillLayout.JUMP_CLEAR)
				expect(PillLayout.lift(center - Vector2.new(0, up), SIZE, from, to)).to.equal(0)
			end
		end)
		it("leaves a pill beside, above or below the button alone", function()
			for _, center in { Vector2.new(600, 300), Vector2.new(735, 240), Vector2.new(735, 380) } do
				expect(PillLayout.lift(center, SIZE, from, to)).to.equal(0)
			end
		end)
		it("puts a new pill in its place at once and eases one that shows", function()
			expect(PillLayout.ease(nil, 40, 1 / 60)).to.equal(40)
			local up = 0
			for _ = 1, 60 do
				local after = PillLayout.ease(up, 40, 1 / 60)
				expect(after >= up and after <= 40).to.equal(true)
				up = after
			end
			expect(up).to.equal(40)
		end)
	end)
end
