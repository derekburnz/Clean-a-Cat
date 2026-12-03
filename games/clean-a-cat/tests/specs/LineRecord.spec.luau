--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

return function()
	describe("LineRecord", function()
		it(
			"ships behind localCustomers, off by default, with step two's switch registered too",
			function()
				expect(LineRecord.FLAG).to.equal("localCustomers")
				expect(LineRecord.FLAT_FLAG).to.equal("flatCustomers")
				for _, flag in { LineRecord.FLAG, LineRecord.FLAT_FLAG } do
					expect(table.find(LiveFlags.KEYS, flag)).to.be.ok()
					expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				end
			end
		)

		it(
			"keeps the records and this device's figures in two folders, the figures under the old name",
			function()
				-- every reader of a figure looks in the plot's "Customers" folder: that name stays the figures'
				expect(LineRecord.FIGURES).to.equal("Customers")
				expect(LineRecord.FOLDER == LineRecord.FIGURES).to.equal(false)
				expect(LineRecord.TAG == WalkRules.TAG).to.equal(false)
			end
		)

		it("copies what a figure carries and keeps the build notes to the record", function()
			for _, name in
				{
					"LinePlace",
					"LineLook",
					"LineLeaving",
					"CatKind",
					WalkRules.TO_ATTRIBUTE,
					WalkRules.AT_ATTRIBUTE,
					WalkRules.FILE_ATTRIBUTE,
					HeartRules.FILL_ATTRIBUTE,
					CounterRules.PLACE_ATTRIBUTE,
					CounterRules.SPOT_AT_ATTRIBUTE,
					CounterRules.SET_ATTRIBUTE,
					CounterRules.READY_ATTRIBUTE,
					CounterRules.CRATE_SPOT_ATTRIBUTE,
					"Idle",
				}
			do
				expect(LineRecord.copied(name)).to.equal(true)
			end
			for _, name in
				{
					LineRecord.ASSET,
					LineRecord.PARTS,
					LineRecord.SPOT,
					LineRecord.CARRIER,
					LineRecord.CARRIER_PARTS,
					LineRecord.CARRIER_CAT,
					LineRecord.CARRIER_CAT_PARTS,
					LineRecord.HAS_CAT,
					LineRecord.SPARE_GONE,
					LineRecord.DIRT,
					LineRecord.CALM,
					LineRecord.CAT_ASSET,
					LineRecord.CAT_PARTS,
					LineRecord.CAT_AT,
					LineRecord.CAT_PACKED,
				}
			do
				expect(LineRecord.copied(name)).to.equal(false)
			end
		end)

		it("takes a model as whole only once every piece the server counted is here", function()
			expect(LineRecord.whole(39, 40)).to.equal(false)
			expect(LineRecord.whole(0, 40)).to.equal(false)
			expect(LineRecord.whole(40, 40)).to.equal(true)
			expect(LineRecord.whole(41, 40)).to.equal(true)
		end)

		it("takes a model as whole when the record has no count", function()
			expect(LineRecord.whole(3, nil)).to.equal(true)
			expect(LineRecord.whole(3, "40")).to.equal(true)
			expect(LineRecord.whole(3, 0 / 0)).to.equal(true)
		end)

		it("reads a spot and a model name only from the right kind of value", function()
			-- a real CFrame is read in the fake game (tools/cloudcheck/linecheck.mjs): the specs' Roblox has none
			expect(LineRecord.frame(nil)).to.equal(nil)
			expect(LineRecord.frame(5)).to.equal(nil)
			expect(LineRecord.frame("x")).to.equal(nil)
			expect(LineRecord.name("CleanACat_NPC_Customer_Mo")).to.equal(
				"CleanACat_NPC_Customer_Mo"
			)
			expect(LineRecord.name("")).to.equal(nil)
			expect(LineRecord.name(nil)).to.equal(nil)
			expect(LineRecord.name(7)).to.equal(nil)
		end)

		it("lets a handed cat go under a name no card, prompt or pack looks for", function()
			expect(LineRecord.GONE_NAME == CounterRules.CAT_NAME).to.equal(false)
			expect(LineRecord.GONE_NAME == CounterRules.PACKED_NAME).to.equal(false)
			expect(CounterRules.isCarrierCat(LineRecord.GONE_NAME)).to.equal(false)
			expect(LineRecord.HANDOVER_SECONDS > 0).to.equal(true)
			expect(LineRecord.WAIT_SECONDS > 1).to.equal(true)
		end)
	end)
end
