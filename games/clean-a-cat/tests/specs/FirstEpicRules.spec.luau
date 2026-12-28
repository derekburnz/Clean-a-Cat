--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatRules = require(Shared:WaitForChild("CatRules"))
	local DirtRules = require(Shared:WaitForChild("DirtRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local Rules = require(Shared:WaitForChild("FirstEpicRules"))

	local function on(): boolean
		return true
	end

	local function zero(): number
		return 0
	end

	describe("FirstEpicRules (firstEpic)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)

		it("names an Epic cat, whichever cats are in the game", function()
			for _, more in { false, true } do
				for _, new in { false, true } do
					for _, variants in { false, true } do
						local kind = Rules.kind(CatRules.rosterFor(more, new, variants).Epic)
						expect(kind).to.be.ok()
						expect(CatRules.rarityOf(kind :: string)).to.equal("Epic")
						expect(kind == Rules.KIND).to.equal(variants)
					end
				end
			end
		end)

		it("is owed only until a customer was served, and once at a time", function()
			local kind = Rules.KIND
			expect(Rules.due(true, 0, kind, nil)).to.equal(true)
			expect(Rules.due(true, 0, kind, "Suds")).to.equal(true)
			expect(Rules.due(true, 0, kind, kind)).to.equal(false)
			expect(Rules.due(true, 1, kind, nil)).to.equal(false)
			expect(Rules.due(true, nil, kind, nil)).to.equal(false)
			expect(Rules.due(true, 0, nil, nil)).to.equal(false)
			expect(Rules.due(false, 0, kind, nil)).to.equal(false)
		end)

		it("is told from any other cat by the server's mark", function()
			expect(Rules.isCat(true, Rules.KIND, Rules.KIND)).to.equal(true)
			expect(Rules.isCat(true, nil, Rules.KIND)).to.equal(false)
			expect(Rules.isCat(true, nil, nil)).to.equal(false)
			expect(Rules.isCat(true, Rules.KIND, "Muffin")).to.equal(false)
			expect(Rules.isCat(false, Rules.KIND, Rules.KIND)).to.equal(false)
		end)

		it("names itself at the take, and nowhere else", function()
			local function read(kind: string?): (string) -> unknown
				return function(name: string): unknown
					return if name == Rules.ATTRIBUTE
						then kind
						elseif name == "CarryKind" then Rules.KIND
						else nil
				end
			end
			expect(Rules.sayFor("takeCat", read(Rules.KIND), on)).to.equal(Rules.SAY)
			expect(Rules.sayFor("tubCat", read(Rules.KIND), on)).never.to.be.ok()
			expect(Rules.sayFor("takeCat", read(nil), on)).never.to.be.ok()
			expect(Rules.sayFor(nil, read(Rules.KIND), on)).never.to.be.ok()
			expect(Rules.sayFor("takeCat", read(Rules.KIND), function(): boolean
				return false
			end)).never.to.be.ok()
		end)

		it("washes as the common first cat did, and pays more", function()
			local level = DirtRules.TUTORIAL[1]
			expect(DirtRules.roll(Rules.KIND, zero, 1, on)).to.equal(level)
			local needs = Rules.needs(DirtRules.needs(Rules.KIND, level))
			expect(table.concat(needs, " ")).to.equal(
				table.concat(DirtRules.needs("Muffin", level), " ")
			)
			expect(CatRules.payFor(Rules.KIND, on).coins > CatRules.payFor("Muffin", on).coins).to.equal(
				true
			)
		end)
	end)
end
