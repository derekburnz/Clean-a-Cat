--!strict
-- ExpeditionDeskController: the red "!" over the Expedition check-in (issue 3573, switch expeditionDesk; Derek
-- 2026-12-19: "red exclamation mark if they are ready to be claimed or slots open to be used"). It keeps its own copy
-- of the server's Expeditions state and the player's pets (the same events ExpeditionController reads) and, once a
-- second, hangs or takes down the one "!" (UI/ReadyBang, on the desk's BangAnchor) by ExpeditionDeskRules.markShown:
-- a crew is back, or a slot is free and a pet can go. Shown inside the spa too: the hotel is the player's own, and
-- the mark is the only sign that the desk has something waiting. Client only; it fires nothing.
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

local ReadyBang = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("ReadyBang"))

local ExpeditionDeskController = {}

local player = Players.LocalPlayer
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local marked: Model? = nil -- the desk the "!" hangs on now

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
		then
			table.insert(out, {
				id = entry.id,
				kind = entry.kind,
				star = if type(entry.star) == "number" then entry.star else 1,
				slot = if type(entry.slot) == "string" then entry.slot else nil,
			})
		end
	end
	return out
end

-- The check-in's model on the player's own plot, or nil.
local function deskModel(): Model?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	local hotel = if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
	local holder = if hotel then hotel:FindFirstChild(ExpeditionDeskRules.MODEL_NAME) else nil
	local desk = if holder then holder:FindFirstChild("Desk") else nil
	if desk and desk:IsA("Model") and desk:FindFirstChild("BangAnchor", true) then
		return desk :: Model
	end
	return nil
end

local function refresh()
	local desk = if ExpeditionDeskRules.on(LiveFlags.isOn) then deskModel() else nil
	local want = desk ~= nil and ExpeditionDeskRules.markShown(view, pets, os.time() + skew)
	if marked and marked ~= desk then
		ReadyBang.set(marked, false)
	end
	if desk then
		ReadyBang.set(desk, want)
	end
	marked = desk
end

-- (expeditionRing, issue 3720) the check-in on the player's own plot, for WalkUpController's ring; nil while the switch
-- is off or the desk is not standing
function ExpeditionDeskController.desk(): Model?
	return if ExpeditionDeskRules.on(LiveFlags.isOn) then deskModel() else nil
end

function ExpeditionDeskController.Init(_controllers: { [string]: any }) end

function ExpeditionDeskController.Start()
	Remotes.event(ExpeditionRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		view = ExpeditionViewRules.clean(raw)
		if view.now > 0 then
			skew = view.now - os.time()
		end
		refresh()
	end)
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		pets = cleanPets(raw)
		refresh()
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			refresh()
		end
	end)
end

return ExpeditionDeskController
