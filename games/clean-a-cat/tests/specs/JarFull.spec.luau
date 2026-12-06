--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local JarFull = require(Client:WaitForChild("Effects"):WaitForChild("JarFull")) :: any

	describe("JarFull", function()
		it("is full only at a full fill", function()
			expect(JarFull.full(1)).to.equal(true)
			expect(JarFull.full(1.2)).to.equal(true)
			expect(JarFull.full(0.99)).to.equal(false)
			expect(JarFull.full(nil)).to.equal(false)
			expect(JarFull.full("1")).to.equal(false)
			expect(JarFull.full(0 / 0)).to.equal(false)
		end)
		it("wobbles briefly, dying away, and is still between wobbles", function()
			expect(JarFull.wobble(0)).to.equal(0)
			expect(JarFull.wobble(JarFull.WOBBLE)).to.equal(0)
			expect(JarFull.wobble(1)).to.equal(0)
			local early, late = 0, 0
			for t = 0, JarFull.WOBBLE, 0.005 do
				local a = math.abs(JarFull.wobble(t))
				if t < JarFull.WOBBLE / 3 then
					early = math.max(early, a)
				elseif t > JarFull.WOBBLE * 2 / 3 then
					late = math.max(late, a)
				end
			end
			expect(early > late).to.equal(true)
			expect(early <= JarFull.TILT).to.equal(true)
		end)
	end)
end
