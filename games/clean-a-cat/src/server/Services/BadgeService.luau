--!strict
-- BadgeService (issue 2054): awards the 15 free Roblox badges in shared/Badges, behind the LiveFlags switch `badges`
-- (off by default). A badge is a profile award made on the Creator Hub (issue 2088 makes them and fills the ids).
--
-- How: every rule reads the save (Badges.Facts), so nothing in the wash, build or pet code calls this. On the save's
-- load and every CHECK_SECONDS after, each online player's due badges are awarded one at a time. A badge is marked in
-- the save (save.badges.got) only once Roblox said it was awarded, so a failed call tries again on the next check,
-- and a marked badge is never asked again, so it is never awarded twice. Nothing is ever taken back.
--
-- Two things the save did not hold are counted here from events the game already logs (Telemetry.onEvent), only
-- while the switch is on: hand washes (`wash_done`) and a five star wash (`wash_stars` with score 5).
--
-- No remote: the client never asks for a badge, the server decides from the save alone.
local BadgeServiceRoblox = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Badges = require(Shared:WaitForChild("Badges"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local BadgeService = {}

local CHECK_SECONDS = 15
local PAID_HELPER = "Lou" -- WorkerRules: he comes with a game pass, so he is no first helper

local busy: { [Player]: boolean } = {} -- an award round is running for this player

local function isOn(): boolean
	return LiveFlags.isOn(Badges.FLAG)
end

-- The save's badge record, made once and then changed in place (a newer server's keys in it are kept).
local function recordOf(save: any): { [string]: any }
	local clean = Badges.clean(save.badges)
	local raw = save.badges
	if type(raw) ~= "table" then
		raw = {}
		save.badges = raw
	end
	if type(raw.got) ~= "table" then
		raw.got = {}
	end
	raw.washes = clean.washes
	raw.fiveStar = clean.fiveStar
	return raw
end

local function count(map: unknown, skip: string?): number
	local n = 0
	if type(map) == "table" then
		for key, value in map :: { [any]: any } do
			if key ~= skip and value ~= nil and value ~= false then
				n += 1
			end
		end
	end
	return n
end

-- The spa's tier 1 to 3, without rareMore's offset (it moves the same thresholds to MORE_TIERS' numbers).
local function plainTier(stars: number): number
	return CatRules.tierFor(stars, function(flag: string): boolean
		return flag ~= CatRules.RARE_MORE_FLAG and LiveFlags.isOn(flag)
	end)
end

local function factsOf(player: Player, save: any, record: { [string]: any }): Badges.Facts
	local cats: { string } = {}
	local legendary = false
	local index = if type(save.index) == "table" then save.index else {}
	for _, rarity in CatRules.RARITIES do
		for _, name in CatRules.roster()[rarity] do
			table.insert(cats, name)
		end
	end
	for name, entry in index do
		if type(name) == "string" and type(entry) == "table" and entry.washed == true then
			if CatRules.rarityOf(name) == "Legendary" then
				legendary = true
			end
		end
	end
	local stars = if type(save.stars) == "number" then save.stars else 0
	local played: number = Telemetry.played(player) or save.playSeconds or 0
	local helpers = count(save.workers, PAID_HELPER)
	local catPassLevel = 0
	if save.catPass ~= nil then
		catPassLevel = CatPassRules.level(CatPassRules.clean(save.catPass).points)
	end
	return {
		washes = record.washes,
		openingWashed = save.suds == SudsRules.DONE,
		customers = stars,
		tier = plainTier(stars),
		builds = count(save.stations),
		helpers = helpers,
		pets = if type(save.pets) == "table" then #save.pets else 0,
		tutorialDone = stars > 0 and played >= SpaRules.TUTORIAL_ENDS_AT,
		indexWashed = IndexRules.washedCount(index, cats),
		indexTotal = #cats,
		legendaryWashed = legendary,
		fiveStar = record.fiveStar == true,
		catPassLevel = catPassLevel,
	}
end

local function award(player: Player, badgeId: number): boolean
	local ok, result = pcall(function()
		return BadgeServiceRoblox:AwardBadgeAsync(player.UserId, badgeId)
	end)
	if not ok then
		warn(`BadgeService: award {badgeId} failed: {result}`)
		return false
	end
	if result == true then
		return true
	end
	-- false: Roblox gave nothing, usually because the player has it already (a reset save, another server)
	local hasOk, has = pcall(function()
		return BadgeServiceRoblox:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	return hasOk and has == true
end

-- Awards every due badge of `player`, one at a time, and marks each Roblox confirmed.
local function check(player: Player)
	if busy[player] or not isOn() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	busy[player] = true
	local record = recordOf(save)
	local got: { [string]: boolean } = record.got
	for _, key in Badges.due(factsOf(player, save, record), got) do
		local id = Badges.id(key)
		if id ~= nil and player.Parent == Players and isOn() then
			if award(player, id) then
				got[key] = true
			end
		end
	end
	busy[player] = nil
end

local function onEvent(player: Player, name: string, value: number?)
	if name ~= "wash_done" and name ~= "wash_stars" then
		return
	end
	if not isOn() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local record = recordOf(save)
	if name == "wash_done" then
		record.washes = math.min(record.washes + 1, Badges.WASHES_MAX)
	elseif value == Badges.FIVE_STAR_SCORE then
		record.fiveStar = true
	end
	check(player)
end

function BadgeService.Init(_services: { [string]: any }) end

function BadgeService.Start()
	Telemetry.onEvent(onEvent)
	DataService.onLoaded:Connect(function(player: Player)
		task.spawn(check, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		busy[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			if isOn() then
				for _, player in Players:GetPlayers() do
					task.spawn(check, player)
				end
			end
		end
	end)
end

return BadgeService
