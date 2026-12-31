--!strict
-- ShopTrackService (switch shopTrack, issue 4610): sends shop_visit, shop_tab and shop_tap (ShopTrackRules) from what
-- the client's ShopTrackController reports through ReportShop; Util/ShopVisits checks each word and keeps the visit.
-- Nothing is saved and no name or id goes out. Sends nothing with the switch off.
-- (switch shopFunnelV2, issue 4711) the same reports, with what PurchaseService and PassService say of each prompt
-- (ShopTrackService.purchase), are the funnel shop_v2 (Util/ShopFunnel).
-- (switch momentOffer, issue 5386) the same remote says that the coin pass row was seen on a wash recap: offer_shown.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local FunnelService = require(script.Parent:WaitForChild("FunnelService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local ShopFunnel = require(script.Parent.Parent.Util.ShopFunnel)
local ShopVisits = require(script.Parent.Parent.Util.ShopVisits)
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ShopTrackService = {}

local funnel: ShopFunnel.ShopFunnel<Player> = ShopFunnel.new(
	function(player: Player, session: string, step: number): boolean
		return Telemetry.tabTry(
			player,
			ShopTrackRules.FUNNEL_FLAG,
			ShopTrackRules.FUNNEL,
			ShopTrackRules.STEPS,
			session,
			step,
			{ FunnelService.deviceOf(player) }
		)
	end,
	LiveFlags.isOn,
	function(): string
		return HttpService:GenerateGUID(false)
	end
)

-- A step of a Robux buy ("prompt", "cancelled" or "granted") of the product or pass `key`: the custom event
-- purchase_step, with where it was asked for while shopFunnelV2 is on (`place`: a prompt that names its own, momentOffer).
function ShopTrackService.purchase(
	player: Player,
	key: string,
	what: ShopFunnel.Purchase,
	place: string?
)
	local fields: { string } = { key, what }
	local place = funnel.purchase(player, key, what, place)
	if place then
		table.insert(fields, place)
	end
	Telemetry.event(player, "purchase_step", 1, fields)
end

function ShopTrackService.Init(_services: { [string]: any }) end

function ShopTrackService.Start()
	local visits: ShopVisits.ShopVisits<Player> = ShopVisits.new(Telemetry.event, LiveFlags.isOn)
	NetService.on(
		ShopTrackRules.REMOTE,
		{ perSecond = 4, burst = 12 },
		function(player: Player, what: unknown, key: unknown, how: unknown)
			local seen = MomentOfferRules.shown(what, key, how)
			if seen and LiveFlags.isOn(MomentOfferRules.FLAG) then
				Telemetry.event(player, "offer_shown", 1, seen)
			end
			visits.report(player, what, key, how)
			funnel.report(player, what, key, how)
		end
	)
	Players.PlayerRemoving:Connect(function(player: Player)
		visits.leave(player)
		funnel.leave(player)
	end)
end

return ShopTrackService
