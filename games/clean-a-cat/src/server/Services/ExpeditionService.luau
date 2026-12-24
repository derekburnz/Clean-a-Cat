--!strict
-- ExpeditionService: pet expeditions at the Cat Hotel's Expedition Desk (ExpeditionRules, issues 3414 to 3417), behind
-- hotelExpeditions with catHotel and expansionDoor. A crew of 1 to 4 spare pets goes out for the expedition's time of
-- server time, online or away; at collect the server rolls success and the bonus reward and pays once.
--
--   StartExpedition(key, petIds)  1 a second; switches on, save loaded, hotel open, within ExpeditionRules.SERVER_REACH
--                                 of the hotel's desk spot, the expedition unlocked, a crew slot free, 1 to 4 whole,
--                                 distinct pet ids that are all spare (no slot, not away) and hold the required rarity.
--   CollectExpedition(slot)       1 a second; the same checks of place; `slot` 1 or 2, its time up. The crew leaves
--                                 the save before anything is paid, so it pays once.
-- The client is told the state with the event Expeditions after every change, and the result with ExpeditionPaid.
-- A placeholder Expedition Desk (a counter, a sign and a cat guide) stands at the desk spot until the model issue's
-- assets land. With expeditionDesk on (issue 3573) a hotel with a SpotExpeditionDesk (the wing and the playroom) gets
-- the full size check-in there instead, its sign worded "Expeditions". No Robux anywhere.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local ExpeditionService = {}

local DESK_NAME = "ExpeditionDesk"
local DESK_ASSET = "CleanACat_Prop_ExpeditionDesk"
local HAT_ASSET = "CleanACat_Prop_ExplorerHat"
local DESK_SCALE = 1.6 -- the model is built small; the spa counters are chunkier
local GUIDE_KIND = "Marble" -- the guide cat's look until the model issue's guide lands
local random = Random.new()

local function on(): boolean
	return ExpeditionRules.on(LiveFlags.isOn)
end

local function isOpen(save: any): boolean
	return HotelRules.open(save.stations, save.expansionUnlocked == true)
end

-- The save's state, read through a check and kept on the save. (issue 4257) The sure crew's mark is the save's top
-- level `expeditionSure`, which a server one build older leaves alone: it is put back on its crew here.
local function stateOf(save: any): ExpeditionRules.State
	local state = ExpeditionRules.clean(save.expeditions)
	save.expeditions = state
	save.expeditionSure = ExpeditionRules.readSure(state, save.expeditionSure)
	return state
end

