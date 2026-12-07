--!strict
-- BubbleService: keeps which of Suds's help bubbles (BubbleRules, switch sudsBubble) a save already showed, so each
-- shows once per save. The client picks the bubble and tells us with ReportBubbleSeen as it shows; we mark it in
-- save.bubbles and mirror the list to the Player attribute BubbleRules.ATTRIBUTE. A lie only hides a tip from the
-- liar: nothing else reads the list, and nothing is paid or unlocked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local BubbleService = {}

local function mirror(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	player:SetAttribute(
		BubbleRules.ATTRIBUTE,
		BubbleRules.pack(BubbleRules.cleanSeen(save.bubbles))
	)
end

local function onReportSeen(player: Player, rawId: unknown)
	local id = Guard.oneOf(rawId, BubbleRules.IDS)
	local save = DataService.get(player)
	if id == nil or save == nil or not LiveFlags.isOn(BubbleRules.FLAG) then
		return
	end
	local seen = BubbleRules.cleanSeen(save.bubbles)
	if seen[id] then
		return
	end
	seen[id] = true
	save.bubbles = seen
	mirror(player)
end

-- (switch joinQuiet, issue 1871) A save that was past its first session as it loaded never gets the first session's
-- own cards: they are marked as shown. Decided from the save as it loaded, after the server's first read of the
-- switches, so a new player who passes the tutorial's end in this session is not touched.
local function quiet(player: Player, save: any)
	local old = JoinQuiet.old(save.playSeconds, save.stars, SpaRules.TUTORIAL_ENDS_AT)
	if not old then
		return
	end
	LiveFlags.waitForRead()
	if
		player.Parent ~= Players
		or DataService.get(player) ~= save
		or not LiveFlags.isOn(JoinQuiet.FLAG)
		or not LiveFlags.isOn(BubbleRules.FLAG)
	then
		return
	end
	local seen = BubbleRules.cleanSeen(save.bubbles)
	if JoinQuiet.fillSeen(seen) then
		save.bubbles = seen
		mirror(player)
	end
end

function BubbleService.Init(_services: { [string]: any }) end

function BubbleService.Start()
	NetService.on("ReportBubbleSeen", { perSecond = 2, burst = 3 }, onReportSeen)
	DataService.onLoaded:Connect(function(player: Player, save: any)
		mirror(player)
		task.spawn(quiet, player, save)
	end)
	-- a save can load before this service starts (the services start side by side), and then onLoaded has already
	-- fired for it: those are done here (issue 1911). No yield between the Connect above and this loop, so a save
	-- is seen by exactly one of the two.
	for _, player in Players:GetPlayers() do
		mirror(player)
		local save = DataService.get(player)
		if save then
			task.spawn(quiet, player, save)
		end
	end
end

return BubbleService
