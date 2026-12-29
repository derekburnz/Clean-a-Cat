--!strict
-- EventFunnelService (switch eventFunnel, issue 2987): the Winter Bells funnel event_v1 (EventFunnelRules), once per
-- save and only while the event runs (the Workspace attribute ChristmasRules.ON_ATTRIBUTE that BellService keeps).
-- It hears what the game already logs: the save loading (event_seen), bells in and out on Telemetry's economy events
-- (first_bells, first_bell_buy, third_bell_buy) and the device's open window from FunnelService's ReportStep
-- (booth_opened). A step fills in the ones before it. No fields: Creator Hub's own platform filter gives the device,
-- and no name or id goes out. Sends nothing with the switch off, or with questSteps on (issue 5135): Roblox takes ten
-- funnels a game, and quest_steps_v1 has this one's place.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local EventFunnelRules = require(Shared:WaitForChild("EventFunnelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestStepRules = require(Shared:WaitForChild("QuestStepRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local EventFunnelService = {}

local function running(): boolean
	return LiveFlags.isOn(EventFunnelRules.FLAG)
		and not LiveFlags.isOn(QuestStepRules.FLAG)
		and Workspace:GetAttribute(ChristmasRules.ON_ATTRIBUTE) == true
end

-- `name` and every step before it the save has not logged yet, in order.
local function reach(player: Player, name: string)
	if not running() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	for _, step in EventFunnelRules.due(save.funnel, name) do
		Telemetry.funnelStep(player, EventFunnelRules.FUNNEL, step, EventFunnelRules.STEPS[step])
	end
end

-- The device says this window is open (FunnelService's ReportStep "window_at", already checked against
-- LeaveRules.WINDOWS there).
function EventFunnelService.window(player: Player, window: unknown)
	if window == EventFunnelRules.BOOTH_WINDOW then
		reach(player, "booth_opened")
	end
end

local function onEconomy(
	player: Player,
	currency: string,
	flow: "source" | "sink",
	_transactionType: string,
	_sku: string,
	_amount: number
)
	if currency ~= "bells" or not running() then
		return
	end
	if flow == "source" then
		reach(player, "first_bells")
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local step = EventFunnelRules.countBuy(save.funnel)
	if step ~= nil then
		reach(player, step)
	end
end

function EventFunnelService.Init(_services: { [string]: any }) end

function EventFunnelService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		reach(player, "event_seen")
	end)
	Telemetry.onEconomy(onEconomy)
	-- the event opens on the clock while players are in: they have seen it too
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(function()
		for _, player in Players:GetPlayers() do
			reach(player, "event_seen")
		end
	end)
end

return EventFunnelService
