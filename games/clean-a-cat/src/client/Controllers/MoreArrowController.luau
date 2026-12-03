--!strict
-- Switch moreArrow (issue 1593): feeds the side menu's arrow its red "!".
--   * the first-time "!": until the save holds BubbleRules' "moreTray" mark (the player opened the tray once); the
--     first open tells the server (ReportBubbleSeen "moreTray"), which keeps it in the save like a shown bubble
--   * a red "!" on Check in while a day waits (CheckinReady) and on the Cat Index while a milestone is reached and not
--     claimed; HUD/SideButtons lights the arrow while any tray button holds one, and shows it on that button inside
-- Nothing opens by itself. With the switch off every "!" this sets is off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local MoreArrowController = {}

local FLAG = "moreArrow"
local MARK = "moreTray"

local index: any = nil
local reported = false

local function on(): boolean
	return LiveFlags.isOn(FLAG)
end

local function first(): boolean
	local seen = BubbleRules.unpack(Players.LocalPlayer:GetAttribute(BubbleRules.ATTRIBUTE))
	-- nil while the save has not loaded: no "!" until it is known
	return seen ~= nil and not seen[MARK] and not reported
end

local function milestoneReady(): boolean
	if index == nil or not LiveFlags.isOn(IndexMilestones.FLAG) then
		return false
	end
	local entries: { [string]: IndexRules.Entry } = index.entries or {}
	local claims: { [string]: boolean } = index.claims or {}
	local crate = CrateRules.goodName(LiveFlags.isOn)
	for _, row in IndexMilestones.rows(entries, claims, CatRules.roster(), crate) do
		if row.reached and not row.claimed then
			return true
		end
	end
	return false
end

local function refresh()
	local isOn = on()
	UI.setMoreFirst(isOn and first())
	local day = Players.LocalPlayer:GetAttribute(CheckinRules.READY_ATTRIBUTE)
	UI.setSideAlert("Checkin", isOn and type(day) == "number")
	UI.setSideAlert("CatIndex", isOn and milestoneReady())
end

function MoreArrowController.Init(controllers: { [string]: any })
	index = controllers.IndexController
end

function MoreArrowController.Start()
	UI.onMoreOpened(function()
		if on() and not reported then
			reported = true
			Remotes.event("ReportBubbleSeen"):FireServer(MARK)
			refresh()
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(BubbleRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.READY_ATTRIBUTE):Connect(refresh)
	for _, flag in { FLAG, IndexMilestones.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	if index then
		index.changed:Connect(refresh)
	end
	refresh()
end

return MoreArrowController
