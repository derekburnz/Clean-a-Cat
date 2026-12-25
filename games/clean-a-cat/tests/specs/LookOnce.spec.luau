--!strict
return function()
	local LookOnce = require(game:GetService("ReplicatedStorage").Shared.LookOnce)

	describe("LookOnce (lookOnce, issue 4514)", function()
		it("says yes to a piece once", function()
			local list = LookOnce.new()
			local a, b = {}, {}
			expect(list.fresh(a)).to.equal(true)
			expect(list.fresh(a)).to.equal(false)
			expect(list.fresh(b)).to.equal(true)
		end)

		it("asks about every piece again after again()", function()
			local list = LookOnce.new()
			local a = {}
			list.fresh(a)
			list.again()
			expect(list.fresh(a)).to.equal(true)
			expect(list.fresh(a)).to.equal(false)
		end)

		it("keeps the lists apart", function()
			local a = {}
			LookOnce.new().fresh(a)
			expect(LookOnce.new().fresh(a)).to.equal(true)
		end)

		it("looks at each piece once when a deep window arrives as Roblox names it", function()
			-- ten frames one inside the other: the listener is called for each, and walks what is inside each
			local pieces = {}
			for i = 1, 10 do
				pieces[i] = {}
			end
			local list = LookOnce.new()
			local looks = 0
			for at = 1, 10 do
				if list.fresh(pieces[at]) then
					looks += 1
					for inside = at + 1, 10 do
						if list.fresh(pieces[inside]) then
							looks += 1
						end
					end
				end
			end
			expect(looks).to.equal(10)
		end)
	end)
end
