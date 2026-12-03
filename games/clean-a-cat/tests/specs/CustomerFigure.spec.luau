--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CustomerFigure =
		require(Client:WaitForChild("Effects"):WaitForChild("CustomerFigure")) :: any
	local CustomerPose = require(Client:WaitForChild("Effects"):WaitForChild("CustomerPose")) :: any

	local function index(key: string): number
		return table.find(CustomerPose.JOINTS, key) :: number
	end

	describe("CustomerFigure.pieceOf", function()
		it("puts loose parts and the Body's own parts on the body", function()
			expect(CustomerFigure.pieceOf(nil, {})).to.equal(CustomerFigure.BODY)
			expect(CustomerFigure.pieceOf(nil, { "CleanACat_NPC_Customer_Bea_Body" })).to.equal(
				CustomerFigure.BODY
			)
			expect(CustomerFigure.pieceOf(nil, { "Overhead" })).to.equal(CustomerFigure.BODY)
		end)
		it("puts each joint Model's parts on that joint", function()
			for _, key in { "Head", "ArmL", "ArmR", "LegL", "LegR" } do
				expect(CustomerFigure.pieceOf(nil, { "CleanACat_NPC_Customer_Bea_" .. key })).to.equal(
					index(key)
				)
			end
		end)
		it(
			"lets only the model's own child decide, so a cat's head never rides the customer's head",
			function()
				local carried = {
					"CleanACat_NPC_Customer_Bea_ArmR",
					"Carrier",
					"CleanACat_Cat_Muffin",
					"CleanACat_Cat_Muffin_Head",
				}
				expect(CustomerFigure.pieceOf(nil, carried)).to.equal(index("ArmR"))
				local loose = { "Carrier", "CleanACat_Cat_Muffin", "CleanACat_Cat_Muffin_Head" }
				expect(CustomerFigure.pieceOf(nil, loose)).to.equal(CustomerFigure.BODY)
			end
		)
		it("reads a flat model's Piece attribute first", function()
			for _, key in { "Body", "Head", "ArmL", "ArmR", "LegL", "LegR" } do
				expect(CustomerFigure.pieceOf(key, {})).to.equal(index(key))
			end
			expect(CustomerFigure.pieceOf("ArmL", { "CleanACat_NPC_Customer_Bea_Head" })).to.equal(
				index("ArmL")
			)
		end)
		it("falls back to the names when the attribute names no piece", function()
			expect(CustomerFigure.pieceOf("Tail", {})).to.equal(CustomerFigure.BODY)
			expect(CustomerFigure.pieceOf(7, { "CleanACat_NPC_Customer_Bea_LegR" })).to.equal(
				index("LegR")
			)
		end)
	end)

	describe("CustomerFigure.armOutFor", function()
		it("holds the arm out only while carrying with the arm not asked in", function()
			expect(CustomerFigure.armOutFor({ carrying = true }, 20)).to.be.near(math.rad(20), 1e-6)
			expect(CustomerFigure.armOutFor({ carrying = true, armIn = true }, 20)).to.equal(0)
			expect(CustomerFigure.armOutFor({ carrying = false }, 20)).to.equal(0)
			expect(CustomerFigure.armOutFor({}, 20)).to.equal(0)
			expect(CustomerFigure.armOutFor(nil, 20)).to.equal(0)
		end)
	end)

	describe("CustomerFigure, setting the crate down", function()
		it(
			"keeps the arm out through the reach and lets it hang with the hand empty after",
			function()
				local carrying = { carrying = true }
				expect(CustomerFigure.armOutFor(carrying, 20, true, true)).to.be.near(
					math.rad(20),
					1e-6
				)
				expect(CustomerFigure.armOutFor(carrying, 20, true, false)).to.equal(0)
				expect(CustomerFigure.armOutFor(carrying, 20, false, false)).to.be.near(
					math.rad(20),
					1e-6
				)
			end
		)
		it("reaches out and back over REACH_SECONDS", function()
			expect(CustomerFigure.reachAt(0)).to.equal(0)
			expect(CustomerFigure.reachAt(CustomerFigure.REACH_SECONDS)).to.equal(0)
			expect(CustomerFigure.reachAt(CustomerFigure.REACH_SECONDS / 2)).to.be.near(
				CustomerFigure.REACH,
				1e-6
			)
		end)
		it("uses CounterCrate's marks and numbers", function()
			local CounterCrate =
				require(Client:WaitForChild("Effects"):WaitForChild("CounterCrate")) :: any
			expect(CustomerFigure.EMPTY_HAND_ATTRIBUTE).to.equal(CounterCrate.EMPTY_HAND_ATTRIBUTE)
			expect(CustomerFigure.REACH_ATTRIBUTE).to.equal(CounterCrate.REACH_ATTRIBUTE)
			expect(CustomerFigure.REACH).to.equal(CounterCrate.REACH)
			expect(CustomerFigure.REACH_SECONDS).to.equal(CounterCrate.REACH_SECONDS)
		end)
	end)
end
