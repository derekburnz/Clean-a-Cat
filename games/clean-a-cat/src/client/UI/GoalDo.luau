--!strict
-- GoalDo (switch arrowGate, issue 4607): whether the current goal waits, so neither its yellow arrow nor the idle hand
-- points at it (GoalDoRules). It draws nothing: it reads what the windows and the player's attributes already know.
--
--   GoalDo.waits(id)         true while goal `id` cannot be done in its window; always false with the switch off
--   GoalDo.rowOpen(kind, id) whether a tap on that Build row builds or buys now (coins too)
--   GoalDo.use(index)        IndexController, for the Cat Index rewards (GuideController.Init)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local GoalDoRules = require(Shared:WaitForChild("GoalDoRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuildWindow = require(script.Parent:WaitForChild("BuildWindow"))
local PetsWindow = require(script.Parent:WaitForChild("PetsWindow"))

local GoalDo = {}

local index: any = nil

function GoalDo.use(controller: any)
	index = controller
end

-- The Build window's row; one it does not list once it has its rows (its line is at another step) is no row to build.
local function rowOf(kind: string, id: string): GoalDoRules.Row?
	local row = BuildWindow.rowOf(kind, id)
	if row == nil and BuildWindow.hasRows() then
		return { state = "unlisted" }
	end
	return row
end

local facts: GoalDoRules.Facts = {
	get = function(name: string): unknown
		return Players.LocalPlayer:GetAttribute(name)
	end,
	row = rowOf,
	pets = PetsWindow.held,
	away = PetsWindow.awayNow,
	indexReward = function(): boolean
		if index == nil or not LiveFlags.isOn(IndexMilestones.FLAG) then
			return false
		end
		local crate = CrateRules.goodName(LiveFlags.isOn)
		for _, row in
			IndexMilestones.rows(index.entries or {}, index.claims or {}, CatRules.roster(), crate)
		do
			if row.reached and not row.claimed then
				return true
			end
		end
		return false
	end,
	serverNow = function(): number
		return Workspace:GetServerTimeNow()
	end,
}

function GoalDo.waits(id: string?): boolean
	return LiveFlags.isOn(ArrowGateRules.FLAG) and not GoalDoRules.can(id, facts)
end

function GoalDo.rowOpen(kind: string, id: string): boolean
	return GoalDoRules.rowOpen(rowOf(kind, id)) and not BuildWindow.rowShort(kind, id)
end

return GoalDo
