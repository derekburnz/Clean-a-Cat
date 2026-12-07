--!strict
-- LeaveLinesController: feeds UI/LeaveLines (issue 726, switch leaveLines). While Roblox's menu is open
-- (GuiService.MenuIsOpen: the escape menu and its "leave the game?" screen) it shows LeaveLineRules' two lines, each
-- built from what is true for this player right now: a helper hired and the tip jar on, and the check in card's
-- days. Client only; it asks the server nothing.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local JarRules = require(Shared:WaitForChild("JarRules"))
local LeaveLineRules = require(Shared:WaitForChild("LeaveLineRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local LeaveLinesController = {}

local player = Players.LocalPlayer
-- (leaveScreen, issue 1569) the coins this visit added (each rise of the coin count; a buy earns nothing) and the
-- built items, for the jar's hours
local visit = 0
local lastCoins: number? = nil
local built: { [string]: boolean } = {}

local function number(raw: unknown): number?
	return if type(raw) == "number" and raw == raw then raw else nil
end

local function refresh()
	local helpers = false
	for _, id in WorkerRules.IDS do
		helpers = helpers or player:GetAttribute(`WorkerLevel_{id}`) ~= nil
	end
	local state: LeaveLineRules.State = {
		helpers = helpers,
		jar = LiveFlags.isOn(JarRules.FLAG) and LiveFlags.isOn(WorkerRules.FLAG),
		checkin = LiveFlags.isOn(CheckinRules.FLAG),
		ready = number(player:GetAttribute(CheckinRules.READY_ATTRIBUTE)),
		days = number(player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)) or 0,
		plus = CheckinRules.plusOn(LiveFlags.isOn),
		best = LiveFlags.isOn(CheckinRules.BEST_FLAG),
		week = number(player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)),
	}
	UI.setLeaveLines(LeaveLineRules.top(state), LeaveLineRules.bottom(state))
	local workers = 0
	for _, id in WorkerRules.IDS do
		if player:GetAttribute(`WorkerLevel_{id}`) ~= nil then
			workers += 1
		end
	end
	local hours, times = BuildRules.jar(built, LiveFlags.isOn)
	UI.setLeaveScreen(
		LiveFlags.isOn(LeaveLineRules.SCREEN_FLAG),
		LeaveLineRules.visitText(visit),
		LeaveLineRules.awayText(workers, hours, times, state.jar)
	)
	UI.showLeaveLines(LiveFlags.isOn(LeaveLineRules.FLAG) and GuiService.MenuIsOpen)
end

function LeaveLinesController.Init(_controllers: { [string]: any }) end

function LeaveLinesController.Start()
	lastCoins = number(player:GetAttribute(Wallet.ATTRIBUTE))
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		local now = number(player:GetAttribute(Wallet.ATTRIBUTE))
		local before = lastCoins
		if now ~= nil and before ~= nil then
			visit += LeaveLineRules.earned(before, now)
		end
		lastCoins = now
	end)
	Remotes.event("Builds").OnClientEvent:Connect(function(_rawBuilds: unknown, rawBuilt: unknown)
		table.clear(built)
		if type(rawBuilt) == "table" then
			for _, id in rawBuilt :: { unknown } do
				if type(id) == "string" and BuildRules.ITEMS[id] then
					built[id] = true
				end
			end
		end
	end)
	GuiService.MenuOpened:Connect(refresh)
	GuiService.MenuClosed:Connect(refresh)
	for _, id in WorkerRules.IDS do
		player:GetAttributeChangedSignal(`WorkerLevel_{id}`):Connect(refresh)
	end
	player:GetAttributeChangedSignal(CheckinRules.READY_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.DAYS_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.WEEK_ATTRIBUTE):Connect(refresh)
	for _, flag in
		{
			LeaveLineRules.FLAG,
			JarRules.FLAG,
			WorkerRules.FLAG,
			CheckinRules.FLAG,
			CheckinRules.PLUS_FLAG,
			CheckinRules.BEST_FLAG,
			LeaveLineRules.SCREEN_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return LeaveLinesController