local function near(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") or SpaLayout.slotOf(player) == nil then
		return false
	end
	local spot = SpaLayout.spot(ExpansionRules.SPOT, player)
	return ((root :: BasePart).Position - spot.Position).Magnitude <= ExpeditionRules.SERVER_REACH
end

local function send(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local open = on() and isOpen(save)
	local state = stateOf(save)
	-- (issue 3572) the bow a "new bow" roll gives now, so the window names it (nil: a Bubble Crate instead)
	local bows = if type(save.bows) == "table" then save.bows else {}
	local nextBow = if LiveFlags.isOn(BowRules.FLAG)
		then HotelRules.nextBow(BowRules.TIERS, bows)
		else nil
	NetService.fire(player, ExpeditionRules.STATE_EVENT, {
		open = open,
		wins = if open then state.wins else {},
		crews = if open then state.crews else {},
		now = os.time(),
		nextBow = if open then nextBow else nil,
	})
end

local function otherAway(save: any): { [number]: boolean }
	local hotel = save.hotel
	return HotelRules.away(
		HotelRules.cleanStays(if type(hotel) == "table" then hotel.stays else nil)
	)
end

local function onStart(player: Player, rawKey: unknown, rawIds: unknown)
	if not on() then
		return
	end
	local key = Guard.text(rawKey, 16)
	local expedition = if key then ExpeditionRules.get(key) else nil
	local save = DataService.get(player)
	if expedition == nil or type(rawIds) ~= "table" or save == nil then
		return
	end
	if not isOpen(save) or not near(player) then
		return
	end
	local raw = rawIds :: { any }
	local ids: { number } = {}
	for index = 1, ExpeditionRules.MAX_CREW + 1 do
		local value = raw[index]
		if value == nil then
			break
		end
		local id = Guard.int(value, 1, ExpeditionRules.MAX_PET_ID)
		if id == nil or index > ExpeditionRules.MAX_CREW then
			return
		end
		table.insert(ids, id)
	end
	local state = stateOf(save)
	local ok, reason, crew =
		ExpeditionRules.canStart(state, expedition, ids, save.pets, otherAway(save))
	local slot = ExpeditionRules.freeSlot(state)
	if not ok or crew == nil or slot == nil then
		NetService.notice(player, reason or "Can't send that crew", "warning")
		return
	end
	local now = os.time()
	-- (firstSure, issue 4234) the first expedition cannot miss: decided here
	local sure =
		ExpeditionRules.sureNext(state, expedition, LiveFlags.isOn(ExpeditionRules.SURE_FLAG))
	state.crews[slot] = {
		key = expedition.key,
		pets = ids,
		startAt = now,
		endsAt = now + expedition.minutes * 60,
		sure = if sure then true else nil,
	}
	if sure then
		-- (issue 4257) the mark that counts, at the top level: an older server's clean cannot drop it
		save.expeditionSure = { slot = slot, startAt = now }
	end
	PetService.show(player) -- the pets are away: out of the garden
	send(player)
	Telemetry.event(player, "hotel_booked", expedition.minutes, { expedition.key, "expedition" })
end

-- The bonus reward `reward`: the words for the result screen. Falls back to nothing when a switch it needs is off.
local function give(player: Player, save: any, reward: string): (string, string)
	if reward == "bow" then
		-- (issue 3572) every bow owned, or bows off: a Bubble Crate, never nothing
		local bows = if type(save.bows) == "table" then save.bows else {}
		local tier = HotelRules.nextBow(BowRules.TIERS, bows)
		reward = ExpeditionRules.bowOrCrate(tier, LiveFlags.isOn(BowRules.FLAG))
	end
	if reward == "supply" then
		local item = SupplyRules.ITEMS[random:NextInteger(1, #SupplyRules.ITEMS)]
		local added, paid = SupplyService.give(player, item, HotelRules.SUPPLY_USES)
		local text = SupplyRules.rewardText(item, added, paid)
		if text then
			Telemetry.event(player, "supply_earned", added, { item, "expedition" })
			return "supply", text
		end
	elseif reward == "bow" and LiveFlags.isOn(BowRules.FLAG) then
		local tier = HotelRules.nextBow(BowRules.TIERS, save.bows)
		if tier then
			save.bows[tier] = true
			save.bow = BowRules.best(save.bows)
			player:SetAttribute(BowRules.ATTRIBUTE, save.bow)
			return "bow", `a {BowRules.TIER[tier].name} bow`
		end
	elseif (reward == "crate" or reward == "goodCrate") and LiveFlags.isOn(CrateRules.FLAG) then
		local kind = if reward == "crate" then "normal" else CrateRules.ROYAL_KIND
		if PetService.give(player, kind, 1) then
			Telemetry.event(player, "crate_earned", 1, { "expedition" })
			return reward, if reward == "crate" then "a Bubble Crate" else "a Royal Crate"
		end
	end
	return "none", "no extra this time"
end

local function onCollect(player: Player, rawSlot: unknown)
	if not on() then
		return
	end
	local slotNumber = Guard.int(rawSlot, 1, ExpeditionRules.SLOTS)
	local save = DataService.get(player)
	if slotNumber == nil or save == nil or not isOpen(save) or not near(player) then
		return
	end
	local slot = tostring(slotNumber)
	local state = stateOf(save)
	local crew = state.crews[slot]
	local expedition = if crew then ExpeditionRules.get(crew.key) else nil
	if crew == nil or expedition == nil or os.time() < crew.endsAt then
		return
	end
	-- the crew leaves the save before anything is paid, so a run pays once
	state.crews[slot] = nil
	if crew.sure == true then
		save.expeditionSure = nil -- (issue 4257) the sure crew is home: its mark goes with it
	end
	local pets: { CrateRules.Pet } = {}
	for _, own in save.pets do
		if table.find(crew.pets, own.id) then
			table.insert(pets, own)
		end
	end
	local chance = ExpeditionRules.chance(expedition, pets)
	-- (firstSure) a crew that left marked sure was shown 100: it wins, whatever the switch says now
	local success = crew.sure == true or ExpeditionRules.succeeds(chance, random:NextNumber())
	local coins = ExpeditionRules.pay(expedition, success)
	local reward, words = "none", if success then "no extra this time" else "Not this time"
	if success then
		state.wins[expedition.key] = (state.wins[expedition.key] or 0) + 1
		reward, words =
			give(player, save, ExpeditionRules.rollReward(expedition, random:NextNumber()))
	end
	save.coins += coins
	WalletService.show(player)
	PetService.show(player) -- the pets are home
	NetService.fire(
		player,
		ExpeditionRules.PAID_EVENT,
		slotNumber,
		expedition.key,
		success,
		coins,
		reward,
		words,
		crew.pets
	)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "expedition")
	Telemetry.event(
		player,
		"hotel_collected",
		expedition.minutes,
		{ expedition.key, if success then reward else "missed" }
	)
	send(player)
end

-- (expeditionDesk) The check-in's sign word on its board's face, in the hotel's sign look.
local function signWord(face: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignWord"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.3
	gui.Parent = face
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, 0.84)
	label.Position = UDim2.fromScale(0.04, 0.08)
	label.BackgroundTransparency = 1
	label.Text = ExpeditionDeskRules.SIGN_WORD
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(120, 60, 70)
	label.Parent = gui
end

-- The placeholder desk at the hotel's desk spot: a counter, a sign and a cat guide, anchored, no scripts.
local function drawDesk(player: Player, hotel: Model)
	local old = hotel:FindFirstChild(DESK_NAME)
	if old then
		old:Destroy()
	end
	local save = DataService.get(player)
	if save == nil or not on() or not isOpen(save) then
		return
	end
	local spot = hotel:FindFirstChild(HotelRules.DESK_SPOT, true)
	if spot == nil or not spot:IsA("Attachment") then
		return
	end
	local at = (spot :: Attachment).WorldCFrame
	local desk = Instance.new("Model")
	desk.Name = DESK_NAME
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local deskAsset = if assets then assets:FindFirstChild(DESK_ASSET) else nil
	local guideAt = at * CFrame.new(0, 2.4, 1.6)
	local adventurer: Instance? = nil -- (expeditionGuide, issue 3909) the check-in's own cat, already in its kit
	-- (expeditionDesk, issue 3573) the check-in at its own lobby spot, at full size
	local checkSpot = if ExpeditionDeskRules.on(LiveFlags.isOn)
		then hotel:FindFirstChild(ExpeditionDeskRules.SPOT, true)
		else nil
	local checkAsset = if checkSpot and assets
		then assets:FindFirstChild(ExpeditionDeskRules.ASSET)
		else nil
	if checkSpot and checkSpot:IsA("Attachment") and checkAsset and checkAsset:IsA("Model") then
		local model = (checkAsset :: Model):Clone() :: Model
		model.Name = "Desk"
		model:PivotTo((checkSpot :: Attachment).WorldCFrame)
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				(piece :: BasePart).Anchored = true
				if
					string.sub(piece.Name, -#ExpeditionDeskRules.SIGN_ENDING)
					== ExpeditionDeskRules.SIGN_ENDING
				then
					signWord(piece :: BasePart)
				end
			end
		end
		model.Parent = desk
		if assets and ExpeditionDeskRules.guideOn(LiveFlags.isOn) then
			adventurer = assets:FindFirstChild(ExpeditionDeskRules.GUIDE_ASSET)
		end
		local guideSpot = model:FindFirstChild("GuideSpot", true)
		if guideSpot and guideSpot:IsA("Attachment") then
			guideAt = (guideSpot :: Attachment).WorldCFrame
		end
	elseif deskAsset and deskAsset:IsA("Model") then
		-- The real desk (model issue 3416): its guide spot says where the cat stands.
		local model = (deskAsset :: Model):Clone() :: Model
		model.Name = "Desk"
		model:ScaleTo(DESK_SCALE)
		model:PivotTo(at * CFrame.new(0, 0, 1.6))
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				(piece :: BasePart).Anchored = true
			end
		end
		model.Parent = desk
		local guideSpot = model:FindFirstChild("GuideSpot", true)
		if guideSpot and guideSpot:IsA("Attachment") then
			guideAt = (guideSpot :: Attachment).WorldCFrame
		end
	else
		local counter = Instance.new("Part")
		counter.Name = "PH_ExpeditionCounter"
		counter.Size = Vector3.new(5, 2.4, 1.6)
		counter.Color = Color3.fromRGB(255, 214, 224)
		counter.Material = Enum.Material.SmoothPlastic
		counter.Anchored = true
		counter.CFrame = at * CFrame.new(0, 1.2, 1.6)
		counter.Parent = desk
		local sign = Instance.new("Part")
		sign.Name = "PH_ExpeditionSign"
		sign.Size = Vector3.new(4.4, 1.4, 0.3)
		sign.Color = Color3.fromRGB(255, 250, 240)
		sign.Material = Enum.Material.SmoothPlastic
		sign.Anchored = true
		sign.CanCollide = false
		sign.CFrame = at * CFrame.new(0, 4.2, 2.2)
		sign.Parent = desk
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "Expeditions"
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(120, 60, 70)
		label.Parent = gui
	end
	local base: Instance? = adventurer
		or if assets then assets:FindFirstChild(`CleanACat_Cat_{GUIDE_KIND}`) else nil
	if base and base:IsA("Model") then
		local guide = (base :: Model):Clone() :: Model
		guide.Name = "ExpeditionGuide"
		for _, piece in guide:GetDescendants() do
			if piece:IsA("Script") or piece:IsA("LocalScript") then
				piece:Destroy()
			elseif piece:IsA("BasePart") then
				local part = piece :: BasePart
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
			end
		end
		guide:PivotTo(guideAt)
		local hatSlot = guide:FindFirstChild("HatSlot", true)
		local hatAsset = if assets then assets:FindFirstChild(HAT_ASSET) else nil
		if hatSlot and hatSlot:IsA("Attachment") and hatAsset and hatAsset:IsA("Model") then
			local hat = (hatAsset :: Model):Clone() :: Model
			hat.Name = "ExplorerHat"
			local mark = hat:FindFirstChild("HatSlot", true)
			if mark and mark:IsA("Attachment") then
				local offset = (mark :: Attachment).WorldCFrame:Inverse() * hat:GetPivot()
				hat:PivotTo((hatSlot :: Attachment).WorldCFrame * offset)
				for _, piece in hat:GetDescendants() do
					if piece:IsA("BasePart") then
						local part = piece :: BasePart
						part.Anchored = true
						part.CanCollide = false
						part.CanTouch = false
					end
				end
				hat.Parent = guide
			else
				hat:Destroy()
			end
		end
		guide.Parent = desk
	end
	desk.Parent = hotel
end

function ExpeditionService.Init(_services: { [string]: any }) end

function ExpeditionService.Start()
	NetService.on(ExpeditionRules.START_REMOTE, { perSecond = 1, burst = 2 }, onStart)
	NetService.on(ExpeditionRules.COLLECT_REMOTE, { perSecond = 1, burst = 2 }, onCollect)
	StationService.onDrawn(function(player: Player, folder: Folder)
		local hotel = folder:FindFirstChild(HotelRules.AREA_NAME)
		if hotel and hotel:IsA("Model") then
			drawDesk(player, hotel :: Model)
		end
		send(player)
	end)
	DataService.onLoaded:Connect(send)
	PetService.onShow(send) -- a pet got, fused or placed: the picker's spare list changes
	for _, flag in
		{
			ExpeditionRules.FLAG,
			HotelRules.FLAG,
			ExpansionRules.FLAG,
			ExpeditionDeskRules.FLAG,
			ExpeditionDeskRules.GUIDE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					StationService.refresh(player)
					send(player)
				end
			end)
	end
end

return ExpeditionService
