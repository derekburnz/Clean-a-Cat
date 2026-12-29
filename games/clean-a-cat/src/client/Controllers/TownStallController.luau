--!strict
-- TownStallController: the Travelling Stall on the client (TownStallRules, switch townStall, issue 2050). It keeps the
-- stock the server sends (StallStock), adds one hand prompt to the stall's Prompt attachment that opens the stall card
-- (UI/StallCard), floats each slot's picture over its Slot1 to Slot3 on the cart (a tick once bought) and fires
-- BuyStallItem(slot, window) on a confirmed buy. The server decides every buy.
-- (walkUpStands, issue 2320) Derek: "don't hover things like check marks or the actual stock of what is there. Just
-- have them go into the menu. When they walk nearby, have it auto open." With the switch on nothing floats over the
-- cart (the stock and ticks show only in the card), and WalkUpController's ring opens the card (TownStallController.open)
-- and turns the hand prompt off while the ring stands.
-- (stallStock, issue 3576) The stock stall: each tile also carries its name, what it is for, how many are left, a
-- crate's kind (its chances strip) and the Decor Crate's pieces; the card's top line counts down to the next stock
-- from the server's clock, once a second while the card is open.
-- (marketMore, issue 5217) A wallpaper's tile shows its Looks picture.
-- (oneLookCrate, issue 5171) The Decor Crate's row is the Cosmetic Crate: its picture, name and this player's own
-- chances and luck count, from the attributes the Crates window reads.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))
local WalkUpRules = require(Shared:WaitForChild("WalkUpRules"))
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

local function on(): boolean
	return LiveFlags.isOn(TownStallRules.FLAG) and SpaLayout.ring()
end

local function coins(): number
	local value = Players.LocalPlayer:GetAttribute(Wallet.ATTRIBUTE)
	return if type(value) == "number" then value else 0
end

-- A supply bundle's or decor piece's picture (Icons); a pet draws its portrait instead.
local function pictureOf(item: TownStallRules.Item): string?
	local kind = TownStallRules.kindOf(item)
	if kind == TownStallRules.PET then
		return nil
	elseif kind == TownStallRules.CRATE then
		return CrateRules.icon(item.id)
	elseif kind == TownStallRules.DECOR_CRATE then
		return if CosmeticCrateRules.one()
			then CosmeticCrateRules.ICON
			else TownStallRules.DECOR_CRATE_ICON
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(item.id)
		return if bundle then bundle.icon else nil
	elseif kind == TownStallRules.WALLPAPER then
		return `Theme{item.id}`
	end
	return `ShopBuild{item.id}`
end

local function offerOf(item: TownStallRules.Item): TownStallRules.Offer
	return {
		slot = item.slot,
		id = item.id,
		price = item.price,
		rarity = item.rarity,
		kind = item.kind,
	}
end

