--!strict
-- LeaveLinesController: feeds UI/LeaveLines (issue 726, switch leaveLines). While Roblox's menu is open
-- (GuiService.MenuIsOpen: the escape menu and its "leave the game?" screen) it shows LeaveLineRules' two lines, each
-- built from what is true for this player right now: the check in card's days (the top line, about the tip jar, went
-- with the jar in issue 2311). Client only; it asks the server nothing.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local LeaveLineRules = require(Shared:WaitForChild("LeaveLineRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local LeaveLinesController = {}

local player = Players.LocalPlayer
-- (leaveScreen, issue 1569) the coins this visit added (each rise of the coin count; a buy earns nothing)
local visit = 0
local lastCoins: number? = nil

local function number(raw: unknown): number?
	return if type(raw) == "number" and raw == raw then raw else nil
end

local function refresh()
	local state: LeaveLineRules.State = {
		checkin = LiveFlags.isOn(CheckinRules.FLAG),
		ready = number(player:GetAttribute(CheckinRules.READY_ATTRIBUTE)),
		days = number(player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)) or 0,
		plus = CheckinRules.plusOn(LiveFlags.isOn),
		best = LiveFlags.isOn(CheckinRules.BEST_FLAG),
		week = number(player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)),
	}
	UI.setLeaveLines(nil, LeaveLineRules.bottom(state))
	UI.setLeaveScreen(
		LiveFlags.isOn(LeaveLineRules.SCREEN_FLAG),
		LeaveLineRules.visitText(visit),
		nil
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
	GuiService.MenuOpened:Connect(refresh)
	GuiService.MenuClosed:Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.READY_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.DAYS_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.WEEK_ATTRIBUTE):Connect(refresh)
	for _, flag in
		{
			LeaveLineRules.FLAG,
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
