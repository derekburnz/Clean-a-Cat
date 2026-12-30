--!strict
-- WaitingCatsController: feeds the recap card's waiting cats (UI/Recap, switch recapPick) and their pictures' preload
-- (UI/Preload) from the line the server sends (CustomerQueue) and the Cat Index stamps (IndexController). The "Who's
-- next?" window it once fed is gone (issue 5356): a waiting cat is picked with Take at the counter (CarryController).
-- A place is pickable only while the server would take the cat there: the queue pick switches on and a customer
-- already served (the Player attribute ChanceBoardLit), the same rule as the door prompts (QueuePickController).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local WaitingCatsController = {}

local PICK_FLAGS = { "queuePick", "scrubPrototype", "customers" } -- what the server needs to take a pick
local SERVED = "ChanceBoardLit" -- Player attribute SpaService sets once a customer has been served

local index: any = nil
local line: { string } = {}
local lineDirt: { [number]: number }? = nil -- each place's dirt level while dirtLevels is on (DirtRules)

local function pickOn(): boolean
	for _, name in PICK_FLAGS do
		if not LiveFlags.isOn(name) then
			return false
		end
	end
	return true
end

local function show()
	local player = Players.LocalPlayer
	local entries: { [string]: IndexRules.Entry } = if index then index.entries else {}
	local on = pickOn()
	local served = player:GetAttribute(SERVED) == true
	local pickable: { [number]: boolean } = {}
	local size = SpaRules.benchSize(
		player:GetAttribute(SpaRules.BENCH_ATTRIBUTE),
		SpaRules.benchOn(LiveFlags.isOn)
	)
	for place = 1, size do
		pickable[place] = QueueViewRules.canPick(place, on, served, size)
	end
	UI.setQueue(QueueViewRules.cards(line, entries, lineDirt), pickable)
end

function WaitingCatsController.Init(controllers: { [string]: any })
	index = controllers.IndexController
end

function WaitingCatsController.Start()
	Remotes.event("CustomerQueue").OnClientEvent
		:Connect(function(raw: unknown, _needs: unknown, rawDirt: unknown)
			line = QueueViewRules.clean(raw)
			-- the server sends the levels only while dirtLevels is on
			lineDirt = if rawDirt == nil then nil else QueueViewRules.cleanDirt(rawDirt)
			show()
		end)
	if index then
		index.changed:Connect(show)
	end
	for _, name in PICK_FLAGS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(show)
	end
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(SERVED):Connect(show)
	player:GetAttributeChangedSignal(SpaRules.BENCH_ATTRIBUTE):Connect(show)
	show()
end

return WaitingCatsController
