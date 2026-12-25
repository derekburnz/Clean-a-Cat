--!strict
-- ShopTrackService (switch shopTrack, issue 4610): sends shop_visit, shop_tab and shop_tap (ShopTrackRules) from what
-- the client's ShopTrackController reports through ReportShop; Util/ShopVisits checks each word and keeps the visit.
-- Nothing is saved and no name or id goes out. Sends nothing with the switch off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local ShopVisits = require(script.Parent.Parent.Util.ShopVisits)
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ShopTrackService = {}

function ShopTrackService.Init(_services: { [string]: any }) end

function ShopTrackService.Start()
	local visits: ShopVisits.ShopVisits<Player> = ShopVisits.new(Telemetry.event, LiveFlags.isOn)
	NetService.on(
		ShopTrackRules.REMOTE,
		{ perSecond = 4, burst = 12 },
		function(player: Player, what: unknown, key: unknown, how: unknown)
			visits.report(player, what, key, how)
		end
	)
	Players.PlayerRemoving:Connect(function(player: Player)
		visits.leave(player)
	end)
end

return ShopTrackService
