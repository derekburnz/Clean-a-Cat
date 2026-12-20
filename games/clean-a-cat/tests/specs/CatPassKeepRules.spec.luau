--!strict
return function()
	local CatPassKeepRules = require(game:GetService("ReplicatedStorage").Shared.CatPassKeepRules)
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CatPassViewRules = require(game:GetService("ReplicatedStorage").Shared.CatPassViewRules)

	local SEASON = CatPassRules.SEASONS[1]
	local NOW = SEASON.startsAt + 3600

	local function stateAt(points: number, owned: boolean): CatPassRules.State
		local pass = CatPassRules.clean(nil)
		CatPassRules.roll(pass, NOW)
		pass.points = points
		pass.owned = owned
		return CatPassRules.state(pass, SEASON, NOW, true)
	end

	local function picture(cell: CatPassViewRules.Cell): string
		return cell.icon
	end

	local function keys(state: CatPassRules.State): { string }
		local out = {}
		for index, column in CatPassViewRules.columns(state) do
			out[index] = CatPassKeepRules.columnKey(column, nil, picture)
		end
		return out
	end

	describe("CatPassKeepRules", function()
		it("keeps every column when nothing changed", function()
			local changed =
				CatPassKeepRules.changed(keys(stateAt(250, false)), keys(stateAt(250, false)))
			expect(changed).to.be.ok()
			expect(#(changed :: { number })).to.equal(0)
		end)

		it("names only the claimed level's column after a claim", function()
			local before = stateAt(250, false)
			local after = stateAt(250, false)
			after.free["2"] = true
			local changed = CatPassKeepRules.changed(keys(before), keys(after)) :: { number }
			expect(#changed).to.equal(1)
			expect(changed[1]).to.equal(2)
		end)

		it("names the columns a level up reaches", function()
			local before = keys(stateAt(250, false))
			local after = keys(stateAt(450, false))
			local changed = CatPassKeepRules.changed(before, after) :: { number }
			expect(#changed > 0).to.equal(true)
			expect(table.find(changed, 1)).to.equal(nil)
		end)

		it("names every paid tile's column once the pass is bought", function()
			local changed =
				CatPassKeepRules.changed(keys(stateAt(250, false)), keys(stateAt(250, true)))
			expect(#(changed :: { number })).to.equal(30)
		end)

		it("builds again whole when the column count differs or is empty", function()
			local now = keys(stateAt(250, false))
			local fewer = table.clone(now)
			table.remove(fewer)
			expect(CatPassKeepRules.changed(fewer, now)).to.equal(nil)
			expect(CatPassKeepRules.changed({}, {})).to.equal(nil)
		end)

		it("tells a tile apart by the picture it draws", function()
			local column = CatPassViewRules.columns(stateAt(250, false))[3]
			local plain = CatPassKeepRules.columnKey(column, nil, picture)
			local other = CatPassKeepRules.columnKey(column, nil, function()
				return "Fallback"
			end)
			expect(plain == other).to.equal(false)
		end)
	end)
end
