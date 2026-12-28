--!strict
-- ToolsBoardController: the Tools board beside the tub, Model-Agent's board (Spa/BoardProp; the plain slab when the
-- model is missing) with one prompt per tool on its shelves. The player walks up and taps the prompt (a button on
-- touch, a key or gamepad button elsewhere); the server (ToolService) checks and takes the coins. An owned tool's
-- prompt goes away, and so does its display on the shelf. Nothing opens by itself.
-- Behind the LiveFlags switch `toolsBoard`. With `bowTiers` on too, the row below the tools sells the next bow tier
-- (BowRules, issue 508), and goes away once the Golden bow is bought.
-- With `menuOnly` and `buildWindow` on, the board keeps its shelves but has no prompts: tools and bows are bought in
-- the Build window (MenuRules, issue 1028). With `spaTidy` on as well, the board is not placed at all (issue 1756).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoardProp = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BoardProp"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))

local FLAG = "toolsBoard"
local SPEC: BoardProp.Spec = {
	asset = "CleanACat_Prop_ToolsBoard",
	title = "Tools",
	placeholder = "PH_ToolsBoard",
	size = Vector3.new(4, 5, 0.4),
	color = Color3.fromRGB(180, 140, 100),
}

local ToolsBoardController = {}

local board: BoardProp.Board? = nil
local connections: { RBXScriptConnection } = {}

local function owns(id: string): boolean
	return Players.LocalPlayer:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id) == true
end

local function enable()
	if board then
		return
	end
	-- (switch toolLevels, issue 2915) the shelves: Bubble Soap and the Pro Brush as before, or with the levels one
	-- shelf a kind whose prompt sells that tool's next level
	local shelves = ToolRules.shelves(LiveFlags.isOn)
	-- every tool keeps its own shelf (its place in shelves, where the model's display stands), so with one switched
	-- off the next tool's prompt is never on the empty shelf (Review-QA on #432)
	local sellsBows = LiveFlags.isOn(BowRules.FLAG)
	local inMenu = MenuRules.build(LiveFlags.isOn)
	local made =
		BoardProp.make(SPEC, SpaLayout.spot("Tools"), #shelves + (if sellsBows then 1 else 0))
	for row, shelf in shelves do
		local spot = made.rows[row]
		local prompt = Instance.new("ProximityPrompt")
		BoardProp.rowKeys(prompt, row)
		prompt.HoldDuration = ToolRules.BUY_HOLD
		prompt.MaxActivationDistance = ToolRules.PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Parent = spot
		local onSale: string? = nil
		-- a tool on sale shows on its shelf until it is owned; one switched off never shows. A level shelf's display
		-- is its level 2 tool's, where the model has one.
		local function show()
			local id = ToolRules.onShelf(shelf, LiveFlags.isOn, owns)
			onSale = if id and not owns(id) then id else nil
			local tool = if onSale then ToolRules.TOOLS[onSale] else nil
			prompt.Enabled = tool ~= nil and not inMenu
			if tool and onSale then
				local price = ToolRules.priceOf(onSale, LiveFlags.isOn)
				prompt.ActionText = `Buy {tool.name}`
				prompt.ObjectText = if tool.level and LiveFlags.isOn(ToolRules.LEVELS_FLAG)
					then `Level {tool.level}, {price} coins`
					else `{price} coins`
			end
			local display = if ToolRules.TOOLS[shelf] then shelf else ToolRules.idAt(shelf, 2)
			if display then
				BoardProp.showDisplay(made, display, onSale ~= nil)
			end
		end
		show()
		table.insert(
			connections,
			prompt.Triggered:Connect(function()
				if onSale then
					Remotes.event("RequestBuyTool"):FireServer(onSale)
				end
			end)
		)
		for _, id in ToolRules.IDS do
			table.insert(
				connections,
				Players.LocalPlayer
					:GetAttributeChangedSignal(ToolRules.ATTRIBUTE_PREFIX .. id)
					:Connect(show)
			)
		end
	end
	if sellsBows then
		local prompt = Instance.new("ProximityPrompt")
		BoardProp.rowKeys(prompt, #shelves + 1)
		prompt.HoldDuration = ToolRules.BUY_HOLD
		prompt.MaxActivationDistance = ToolRules.PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Parent = made.rows[#shelves + 1]
		local onSale: string? = nil
		-- the next tier from the one in use, which the server shows as BowTier
		local function showNext()
			local tier = BowRules.clean(Players.LocalPlayer:GetAttribute(BowRules.ATTRIBUTE))
				or BowRules.FIRST
			local bows: { [string]: boolean } = {}
			for _, each in BowRules.TIERS do
				bows[each] = true
				if each == tier then
					break
				end
			end
			onSale = BowRules.nextTier(bows)
			local info = if onSale then BowRules.TIER[onSale] else nil
			prompt.Enabled = info ~= nil and not inMenu
			if info and onSale then
				local price = BowRules.priceOf(onSale, LiveFlags.isOn)
				prompt.ActionText = `Buy {info.name} bow`
				prompt.ObjectText = `{price} coins, +{info.bonus} a cat`
			end
		end
		showNext()
		table.insert(
			connections,
			prompt.Triggered:Connect(function()
				if onSale then
					Remotes.event("RequestBuyBow"):FireServer(onSale)
				end
			end)
		)
		table.insert(
			connections,
			Players.LocalPlayer:GetAttributeChangedSignal(BowRules.ATTRIBUTE):Connect(showNext)
		)
	end
	made.root.Parent = Workspace
	board = made
end

local function disable()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	local made = board
	board = nil
	if made then
		made.root:Destroy()
	end
end

-- (switch spaTidy, issue 1756, Derek 2026-12-04: "not need for the tools wall") no board at all while tools and bows
-- are bought in the Build window; without the window the board stays, so they can always be bought.
local function gone(): boolean
	return LiveFlags.isOn(SpaLayout.TIDY_FLAG) and MenuRules.build(LiveFlags.isOn)
end

local function refresh()
	if LiveFlags.isOn(FLAG) and not gone() then
		enable()
	else
		disable()
	end
end

function ToolsBoardController.Init(_controllers: { [string]: any }) end

function ToolsBoardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(refresh)
	-- the bow row comes and goes with its own switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BowRules.FLAG)
		:Connect(function()
			disable()
			refresh()
		end)
	-- menuOnly or the Build window came or went: the board is drawn again with or without its prompts.
	for _, flag in { MenuRules.FLAG, MenuRules.BUILD_FLAG, SpaLayout.TIDY_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				disable()
				refresh()
			end)
	end
	-- A tool's own switch (the Pro Brush's, toolLevels, dryerLevels) changed: the board is drawn again with or without it.
	local watched: { [string]: boolean } = {}
	local toolFlags: { string } = { ToolRules.DRYER_FLAG }
	for _, id in ToolRules.IDS do
		local own = ToolRules.TOOLS[id].flag
		if own then
			table.insert(toolFlags, own)
		end
	end
	for _, toolFlag in toolFlags do
		if not watched[toolFlag] then
			watched[toolFlag] = true
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. toolFlag)
				:Connect(function()
					disable()
					refresh()
				end)
		end
	end
	-- The plot placed or taken away: the board moves to its spot.
	SpaLayout.changed(function()
		local made = board
		if made then
			BoardProp.moveTo(made, SpaLayout.spot("Tools"))
		end
	end)
	refresh()
end

return ToolsBoardController
