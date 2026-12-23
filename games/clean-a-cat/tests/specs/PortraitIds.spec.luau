--!strict
-- (issue 2717) Every cat and pet the game can show has its own portrait id, so no bubble, card or Index tile falls
-- back to the emoji stand-in for want of an id. An id that is there but will not load (no Use permission for the
-- experience) is the asset-permissions workflow's job, which now grants on dev after each merge.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local CatRules = require(Shared:WaitForChild("CatRules")) :: any
	local CrateRules = require(Shared:WaitForChild("CrateRules")) :: any
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local IMAGES =
		require(Client:WaitForChild("UI"):WaitForChild("PortraitIds")) :: { [string]: string }

	local function hasId(key: string): boolean
		local id = IMAGES[key]
		return type(id) == "string" and string.match(id, "^rbxassetid://%d+$") ~= nil
	end

	local function cats(): { string }
		local list: { string } = {}
		for _, roster in
			{ CatRules.ROSTER, CatRules.MORE_ROSTER, CatRules.NEW_ROSTER, CatRules.VARIANT_ROSTER }
		do
			for _, names in roster do
				for _, name in names do
					table.insert(list, name)
				end
			end
		end
		for _, name in CatRules.SPECIAL_CATS do
			table.insert(list, name)
		end
		for _, name in CatRules.VARIANT_SPECIALS do
			table.insert(list, name)
		end
		return list
	end

	-- every string anywhere in CrateRules' tables that CrateRules knows as a pet
	local function pets(): { string }
		local found: { [string]: boolean } = {}
		local seen: { [any]: boolean } = {}
		local function walk(value: any)
			if type(value) == "string" then
				if CrateRules.rarityOf(value) ~= nil then
					found[value] = true
				end
			elseif type(value) == "table" and not seen[value] then
				seen[value] = true
				for k, v in value do
					walk(k)
					walk(v)
				end
			end
		end
		walk(CrateRules)
		local list: { string } = {}
		for name in found do
			table.insert(list, name)
		end
		table.sort(list)
		return list
	end

	describe("PortraitIds", function()
		it("has a clean portrait id for every cat", function()
			local missing: { string } = {}
			for _, name in cats() do
				if not hasId(name) then
					table.insert(missing, name)
				end
			end
			expect(table.concat(missing, ", ")).to.equal("")
		end)
		it(
			"has a dirt level 1 to 4 portrait id for every cat (the counter bubble shows the cat as dirty as it is)",
			function()
				local missing: { string } = {}
				for _, name in cats() do
					for level = 1, 4 do
						if not hasId(`{name}_Dirty{level}`) then
							table.insert(missing, `{name}_Dirty{level}`)
						end
					end
				end
				expect(table.concat(missing, ", ")).to.equal("")
			end
		)
		it(
			"has a dirt level 1 to 4 portrait id for Suds, the mascot (issue 4131: his result card drew three brown circles for want of one)",
			function()
				local missing: { string } = {}
				for level = 1, 4 do
					if not hasId(`Suds_Dirty{level}`) then
						table.insert(missing, `Suds_Dirty{level}`)
					end
				end
				expect(table.concat(missing, ", ")).to.equal("")
			end
		)
		it("has a portrait id for every pet", function()
			local list = pets()
			expect(#list > 30).to.equal(true)
			local missing: { string } = {}
			for _, name in list do
				if not hasId(name) then
					table.insert(missing, name)
				end
			end
			expect(table.concat(missing, ", ")).to.equal("")
		end)
	end)
end
