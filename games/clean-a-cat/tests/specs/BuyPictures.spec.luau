--!strict
-- Issue 1122 (Derek 2026-11-27: buyable items sharing one icon): every thing a player can buy draws its own picture.
-- Two different items may never resolve to one image id; the same item (a pass on its Shop card and in the starter
-- pack) keeps one picture everywhere.
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Icons =
		require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons")) :: any
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BowRules = require(Shared:WaitForChild("BowRules")) :: any
	local BuildRules = require(Shared:WaitForChild("BuildRules")) :: any
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules")) :: any
	local Passes = require(Shared:WaitForChild("Passes")) :: any
	local ShopViewRules = require(Shared:WaitForChild("ShopViewRules")) :: any
	local StarterViewRules = require(Shared:WaitForChild("StarterViewRules")) :: any
	local ToolRules = require(Shared:WaitForChild("ToolRules")) :: any

	local function allOn(_flag: string): boolean
		return true
	end
	local function allOff(_flag: string): boolean
		return false
	end
	local function anyPrice(_key: string): number
		return 100
	end

	describe("pictures of things to buy (issue 1122)", function()
		it("gives every build, tool, paid bow, pass and starter item its own image", function()
			local imageOf: { [string]: string } = {} -- item -> image id
			local itemOf: { [string]: string } = {} -- image id -> item
			local problems: { string } = {}
			local function claim(item: string, iconName: string)
				local image = Icons.IMAGES[iconName]
				if type(image) ~= "string" or image == "" then
					table.insert(problems, `{item} has no picture ({iconName})`)
					return
				end
				local had = imageOf[item]
				if had ~= nil and had ~= image then
					table.insert(problems, `{item} draws two pictures`)
				end
				imageOf[item] = image
				local other = itemOf[image]
				if other ~= nil and other ~= item then
					table.insert(problems, `{item} and {other} share {image}`)
				end
				itemOf[image] = item
			end
			for id in BuildRules.ITEMS do
				claim(`build {id}`, BuildViewRules.buildIcon(id))
			end
			-- (toolLevels, issues 2915 and 2935) each tool level has its own picture; a level still on its kind's
			-- shared picture (`icon`, the Shower's until they are redrawn) counts as one item with its kind
			for id, tool in ToolRules.TOOLS do
				claim(
					`tool {if tool.icon then tool.kind or id else id}`,
					BuildViewRules.toolIcon(id)
				)
			end
			for _, tier in BowRules.TIERS do
				if tier ~= BowRules.FIRST then -- the free first bow is not bought
					claim(`bow {tier}`, BuildViewRules.bowIcon(tier))
				end
			end
			-- A pass made on no experience yet (every id 0) is sold nowhere: its picture may still wait for its group
			-- upload (issue 2368, 4x Coins). Its picture must be in before its first id goes in, so this fails then.
			local function madeAnywhere(key: string): boolean
				for _, ids in Passes.IDS_BY_GAME do
					local id = ids[key]
					if type(id) == "number" and id > 0 then
						return true
					end
				end
				return false
			end
			-- (builderGone, issue 4735) every switch but that one, with which the Second Builder has no card
			local function builderOn(flag: string): boolean
				return flag ~= "builderGone"
			end
			-- the Shop's cards: with nothing owned, then with 2x owned (3x takes its place), then 3x (4x takes its)
			for _, owned in { {}, { DoubleCoins = true }, { TripleCoins = true } } do
				local cards = ShopViewRules.cards(anyPrice, function(key: string): boolean
					return (owned :: any)[key] == true
				end, builderOn)
				for _, card in cards do
					if madeAnywhere(card.key) or Icons.IMAGES[card.icon] ~= "" then
						claim(`pass {card.key}`, card.icon)
					end
				end
			end
			for _, key in Passes.KEYS do
				expect(imageOf[`pass {key}`] ~= nil or not madeAnywhere(key)).to.equal(true)
			end
			-- the starter pack's items, with and without the Second Builder swap, and with the Extra Worker's
			local switchSets: { (string) -> boolean } = { allOn, allOff, builderOn }
			for _, isOn in switchSets do
				for _, item in StarterViewRules.items(anyPrice, isOn) do
					claim(`pass {item.key}`, item.icon)
				end
			end
			table.sort(problems)
			expect(table.concat(problems, "; ")).to.equal("")
		end)
	end)
end
