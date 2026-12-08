--!strict
-- TownStallController: the Travelling Stall on the client (TownStallRules, switch townStall, issue 2050). It keeps the
-- stock the server sends (StallStock), adds one hand prompt to the stall's Prompt attachment that opens the stall card
-- (UI/StallCard), floats each slot's picture over its Slot1 to Slot3 on the cart (a tick once bought) and fires
-- BuyStallItem(slot, window) on a confirmed buy. Walking past opens nothing. The server decides every buy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Portraits = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Portraits"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local TownStallController = {}

local LOOK_SECONDS = 2 -- how often the square is looked at for the stall's model (it comes and goes with switches)
local PROMPT_NAME = "StallPrompt"
local PIC_NAME = "StallPic"
local PIC_STUDS = 2.6 -- each slot's floating picture, in studs
local PIC_LIFT = Vector3.new(0, 1.6, 0) -- over the slot's attachment
local PIC_DISTANCE = 70 -- studs: hidden farther off

local stock: TownStallRules.Stock = TownStallRules.cleanStock(nil)
local drawnKey = "" -- what the slot pictures last showed
local drawnOn: Model? = nil -- and on which stall model
local seenWindow = 0 -- the restock window the stall card was last opened in (this session)
local mapShown = false -- whether the map card holds the stall's pictures and dot now

local function on(): boolean
	return LiveFlags.isOn(TownStallRules.FLAG) and SpaLayout.ring()
end

local function coins(): number
	local value = Players.LocalPlayer:GetAttribute(Wallet.ATTRIBUTE)
	return if type(value) == "number" then value else 0
end

-- A supply bundle's or decor piece's picture (Icons); a pet draws its portrait instead.
local function pictureOf(item: TownStallRules.Item): string?
	if item.slot == TownStallRules.PET then
		return nil
	elseif item.slot == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(item.id)
		return if bundle then bundle.icon else nil
	end
	return `ShopBuild{item.id}`
end

local function offerOf(item: TownStallRules.Item): TownStallRules.Offer
	return { slot = item.slot, id = item.id, price = item.price, rarity = item.rarity }
end

-- The map card's Stall pin: the three pictures with ticks, and the red dot while a restock window began that the
-- player has not opened the stall card in. Nothing with the switch off.
local function syncMap()
	local live = on()
	if not live then
		if mapShown then
			mapShown = false
			UI.setTownStall({})
			UI.setTownNew("Stall", false)
		end
		return
	end
	mapShown = true
	local tiles = {}
	for _, item in stock.items do
		table.insert(tiles, {
			pet = if item.slot == TownStallRules.PET then item.id else nil,
			rarity = item.rarity,
			icon = pictureOf(item),
			done = item.bought or not item.open,
		})
	end
	UI.setTownStall(tiles)
	UI.setTownNew("Stall", TownMapRules.stallNew(true, stock.window, seenWindow))
end

local function show()
	syncMap()
	local tiles = {}
	local have = coins()
	for _, item in stock.items do
		local pic = pictureOf(item)
		table.insert(tiles, {
			slot = item.slot,
			pet = if item.slot == TownStallRules.PET then item.id else nil,
			rarity = item.rarity,
			icon = pic,
			priceText = Wallet.format(item.price),
			say = TownStallRules.say(offerOf(item)),
			done = item.bought or not item.open,
			afford = have >= item.price,
		})
	end
	UI.setStall({
		next = if stock.nextAt > 0 then TownStallRules.nextText(stock.nextAt) else "",
		tiles = tiles,
	})
end

local function stallModel(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(`{TownPropRules.NAME_PREFIX}Stall`)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function addPrompt(model: Model)
	local anchor = model:FindFirstChild(TownStallRules.PROMPT, true)
	if not (anchor and anchor:IsA("Attachment")) or anchor:FindFirstChild(PROMPT_NAME) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.ActionText = "Shop"
	prompt.ObjectText = "Travelling Stall"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = TownStallRules.REACH - 6 -- inside the server's reach
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		if on() then
			show()
			UI.open(TownStallRules.WINDOW)
		end
	end)
end

-- Each slot's picture over the cart: the pet's portrait or the item's picture, a tick once bought or built.
local function drawPictures(model: Model)
	local parts: { string } = {}
	for _, item in stock.items do
		table.insert(parts, `{item.slot}:{item.id}:{item.bought or not item.open}`)
	end
	local key = table.concat(parts, ",")
	if key == drawnKey and drawnOn == model then
		return
	end
	drawnKey, drawnOn = key, model
	for index, slot in TownStallRules.SLOTS do
		local anchor = model:FindFirstChild(`{TownStallRules.SLOT_PREFIX}{index}`, true)
		if not (anchor and anchor:IsA("Attachment")) then
			continue
		end
		local old = anchor:FindFirstChild(PIC_NAME)
		if old then
			old:Destroy()
		end
		local item: TownStallRules.Item? = nil
		for _, entry in stock.items do
			if entry.slot == slot then
				item = entry
			end
		end
		if item == nil then
			continue
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = PIC_NAME
		gui.Size = UDim2.fromScale(PIC_STUDS, PIC_STUDS)
		gui.StudsOffsetWorldSpace = PIC_LIFT
		gui.MaxDistance = PIC_DISTANCE
		gui.LightInfluence = 0
		gui.Adornee = anchor
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 1)
		holder.Parent = gui
		if item.bought or not item.open then
			Icons.draw("Check", holder)
		elseif item.slot == TownStallRules.PET then
			Portraits.draw(item.id, item.rarity or "Common", holder)
		else
			local pic = pictureOf(item)
			if pic then
				Icons.draw(pic, holder)
			end
		end
		gui.Parent = anchor
	end
end

local function clearPictures(model: Model)
	for _, child in model:GetDescendants() do
		if child.Name == PIC_NAME and child:IsA("BillboardGui") then
			child:Destroy()
		end
	end
	drawnKey = ""
end

local function look()
	local model = stallModel()
	if model == nil then
		drawnKey = ""
		return
	end
	addPrompt(model)
	if on() and #stock.items > 0 then
		drawPictures(model)
	else
		clearPictures(model)
	end
end

function TownStallController.Init(_controllers: { [string]: any }) end

function TownStallController.Start()
	UI.onStallBuy(function(slot: string)
		if on() and stock.window > 0 then
			Remotes.event(TownStallRules.REMOTE):FireServer(slot, stock.window)
		end
	end)
	Remotes.event(TownStallRules.STOCK).OnClientEvent:Connect(function(raw: unknown)
		stock = TownStallRules.cleanStock(raw)
		show()
		look()
	end)
	UI.onOpened(function(name: string)
		if name == TownStallRules.WINDOW then
			seenWindow = stock.window
			syncMap()
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		if UI.isOpen(TownStallRules.WINDOW) then
			show()
		end
	end)
	task.spawn(function()
		while true do
			syncMap()
			look()
			task.wait(LOOK_SECONDS)
		end
	end)
end

return TownStallController
