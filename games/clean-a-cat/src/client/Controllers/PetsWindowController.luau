--!strict
-- PetsWindowController: feeds the pets window (UI/PetsWindow, switch petsWindow, issue 526) from the server's Pets
-- list and the hired helpers (the WorkerLevel_<id> Player attributes), and sends what the player picks there:
-- RequestPlacePet(id, slot or nil), RequestFusePets(a, b, c) and RequestFuseAll(sig). The server checks every id and slot (PetService).
-- With the switch fuseCheer (issue 3886) it also hands the server's PetFused to the window, for its fuse moment.
-- Behind petsWindow and the pets' own switch pets.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local FuseCheerRules = require(Shared:WaitForChild("FuseCheerRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local PetsWindowController = {}

local pets: { CrateRules.Pet } = {}

local function on(): boolean
	return LiveFlags.isOn(CrateViewRules.PETS_FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

local function hired(): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, id in CrateViewRules.HELPERS do
		if Players.LocalPlayer:GetAttribute(`WorkerLevel_{id}`) ~= nil then
			out[id] = true
		end
	end
	return out
end

local SECOND_SLOT = Passes.ATTRIBUTE_PREFIX .. "SecondPetSlot"

-- The Second pet slot pass counts only with the passes switch on (PassService's own check).
local function second(): boolean
	return LiveFlags.isOn(Passes.FLAG) and Players.LocalPlayer:GetAttribute(SECOND_SLOT) == true
end

local function show()
	UI.setPets(pets, hired(), second())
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

function PetsWindowController.Init(_controllers: { [string]: any }) end

function PetsWindowController.Start()
	-- (equipBest, issue 1585) each move is one RequestPlacePet, which the server checks as ever; spaced inside its
	-- limit (2 a second, burst 4), so a long list still all lands. A newer tap replaces a list still going. The
	-- client keeps its own copy of that bucket across taps, so a quick second tap waits for room instead of firing
	-- into a spent burst and losing a move (Review-QA on 1627); a single place counts too.
	local bestRun = 0
	local room, roomAt = 4, 0
	local function refill()
		local now = os.clock()
		room = math.min(4, room + (now - roomAt) * 2)
		roomAt = now
	end
	local function takeRoom()
		refill()
		if room < 1 then
			task.wait((1 - room) / 2 + 0.05)
			refill()
		end
		room -= 1
	end
	UI.onPetPlace(function(id: number, slot: string?)
		if on() then
			refill()
			room -= 1
			Remotes.event("RequestPlacePet"):FireServer(id, slot)
		end
	end)
	UI.onPetEquipBest(function(moves: { { id: number, slot: string } })
		if not on() then
			return
		end
		if LiveFlags.isOn("equipBestBatch") and #moves <= 8 then
			-- (equipBestBatch, issue 3384) one call for every move, so the pets land together and the window redraws
			-- once from the server's list
			bestRun += 1
			Remotes.event("RequestEquipBest"):FireServer(moves)
			return
		end
		bestRun += 1
		local run = bestRun
		task.spawn(function()
			for _, move in moves do
				if run ~= bestRun then
					return
				end
				takeRoom()
				if run ~= bestRun then
					return
				end
				Remotes.event("RequestPlacePet"):FireServer(move.id, move.slot)
			end
		end)
	end)
	UI.onPetFuse(function(ids: { number })
		if on() and #ids == CrateRules.FUSE_COUNT then
			Remotes.event("RequestFusePets"):FireServer(ids[1], ids[2], ids[3])
		end
	end)
	-- (fuseAll, issue 3519) the sig of the plan the confirm showed; the server works the plan out again
	UI.onPetFuseAll(function(sig: string)
		if on() and LiveFlags.isOn("fuseAll") and #sig > 0 and #sig <= 4096 then
			Remotes.event("RequestFuseAll"):FireServer(sig)
		end
	end)
	for _, id in CrateViewRules.HELPERS do
		Players.LocalPlayer:GetAttributeChangedSignal(`WorkerLevel_{id}`):Connect(show)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(SECOND_SLOT):Connect(show)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Passes.FLAG)
		:Connect(show)
	-- the server sends the whole list once the save loads and again after each change
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		pets = cleanPets(raw)
		show()
	end)
	-- (fuseCheer, issue 3886) a fuse landed: the window shows the new pet (the list above follows it). Hooked at the
	-- start whatever the switch says, as it can turn on later; with it off the event is dropped here
	Remotes.event("PetFused").OnClientEvent:Connect(function(raw: unknown)
		if not (on() and LiveFlags.isOn(FuseCheerRules.FLAG)) then
			return
		end
		local told = cleanPets({ raw })[1]
		if
			told
			and CrateRules.rarityOf(told.kind) ~= nil
			and told.star >= 2
			and told.star <= CrateRules.MAX_STAR
		then
			UI.petFused({ id = told.id, kind = told.kind, star = told.star })
		end
	end)
	show()
end

return PetsWindowController
