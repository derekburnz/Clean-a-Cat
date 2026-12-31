--!strict
-- HelpersController: the Helpers window (UI/HelpersWindow, issue 526 item 3), behind the switch helpersWindow with
-- workers. It draws one row per helper from the server's Player attributes WorkerLevel_<id>, WorkerMode_<id> and,
-- with staffRename on, StaffName_<id> (HelperViewRules.rows), and asks the server: Takes sends
-- RequestWorkerMode(id, the next mode), Level up RequestWorkerLevel(id). The server checks the helper is hired, the
-- level and the coins, and says why when it refuses; the row changes only when its attributes come back. Hiring
-- stays at the helper's pad. Rename opens the Rename card through StaffNameController.
-- (switch levelSnappy, issue 4012) A Level up the player can pay shows on the row at the tap (HelperViewRules
-- .applyPending) and goes back if the server's level has not followed in PENDING_SECONDS; changes that come in the same
-- moment (the coins, then the level) make one refresh.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local StaffNameRules = require(Shared:WaitForChild("StaffNameRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local HelpersController = {}

local player = Players.LocalPlayer

local shown: { HelperViewRules.Row } = {} -- the rows drawn last
local pending: { [string]: number } = {} -- (levelSnappy) helper id -> the level asked for, until the server has it
local pendingCost = 0 -- (levelSnappy) the coins those levels cost, not taken by the server yet
local taps = 0 -- (levelSnappy) counts the taps shown, so an old tap's give up never ends a newer one
local tapOf: { [string]: number } = {}
local queued = false -- (levelSnappy) a refresh is on its way
local shortKey = "" -- (helperShort) which rows were short when drawn: a coin change redraws only when this moves

-- (helperShort, issue 3003) the player's coins, as the server mirrors them
local function coins(): number
	local raw = player:GetAttribute(Wallet.ATTRIBUTE)
	return if type(raw) == "number" then raw else 0
end

local function keyOf(rows: { HelperViewRules.Row }): string
	local parts: { string } = {}
	for _, row in rows do
		table.insert(parts, if row.short then row.id else "")
	end
	return table.concat(parts, ",")
end

-- the drawn row for `id`, or nil
local function rowOf(id: string): HelperViewRules.Row?
	for _, row in shown do
		if row.id == id then
			return row
		end
	end
	return nil
end

-- (helperShort) true when the tap on `id`'s button was short of coins: the missing coins are said here, nothing is sent
local function saidShort(id: string): boolean
	if not LiveFlags.isOn(HelperViewRules.SHORT_FLAG) then
		return false
	end
	local row = rowOf(id)
	local text: string? = if row then HelperViewRules.shortText(row) else nil
	if text == nil then
		return false
	end
	UI.toast(text :: string, "warning", "Coins")
	return true
end

local function on(): boolean
	return LiveFlags.isOn(HelperViewRules.FLAG) and LiveFlags.isOn(WorkerRules.FLAG)
end

local function snappy(): boolean
	return LiveFlags.isOn(HelperViewRules.SNAPPY_FLAG)
end

local function attribute(name: string): unknown
	return player:GetAttribute(name)
end

local function hired(id: string): boolean
	return table.find(WorkerRules.IDS, id) ~= nil
		and attribute(HelperViewRules.LEVEL_PREFIX .. id) ~= nil
end

local function refresh()
	local renaming = LiveFlags.isOn(StaffNameRules.FLAG)
	local names: { [string]: string } = {}
	if renaming then
		for _, id in WorkerRules.IDS do
			local raw = attribute(StaffNameRules.NAME_PREFIX .. id)
			if type(raw) == "string" and raw ~= "" then
				names[id] = raw
			end
		end
	end
	-- Lou's row points to the Shop only while his card shows there: the shop is on and his real price is known
	local price = ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. "Lou")
	local shop = LiveFlags.isOn(Passes.FLAG) and type(price) == "number" and price > 0
	local rows = HelperViewRules.rows(attribute, names, LiveFlags.isOn)
	pendingCost = if snappy()
		then HelperViewRules.applyPending(rows, pending, LiveFlags.isOn)
		else 0
	if LiveFlags.isOn(HelperViewRules.SHORT_FLAG) then
		HelperViewRules.markShort(rows, coins() - pendingCost)
	end
	shown, shortKey = rows, keyOf(rows)
	UI.setHelpers(rows, renaming, shop)
end

-- A server value changed. With levelSnappy the refresh waits for the rest of what came with it: one level up brings
-- the coins and then the level, and between the two the row would count its price twice.
local function changed()
	if not snappy() then
		refresh()
		return
	end
	if queued then
		return
	end
	queued = true
	task.defer(function()
		queued = false
		refresh()
	end)
end

-- (levelSnappy) Shows helper `id` a level up now, when the coins the player has left can pay it.
local function showAhead(id: string)
	local row = rowOf(id)
	local level: number? = if row then row.level else nil
	local cost: number? = if row then row.nextCost else nil
	if level == nil or cost == nil or coins() - pendingCost < cost then
		return
	end
	taps += 1
	local tap = taps
	tapOf[id] = tap
	pending[id] = level + 1
	refresh()
	task.delay(HelperViewRules.PENDING_SECONDS, function()
		if tapOf[id] == tap and pending[id] ~= nil then
			pending[id] = nil
			refresh()
		end
	end)
end

-- (recapHireNow, issue 5168) "Hire Jo!" on the result card: the window's own hire, with `place` for the count. False
-- when it asked nothing (switched off, hired, too few coins).
function HelpersController.hire(id: string, place: string): boolean
	if not on() or hired(id) or saidShort(id) then
		return false
	end
	Remotes.event("RequestHireWorker"):FireServer(id, place)
	return true
end

function HelpersController.Init(_controllers: { [string]: any }) end

function HelpersController.Start()
	UI.onHelperMode(function(id: string)
		if on() and hired(id) then
			local mode =
				WorkerRules.nextMode(attribute(HelperViewRules.MODE_PREFIX .. id) :: string?)
			Remotes.event("RequestWorkerMode"):FireServer(id, mode)
		end
	end)
	UI.onHelperHire(function(id: string)
		-- the same remote as the hire pad; the server checks the coins and the switch (issue 1033)
		if on() and not hired(id) and not saidShort(id) then
			Remotes.event("RequestHireWorker"):FireServer(id)
		end
	end)
	UI.onHelperLevel(function(id: string)
		if on() and hired(id) and not saidShort(id) then
			Remotes.event("RequestWorkerLevel"):FireServer(id)
			if snappy() then
				showAhead(id)
			end
		end
	end)
	for _, id in WorkerRules.IDS do
		for _, prefix in
			{
				HelperViewRules.LEVEL_PREFIX,
				HelperViewRules.MODE_PREFIX,
				StaffNameRules.NAME_PREFIX,
			}
		do
			player:GetAttributeChangedSignal(prefix .. id):Connect(changed)
		end
	end
	-- WorkerRules.PRICE_FLAG: the rows show Jo's price (switch joPrice, issue 841)
	for _, flag in
		{
			HelperViewRules.FLAG,
			WorkerRules.FLAG,
			WorkerRules.PRICE_FLAG,
			StaffNameRules.FLAG,
			Passes.FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. "Lou"):Connect(refresh)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HelperViewRules.SHORT_FLAG)
		:Connect(refresh)
	-- (helperShort) coins come and go all the time: redraw only when a row turns short or affordable
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		if not LiveFlags.isOn(HelperViewRules.SHORT_FLAG) then
			return
		end
		if snappy() then
			changed() -- draws only a row that turns short or affordable
			return
		end
		local rows = HelperViewRules.markShort(table.clone(shown), coins())
		if keyOf(rows) ~= shortKey then
			refresh()
		end
	end)
	refresh()
end

return HelpersController
