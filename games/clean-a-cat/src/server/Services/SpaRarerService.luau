--!strict
-- SpaRarerService: the server's side of SpaRarerRules (switch spaRarer, issue 5218). It keeps the Player's chance tier
-- in step with their Spa Level, and knows when the scripted Legendary is owed; SpaService asks for it (take) as a
-- customer joins the line. Nothing saved, no remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local SpaRarerService = {}

local levels: { [Player]: number } = {} -- the Spa Level last seen
local owed: { [Player]: boolean } = {} -- the next customer brings the Legendary
local given: { [Player]: boolean } = {} -- it came this visit to the game: no second, unless it left unwashed (left)

local function owe(player: Player)
	if not given[player] then
		owed[player] = true
	end
end

local function refresh(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	player:SetAttribute(
		CatRules.TIER_ATTRIBUTE,
		SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn)
	)
	local level = SpaRarerRules.level(save.stations, LiveFlags.isOn)
	local was = levels[player]
	if was == level then
		return
	end
	levels[player] = level
	local rose = was ~= nil and level > was
	local due = SpaRarerRules.owed(was, level, SpaRarerRules.hasLegend(save.index))
	if not rose then
		if due then
			owe(player)
		end
		return
	end
	task.delay(SpaRarerRules.AFTER_SECONDS, function()
		if player.Parent ~= Players or not LiveFlags.isOn(SpaRarerRules.FLAG) then
			return
		end
		if due and not given[player] then
			owe(player) -- its own words come as it walks in
		else
			NetService.notice(player, SpaRarerRules.LEVEL_NOTICE, nil, SpaRarerRules.KIND)
		end
	end)
end

-- The Legendary the customer joining `line` brings, or nil when none is owed. Asked once a customer.
function SpaRarerService.take(player: Player, line: { string }): string?
	if not owed[player] or not LiveFlags.isOn(SpaRarerRules.FLAG) then
		return nil
	end
	local kind = SpaRarerRules.kind(CatRules.roster()[SpaRarerRules.RARITY])
	if kind == nil then
		return nil
	end
	owed[player] = nil
	given[player] = true
	local waiting = SpaRarerRules.inLine(line)
	if waiting then
		player:SetAttribute(SpaRarerRules.ATTRIBUTE, waiting)
		return nil
	end
	CatRules.using(kind) -- (catStash) its models are brought back as a rolled cat's are
	player:SetAttribute(SpaRarerRules.ATTRIBUTE, kind)
	NetService.notice(player, SpaRarerRules.LEGEND_NOTICE, nil, kind)
	return kind
end

-- A cat of `kind` was paid for: the mark goes with it.
function SpaRarerService.paid(player: Player, kind: string)
	if player:GetAttribute(SpaRarerRules.ATTRIBUTE) == kind then
		player:SetAttribute(SpaRarerRules.ATTRIBUTE, nil)
	end
end

-- A cat of `kind` left unwashed. The promised one is owed again a little later (issue 5351): the player may have been
-- in a menu the whole time it stood there.
function SpaRarerService.left(player: Player, kind: string)
	if player:GetAttribute(SpaRarerRules.ATTRIBUTE) ~= kind then
		return
	end
	player:SetAttribute(SpaRarerRules.ATTRIBUTE, nil)
	given[player] = nil
	task.delay(SpaRarerRules.AGAIN_SECONDS, function()
		if player.Parent == Players then
			owe(player)
		end
	end)
end

-- Whether a cat of `kind` is the scripted one: helpers leave it to the player.
function SpaRarerService.keeps(player: Player, kind: string): boolean
	return SpaRarerRules.isCat(
		LiveFlags.isOn(SpaRarerRules.FLAG),
		player:GetAttribute(SpaRarerRules.ATTRIBUTE),
		kind
	)
end

function SpaRarerService.Init(_services: { [string]: any }) end

function SpaRarerService.Start()
	DataService.onLoaded:Connect(refresh)
	-- the plot is drawn again as a level up is built
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		levels[player] = nil
		owed[player] = nil
		given[player] = nil
	end)
	for _, flag in { SpaRarerRules.FLAG, SpaTierRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					levels[player] = nil -- the switch moved, not the spa: no level up
					refresh(player)
				end
			end)
	end
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

return SpaRarerService