-- (stallTrim, issue 3757) The odds list behind a random item's Odds button: every prize with its picture, name and
-- chance, from the very lists the server rolls from (CrateRules.odds through CrateViewRules.rows; the Decor Crate's
-- pool). Nil for anything that is not random.
type OddRow = { pet: string?, rarity: string?, icon: string?, name: string, chance: string }
local function oddsOf(item: TownStallRules.Item, held: boolean): { OddRow }?
	local kind = TownStallRules.kindOf(item)
	if kind == TownStallRules.CRATE then
		local out: { OddRow } = {}
		for _, row in CrateViewRules.rows(item.id, {}) do
			table.insert(
				out,
				{ pet = row.pet, rarity = row.rarity, name = row.pet, chance = row.chance }
			)
		end
		return out
	elseif kind == TownStallRules.DECOR_CRATE and CosmeticCrateRules.one() then
		local player = Players.LocalPlayer
		local left = player:GetAttribute(CosmeticCrateRules.LUCK_ATTRIBUTE)
		return CosmeticCrateRules.marketOdds(
			CosmeticCrateRules.readOwned(player:GetAttribute(CosmeticCrateRules.OWNED_ATTRIBUTE)),
			if type(left) == "number" then left else nil
		) :: { any }
	elseif kind == TownStallRules.DECOR_CRATE then
		local out: { OddRow } = {}
		local pool: { string } = item.pool or {}
		local chance = DecorCrateRules.chanceText(#pool)
		for _, id in pool do
			local build = BuildRules.ITEMS[id]
			table.insert(
				out,
				{ icon = `ShopBuild{id}`, name = if build then build.name else id, chance = chance }
			)
		end
		if #out == 0 and held then
			-- every piece built: an open pays coins, its one outcome (issue 3708)
			table.insert(out, {
				icon = "Coins",
				name = `{Wallet.format(DecorCrateRules.REFUND)} coins`,
				chance = "100%",
			})
		end
		return out
	end
	return nil
end

-- (stallStock) The top line: the time to the next stock, by the server's clock.
local function nextLine(): string
	if stock.nextAt <= 0 then
		return ""
	end
	if stock.stock then
		return TownStallRules.leftText(stock.nextAt - Workspace:GetServerTimeNow())
	end
	return TownStallRules.nextText(stock.nextAt)
end

local function show()
	local tiles = {}
	local have = coins()
	local big = LiveFlags.isOn(CrateRules.BIG_FLAG)
	local held = LiveFlags.isOn(DecorCrateRules.FLAG)
	local trim = stock.stock == true and LiveFlags.isOn(TownStallRules.TRIM_FLAG)
	local bigShop = LiveFlags.isOn(SupplyRules.SHOP_FLAG)
	for _, item in stock.items do
		local pic = pictureOf(item)
		local offer = offerOf(item)
		local kind = TownStallRules.kindOf(item)
		local pool = item.pool
		local one = kind == TownStallRules.DECOR_CRATE and CosmeticCrateRules.one()
		table.insert(tiles, {
			slot = item.slot,
			pet = if kind == TownStallRules.PET then item.id else nil,
			rarity = item.rarity,
			icon = pic,
			priceText = if item.free then TownStallRules.FREE_WORD else Wallet.format(item.price),
			say = if one then CosmeticCrateRules.NAME else TownStallRules.say(offer),
			done = item.bought or not item.open,
			afford = have >= item.price,
			free = item.free, -- (marketFree) the free first item: a green FREE button, one tap
			name = if one
				then CosmeticCrateRules.NAME
				elseif stock.stock then TownStallRules.nameOf(offer)
				else nil,
			does = if one
				then "Open it for a new look"
				elseif stock.stock then TownStallRules.does(offer, big, held)
				else nil,
			extra = if stock.stock then TownStallRules.contents(offer) else nil,
			left = item.left,
			crate = if kind == TownStallRules.CRATE then item.id else nil,
			-- (issue 3708) the Decor Crate's odds, also when every piece is built and an open pays coins
			pool = if kind == TownStallRules.DECOR_CRATE and not one
				then DecorCrateRules.stallOdds(pool or {}, held)
				else nil,
			corner = if kind == TownStallRules.DECOR_CRATE
					and not one
					and pool
					and #pool > 0
				then `ShopBuild{pool[#pool]}`
				else nil,
			-- (stallTrim) the trimmed card's short line, its "% off!" and the odds behind its Odds button
			short = if not trim
				then nil
				elseif one then "Random look or decor"
				else TownStallRules.short(offer, big),
			off = if trim and not item.free then TownStallRules.offText(offer, bigShop) else nil,
			odds = if trim then oddsOf(item, held) else nil,
		})
	end
	UI.setStall({
		next = nextLine(),
		tiles = tiles,
		grid = stock.stock == true,
		trim = trim,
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
	prompt.ObjectText = "Market"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = TownStallRules.REACH - 6 -- inside the server's reach
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		TownStallController.open()
	end)
end

-- The stall card, drawn fresh: the hand prompt's tap and the walk-up ring (WalkUpController).
function TownStallController.open()
	if on() then
		show()
		UI.open(TownStallRules.WINDOW)
	end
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
	if on() and #stock.items > 0 and not LiveFlags.isOn(WalkUpRules.FLAG) and not stock.stock then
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
	Players.LocalPlayer:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		if UI.isOpen(TownStallRules.WINDOW) then
			show()
		end
	end)
	task.spawn(function()
		while true do
			look()
			task.wait(LOOK_SECONDS)
		end
	end)
	-- (stallStock) the countdown on the open card, once a second; nothing runs while the card is shut
	task.spawn(function()
		while true do
			task.wait(1)
			if stock.stock and UI.isOpen(TownStallRules.WINDOW) then
				UI.setStallNext(nextLine())
			end
		end
	end)
end

return TownStallController
