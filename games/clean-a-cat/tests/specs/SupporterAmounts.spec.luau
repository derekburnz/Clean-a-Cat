--!strict
-- The Top Supporters board with the switch supporterAmounts (issue 4712): totals, character faces, live order.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SupporterRules = require(Shared:WaitForChild("SupporterRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local Remotes = require(Shared:WaitForChild("Remotes"))
	local Wallet = require(Shared:WaitForChild("Wallet"))

	local function never(_key: string): boolean
		return false
	end

	local function named(key: string): string?
		return `Name{key}`
	end

	local PAGE: { SupporterRules.Entry } = {
		{ key = "11", value = 500 },
		{ key = "22", value = 300 },
		{ key = "33", value = 100 },
	}

	describe("SupporterRules (supporterAmounts, issue 4712)", function()
		it("sits behind a switch that starts off, with its remote listed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SupporterRules.AMOUNTS_FLAG]).to.equal(true)
			expect(table.find(Remotes.ServerToClient, SupporterRules.TOTAL_REMOTE)).to.be.ok()
		end)

		it("puts the id and the total on a row only when asked", function()
			local rows = SupporterRules.board(PAGE, named, never, true)
			expect(rows[1].id).to.equal(11)
			expect(rows[1].robux).to.equal(500)
			local plain = SupporterRules.board(PAGE, named, never, false)
			expect(plain[1].id).to.equal(nil)
			expect(plain[1].robux).to.equal(nil)
		end)

		it("moves a buyer past the one they overtook, once", function()
			local page = SupporterRules.withHere(PAGE, { ["33"] = 350 })
			expect(#page).to.equal(3)
			local rows, places = SupporterRules.board(page, named, never, true)
			expect(rows[2].id).to.equal(33)
			expect(rows[2].robux).to.equal(350)
			expect(places["33"]).to.equal(2)
			expect(places["22"]).to.equal(3)
			expect(PAGE[3].value).to.equal(100) -- the read itself is not changed
		end)

		it("adds a first supporter and keeps equal totals on one place in one order", function()
			local page = SupporterRules.withHere(PAGE, { ["44"] = 300 })
			local rows, places = SupporterRules.board(page, named, never, true)
			expect(#rows).to.equal(4)
			expect(rows[2].id).to.equal(22)
			expect(rows[3].id).to.equal(44)
			expect(places["22"]).to.equal(2)
			expect(places["44"]).to.equal(2)
			expect(places["33"]).to.equal(4)
		end)

		it("sends nothing of a hidden player: no name, id or total", function()
			local gone = SupporterRules.withHere(PAGE, { ["22"] = 0 })
			for _, page in { gone, PAGE } do
				local rows, places = SupporterRules.board(
					page,
					named,
					function(key: string): boolean
						return key == "22"
					end,
					true
				)
				expect(#rows).to.equal(2)
				for _, row in rows do
					expect(row.id ~= 22 and row.name ~= "Name22" and row.robux ~= 300).to.equal(
						true
					)
				end
				expect(places["22"]).to.equal(nil)
			end
		end)

		it("reads ids and totals from the attribute, and drops bad ones", function()
			local rows = SupporterRules.decode({
				{ name = "Ann", place = 1, id = 11, robux = 1240 },
				{ name = "Bo", place = 2, id = "22", robux = -5 },
			})
			expect(rows[1].id).to.equal(11)
			expect(rows[1].robux).to.equal(1240)
			expect(rows[2].id).to.equal(nil)
			expect(rows[2].robux).to.equal(nil)
		end)

		it("finds the own row by id, also when two players share a name", function()
			local rows: { SupporterRules.Row } = {
				{ name = "Ada", place = 1, id = 11, robux = 9 },
				{ name = "Ada", place = 1, id = 22, robux = 9 },
			}
			expect(SupporterRules.mineIndex(rows, 1, "Ada", false, 22)).to.equal(2)
			expect(SupporterRules.mineIndex(rows, 1, "Ada", false, 33)).to.equal(nil)
			expect(SupporterRules.mineIndex(rows, 1, "Ada", true, 22)).to.equal(nil)
		end)

		it("writes a total short enough for its box", function()
			expect(Wallet.format(999999)).to.equal("999,999")
			expect(Wallet.format(1234567)).to.equal("1.2M")
		end)
	end)
end
