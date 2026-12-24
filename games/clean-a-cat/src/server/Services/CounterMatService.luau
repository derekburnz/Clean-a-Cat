--!strict
-- CounterMatService: (switch emptyMatHide, issue 3131; CounterRules has the rule and Derek's words) a counter place's
-- cream mat shows only while a cat sits at that place. While the switch is on, a short loop reads each player's line
-- (FigureService.seatedPlaces) and sets each mat part of their plot to Transparency 1 while its place is empty, and
-- back to the part's own when a cat is set down there. On the server, so every device sees the same counter. The
-- part's own Transparency is kept on it (CounterRules.MAT_OWN_ATTRIBUTE) and put back when the switch goes off, the
-- counter line goes off or the player leaves. It never moves or tints a mat (counterGrow and counterCards do that):
-- no remote, nothing saved. Off: no loop runs and no mat is touched.
-- (switch matStay, issue 4192; Derek 2026-12-23) While matStay is on the mats stay: the loop ends as if emptyMatHide
-- were off and every mat goes back to its own Transparency, so each place the counter has always shows its mat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local FigureService = require(script.Parent:WaitForChild("FigureService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local TICK = 0.25 -- seconds between looks at the lines: a set-down shows its mat within this
local RESCAN = 3 -- seconds before a plot's mats are looked up again (a place bought puts its mat back)

local CounterMatService = {}

type Mat = { part: BasePart, place: number }

-- By plot slot: every mat part found there, also one counterGrow has put away for now (so it is shown again on a
-- restore); a destroyed part drops out on the next scan.
local mats: { [number]: { Mat }? } = {}
local scannedAt: { [number]: number } = {}
local slots: { [Player]: number? } = {} -- the slot each player's mats were last set on
local running = false

local function on(): boolean
	return CounterRules.matsHide(
		LiveFlags.isOn(CounterRules.EMPTY_MAT_FLAG),
		LiveFlags.isOn(CounterRules.MAT_STAY_FLAG)
	)
end

local function show(part: BasePart)
	local own = part:GetAttribute(CounterRules.MAT_OWN_ATTRIBUTE)
	if type(own) == "number" then
		part.Transparency = own
		part:SetAttribute(CounterRules.MAT_OWN_ATTRIBUTE, nil)
	end
end

local function hide(part: BasePart)
	if part:GetAttribute(CounterRules.MAT_OWN_ATTRIBUTE) == nil then
		part:SetAttribute(CounterRules.MAT_OWN_ATTRIBUTE, part.Transparency)
	end
	if part.Transparency ~= 1 then
		part.Transparency = 1
	end
end

local function scan(slot: number): { Mat }
	local list: { Mat } = {}
	local known: { [BasePart]: boolean } = {}
	local before: { Mat } = mats[slot] or {}
	for _, mat in before do
		if mat.part.Parent ~= nil then
			table.insert(list, mat)
			known[mat.part] = true
		end
	end
	local plot = SpaLayout.plotModel(slot)
	if plot then
		for _, descendant in plot:GetDescendants() do
			if descendant:IsA("BasePart") then
				local part = descendant :: BasePart
				local place = CounterRules.matPlace(part.Name)
				if place and not known[part] then
					local mat: Mat = { part = part, place = place }
					table.insert(list, mat)
					known[part] = true
				end
			end
		end
	end
	mats[slot] = list
	scannedAt[slot] = os.clock()
	return list
end

-- Every mat of plot `slot` back to its own Transparency.
local function restore(slot: number)
	local list: { Mat } = mats[slot] or {}
	for _, mat in list do
		show(mat.part)
	end
	mats[slot] = nil
	scannedAt[slot] = nil
end

local function restoreAll()
	for slot in mats do
		restore(slot)
	end
	table.clear(slots)
end

local function apply(player: Player)
	local slot = SpaLayout.slotOf(player)
	local last = slots[player]
	if last and last ~= slot then
		restore(last)
	end
	slots[player] = slot
	if slot == nil then
		return
	end
	local seated = FigureService.seatedPlaces(player)
	local list = mats[slot]
	if list == nil or os.clock() - (scannedAt[slot] or 0) >= RESCAN then
		list = scan(slot)
	end
	for _, mat in list :: { Mat } do
		if seated == nil or seated[mat.place] == true then
			show(mat.part)
		else
			hide(mat.part)
		end
	end
end

local function loop()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while on() do
			for _, player in Players:GetPlayers() do
				apply(player)
			end
			task.wait(TICK)
		end
		running = false
		restoreAll()
	end)
end

function CounterMatService.Init(_services: { [string]: any }) end

function CounterMatService.Start()
	for _, key in { CounterRules.EMPTY_MAT_FLAG, CounterRules.MAT_STAY_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. key)
			:Connect(function()
				if on() then
					loop()
				end -- off, or matStay on: the loop ends on its next turn and puts every mat back
			end)
	end
	-- the plot drawn again (a Counter step built, the switches, a new plot): look its mats up on the next turn
	StationService.onDrawn(function(player: Player, _folder: Folder)
		local slot = SpaLayout.slotOf(player)
		if slot then
			scannedAt[slot] = nil
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = slots[player]
		slots[player] = nil
		if slot then
			restore(slot) -- the next owner starts with every mat
		end
	end)
	if on() then
		loop()
	end
end

return CounterMatService
