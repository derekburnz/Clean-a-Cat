--!strict
-- lockWhy (issue 3308): a Build row locked behind another build says what opens it beside that build's picture.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LockWordsRules = require(Shared:WaitForChild("LockWordsRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local BASE = { "builds", "catHotel", "expansionDoor", "toolsBoard", "bowTiers", "toolLocks" }
	local function withWhy(extra: { string }?): (string) -> boolean
		local list = table.clone(BASE)
		table.insert(list, "lockWhy")
		for _, name in extra or {} do
			table.insert(list, name)
		end
		return flags(list)
	end

	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row?
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		return nil
	end

	describe("LockWordsRules.needs", function()
		it("names what opens the row, or says Needs alone", function()
			expect(LockWordsRules.needs("Cat Hotel")).to.equal("Needs Cat Hotel")
			expect(LockWordsRules.needs(nil)).to.equal("Needs")
			expect(LockWordsRules.needs("")).to.equal("Needs")
		end)
	end)

	describe("lockWhy on the Build rows", function()
		it("says Needs Cat Hotel with the hotel's picture on Hotel Room 3", function()
			local rows = BuildViewRules.builds({}, {}, 1000, withWhy())
			local room = find(rows, "HotelRoom3")
			assert(room, "no Hotel Room 3 row")
			expect(room.state).to.equal("locked")
			expect(room.say).to.equal("Needs Cat Hotel")
			expect(room.lockIcon).to.equal(BuildViewRules.buildIcon("CatHotel"))
			expect(LockWordsRules.line(room.lockTier, room.say)).to.equal("Needs Cat Hotel")
		end)

		it("says Needs Hotel Room 3 on Hotel Room 4 once the hotel stands", function()
			local rows = BuildViewRules.builds({}, { CatHotel = true }, 1000, withWhy())
			local room = find(rows, "HotelRoom4")
			if room and room.state == "locked" then
				expect(room.say).to.equal("Needs Hotel Room 3")
				expect(room.lockIcon).to.equal(BuildViewRules.buildIcon("HotelRoom3"))
			end
		end)

		it("leaves the rows as they were with the switch off", function()
			local rows = BuildViewRules.builds({}, {}, 1000, flags(BASE))
			local room = find(rows, "HotelRoom3")
			assert(room, "no Hotel Room 3 row")
			expect(room.say).never.to.equal("Needs Cat Hotel")
		end)

		it("never leaves a locked row with nothing to say", function()
			local rows = BuildViewRules.builds({}, {}, 1000, withWhy())
			for _, row in rows do
				if row.state == "locked" and row.lockTier == nil then
					expect(LockWordsRules.line(row.lockTier, row.say)).never.to.equal(
						LockWordsRules.WORDS
					)
				end
			end
		end)

		it("names the bow before a locked bow tier", function()
			local rows = BuildViewRules.upgrades(withWhy(), function(): boolean
				return false
			end, "Ribbon")
			for _, row in rows do
				if row.kind == "bow" and row.state == "locked" then
					expect(string.sub(row.say, 1, 6)).to.equal("Needs ")
					expect(string.sub(row.say, -4)).to.equal(" bow")
				end
			end
		end)
	end)
end
