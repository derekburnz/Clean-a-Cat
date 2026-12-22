--!strict
-- ExpeditionController: the Expedition Desk on the player's own plot (issue 3417, switch hotelExpeditions; the server
-- is ExpeditionService, issue 3415). It keeps the server's state (the Expeditions event) and the player's pets (the
-- Pets event), puts one "Expeditions" prompt on the hotel's desk spot, and opens the window on a tap. (expeditionRing,
-- issue 3720) with that switch the desk's half ring opens it on walk-up instead (WalkUpController), and the prompt is off.
-- Start asks StartExpedition(key, petIds) and a back crew's tap asks CollectExpedition(slot); the server checks the
-- unlock, the pets, the rarity, the distance and the time, and pays. Nothing here decides anything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local ExpeditionController = {}

local PROMPT_REACH = 12 -- studs: the desk sits inside the hotel, well within ExpeditionRules.SERVER_REACH
local player = Players.LocalPlayer
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local prompt: ProximityPrompt? = nil

local function on(): boolean
	return ExpeditionRules.on(LiveFlags.isOn) and view.open
end

local function cleanPets(raw: unknown): { CrateRules.Pet }
	local out: { CrateRules.Pet } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		if
			type(entry) == "table"
			and type(entry.id) == "number"
			and type(entry.kind) == "string"
			and type(entry.star) == "number"
		then
			table.insert(out, {
				id = entry.id,
				kind = entry.kind,
				star = entry.star,
				slot = if type(entry.slot) == "string" then entry.slot else nil,
			})
		end
	end
	return out
end

local function hotelModel(): Instance?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	return if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
end

local function refreshPrompt()
	local hotel = if on() then hotelModel() else nil
	local spot = if hotel then hotel:FindFirstChild(HotelRules.DESK_SPOT, true) else nil
	-- (expeditionDesk, issue 3573) the check-in's own prompt spot, over its floor mat
	local desk = if hotel and ExpeditionDeskRules.on(LiveFlags.isOn)
		then hotel:FindFirstChild(ExpeditionDeskRules.MODEL_NAME)
		else nil
	local own = if desk then desk:FindFirstChild(ExpeditionDeskRules.PROMPT_SPOT, true) else nil
	if own and own:IsA("Attachment") then
		spot = own
	end
	local current = prompt
	if current and (spot == nil or current.Parent ~= spot) then
		current:Destroy()
		prompt = nil
	end
	if prompt == nil and spot then
		local made = Instance.new("ProximityPrompt")
		made.Name = ExpeditionDeskRules.PROMPT_NAME
		made.ActionText = ExpeditionViewRules.PROMPT
		made.ObjectText = "Expedition Desk"
		made.HoldDuration = 0
		made.MaxActivationDistance = PROMPT_REACH
		made.RequiresLineOfSight = false
		made.Parent = spot
		made.Triggered:Connect(function()
			UI.open(ExpeditionViewRules.WINDOW)
		end)
		prompt = made
	end
end

local function show()
	UI.setExpeditions(view, skew, pets)
	-- (issue 3861) the crews' pets are away in the Pets window too, as the server counts them (PetService.petsAway)
	UI.setPetsOut(
		if on() then ExpeditionRules.away({ wins = view.wins, crews = view.crews }) else {}
	)
end

-- (expeditionRing, issue 3720) whether the expeditions are open to this player now, for the desk's walk-up ring
function ExpeditionController.ready(): boolean
	return on()
end

function ExpeditionController.Init(_controllers: { [string]: any }) end

function ExpeditionController.Start()
	Remotes.event(ExpeditionRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		view = ExpeditionViewRules.clean(raw)
		if view.now > 0 then
			skew = view.now - os.time()
		end
		show()
		refreshPrompt()
	end)
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		pets = cleanPets(raw)
		show()
	end)
	Remotes.event(ExpeditionRules.PAID_EVENT).OnClientEvent:Connect(
		function(
			_slot: unknown,
			key: unknown,
			success: unknown,
			coins: unknown,
			reward: unknown,
			words: unknown,
			crewPets: unknown
		)
			if
				type(key) == "string"
				and type(success) == "boolean"
				and type(coins) == "number"
				and type(words) == "string"
			then
				-- (expeditionBoard, issue 3571) the reward's key and the crew, for the board's result card
				local ids: { number } = {}
				if type(crewPets) == "table" then
					for _, id in crewPets :: { any } do
						if type(id) == "number" and #ids < ExpeditionRules.MAX_CREW then
							table.insert(ids, id)
						end
					end
				end
				UI.showExpeditionResult(
					key,
					success,
					coins,
					words,
					if type(reward) == "string" then reward else nil,
					ids
				)
			end
		end
	)
	UI.onExpeditionStart(function(key: string, ids: { number })
		if on() then
			Remotes.event(ExpeditionRules.START_REMOTE):FireServer(key, ids)
		end
	end)
	UI.onExpeditionCollect(function(slot: number)
		if on() then
			Remotes.event(ExpeditionRules.COLLECT_REMOTE):FireServer(slot)
		end
	end)
	-- the plot's hotel is drawn again (a build, the street): its desk spot is a new one, found on a slow look
	for _, flag in { ExpeditionRules.FLAG, HotelRules.FLAG, ExpeditionDeskRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				show() -- (issue 3861) switched off, the crews' pets are home again in the Pets window at once
				refreshPrompt()
			end)
	end
	task.spawn(function()
		while true do
			task.wait(2)
			refreshPrompt()
		end
	end)
end

return ExpeditionController
