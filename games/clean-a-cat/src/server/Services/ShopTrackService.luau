--!strict
-- ShopTrackService (switch shopTrack, issue 4610): sends shop_visit, shop_tab and shop_tap (ShopTrackRules) from what
-- the client's ShopTrackController reports through ReportShop. Every word is checked against a fixed list; a lie only
-- moves our own chart. Nothing is saved and no name or id goes out. Sends nothing with the switch off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ShopTrackService = {}

local visits: { [Player]: ShopTrackRules.Visit } = {}
local counts: { [Player]: number } = {} -- visits this session, up to VISITS_MAX

local function finish(player: Player)
	local visit = visits[player]
	visits[player] = nil
	if visit == nil or not LiveFlags.isOn(ShopTrackRules.FLAG) then
		return
	end
	ShopTrackRules.hide(visit, os.clock())
	local shown: { string } = {}
	for _, tab in StoreTabRules.tabs(LiveFlags.isOn) do
		table.insert(shown, tab.id)
	end
	Telemetry.event(
		player,
		ShopTrackRules.VISIT,
		math.floor(visit.seconds + 0.5),
		ShopTrackRules.fields(visit, shown)
	)
end

local function onTab(player: Player, tab: string)
	local visit = visits[player]
	local opened = visit == nil
	if visit == nil then
		local count = (counts[player] or 0) + 1
		if count > ShopTrackRules.VISITS_MAX then
			return
		end
		counts[player] = count
		visit = ShopTrackRules.start(tab, os.clock())
		visits[player] = visit
	end
	if ShopTrackRules.see(visit, tab, os.clock()) then
		Telemetry.event(
			player,
			ShopTrackRules.TAB,
			1,
			{ tab, if opened then "opened_on" else "went_to" }
		)
	end
end

local function onReport(player: Player, rawWhat: unknown, rawKey: unknown, rawHow: unknown)
	local what = Guard.oneOf(rawWhat, ShopTrackRules.WHATS)
	if what == nil or not LiveFlags.isOn(ShopTrackRules.FLAG) then
		return
	end
	if what == "tab" then
		local tab = Guard.oneOf(rawKey, ShopTrackRules.TABS)
		if tab then
			onTab(player, tab)
		end
		return
	end
	local visit = visits[player]
	if visit == nil then
		return
	end
	if what == "hidden" then
		ShopTrackRules.hide(visit, os.clock())
	elseif what == "done" then
		finish(player)
	else
		local item = Guard.oneOf(rawKey, ShopTrackRules.ITEMS)
		local how = Guard.oneOf(rawHow, ShopTrackRules.HOWS)
		local tap = if item and how then ShopTrackRules.tap(visit, item, how) else nil
		if tap then
			Telemetry.event(player, ShopTrackRules.TAP, 1, { tap.item, tap.tab, tap.how })
		end
	end
end

function ShopTrackService.Init(_services: { [string]: any }) end

function ShopTrackService.Start()
	NetService.on(ShopTrackRules.REMOTE, { perSecond = 4, burst = 12 }, onReport)
	-- a player who leaves with the Shop open still counts
	Players.PlayerRemoving:Connect(function(player: Player)
		finish(player)
		counts[player] = nil
	end)
end

return ShopTrackService
