--!strict
-- BedCatService: the player's pick of the cat on the spa's bed (BedCatRules, switch bedCat, issue 5185). RequestBedCat
-- names a cat with a Washed stamp in the save's own Index, or Suds to bring him back; the server checks the switch,
-- that the Main Quests are done and the stamp, then keeps it in save.bedCat. MascotService draws it for everyone and
-- PetService.perks adds its bonus. The Player attribute BedCat tells the Index window which cat is there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BedCatRules = require(Shared:WaitForChild("BedCatRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local MascotService = require(script.Parent:WaitForChild("MascotService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local BedCatService = {}

local function show(player: Player)
	local save = DataService.get(player)
	player:SetAttribute(
		BedCatRules.ATTRIBUTE,
		if save and LiveFlags.isOn(BedCatRules.FLAG) then BedCatRules.clean(save.bedCat) else nil
	)
end

local function isCat(name: string): boolean
	return CatRules.rarityOf(name) ~= nil
end

local function onRequest(player: Player, raw: unknown)
	local cat = Guard.id(raw)
	local save = DataService.get(player)
	if cat == nil or save == nil then
		return
	end
	if
		not BedCatRules.open(GuideRules.clean(save.guide).at, LiveFlags.isOn)
		or not BedCatRules.may(cat, IndexRules.clean(save.index, isCat))
	then
		return
	end
	local want: string? = if cat == BedCatRules.DEFAULT then nil else cat
	if save.bedCat == want then
		return
	end
	save.bedCat = want
	show(player)
	MascotService.refresh(player)
	Telemetry.event(player, "bed_cat", 1, { CatRules.rarityOf(cat) or BedCatRules.DEFAULT })
end

function BedCatService.Init(_services: { [string]: any }) end

function BedCatService.Start()
	NetService.on(BedCatRules.REMOTE, { perSecond = 2, burst = 3 }, onRequest)
	DataService.onLoaded:Connect(show)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BedCatRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				show(player)
				MascotService.refresh(player)
			end
		end)
end

return BedCatService
