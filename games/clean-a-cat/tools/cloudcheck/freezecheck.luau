--!nocheck
-- freezecheck.luau (issue 4542), run by freezecheck.mjs in a fresh client whose switches are set and whose work is
-- being counted (ui-shim.luau, "The work count"). Puts what the server has made by the time a client starts (the
-- remotes, the character, the save's Visits) in place, runs the game's own Main.client and lets the join go by, a
-- 60th of a second at a time. Returns a line for each frame that did a lot, and one for the join:
--   FRAME <number> <looks and writes> <pieces built> <real ms here> <file=its part, the five that did most>
--   JOINED <did Main.client come to its end> <pieces under the PlayerGui> <frames>
--   PAY <looks and writes> <pieces built> <real ms here> <file=its part>   the frame a wash's pay lands in (issue 5192)
-- STATE is "new" (a first join, the tutorial ahead) or "returning" (a save with visits, the tutorial done).
local UIShim, STATE, MAIN, SECONDS, NOW = ...
local WORTH_A_LINE = 20000 -- looks and writes
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

-- what Roblox has and the other checks' stand-in lacks, so every controller starts here
for _, name in { "OptInPromptClosed", "PromptSetFavoriteCompleted" } do
	UIShim.eventNames[name] = true
end
for name, answer in { IsLoaded = { "DataModel", true }, IsTenFootInterface = { "GuiService", false } } do
	UIShim.classMethods[name] = {
		owners = { answer[1] },
		fn = function()
			return answer[2]
		end,
	}
end
player.CameraMaxZoomDistance = 128
game:GetService("ContentProvider").RequestQueueSize = 0

local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
local folder = Instance.new("Folder")
folder.Name = Remotes.FolderName
for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
	for _, name in list do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
end
folder.Parent = ReplicatedStorage

local character = Instance.new("Model")
character.Name = player.Name
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Anchored = true
root.Size = Vector3.new(2, 2, 1)
root.CFrame = CFrame.new(4000, 3, 4000)
root.Parent = character
character.PrimaryPart = root
character.Parent = Workspace
player.Character = character

player:SetAttribute("Visits", if STATE == "new" then 1 else 12)
player:SetAttribute("TutorialDone", STATE ~= "new")

local lines: { string } = {}
local frame = 0
local work, made, began = UIShim.work, UIShim.made, NOW()
UIShim.takeWorkers()
local label: string? = nil -- a frame that gets its line whatever it did
local function frameDone()
	local did, built = UIShim.work - work, UIShim.made - made
	local workers = UIShim.takeWorkers()
	if label or did > WORTH_A_LINE then
		local files: { { any } } = {}
		for source, share in workers do
			table.insert(files, { string.match(source, "([^/]+)%.luau") or source, share })
		end
		table.sort(files, function(a, b)
			return if a[2] == b[2] then a[1] < b[1] else a[2] > b[2]
		end)
		local parts = {}
		for i = 1, math.min(5, #files) do
			table.insert(parts, `{files[i][1]}={files[i][2]}`)
		end
		table.insert(lines, `{label or `FRAME {frame}`} {did} {built} {math.round(NOW() - began)} {table.concat(parts, " ")}`)
	end
	frame += 1
	work, made, began = UIShim.work, UIShim.made, NOW()
end

-- Main.client up to its first wait is a frame of its own, then the frames after it
local ended = false
task.spawn(function()
	MAIN()
	ended = true
end)
frameDone()
UIShim.frameDone = frameDone
UIShim.advance(SECONDS, 1 / 60)
UIShim.frameDone = nil

local gui = player:FindFirstChild("PlayerGui")
table.insert(lines, `JOINED {ended} {if gui then #gui:GetDescendants() else 0} {frame}`)

-- (issue 5192) A wash's pay, as the server sends it while the photo is on the screen: the coins and all it counts
-- towards, in one frame. The first pay of a visit also builds what no player has seen yet, over later frames; the
-- second is what every wash after it costs, and gets the line.
local function send(name: string, ...: any)
	UIShim.fire(UIShim.eventOf(folder:FindFirstChild(name), "OnClientEvent"), ...)
end
local function pay(n: number)
	player:SetAttribute("Coins", 19400 + 82 * n)
	send("CatIndex", { Opal = { resident = false, washed = true }, Ginger = { resident = false, washed = n > 1 } }, {}, {})
	for _, count in { n - 1, n } do -- once for the coins earned, once for the wash
		send("Achievements", {
			{
				text = "Wash cats",
				coins = 100,
				crate = false,
				key = "wash",
				from = 0,
				count = count,
				tier = 0,
				target = 10,
				done = false,
				icon = "Sponge",
				ready = false,
			},
		})
	end
	send("CatPass", {
		season = 1,
		daysLeft = 13,
		points = 6 * n,
		level = 0,
		inLevel = 6 * n,
		free = {},
		paid = {},
		owned = false,
		paidOn = false,
	})
	send("Quests", {
		{
			id = "wash5",
			text = "Wash 5 customer cats",
			progress = n,
			goal = 5,
			done = false,
			weekly = false,
			coins = 50,
		},
	})
end
pay(1)
UIShim.advance(2, 1 / 60)
frameDone()
label = "PAY"
pay(2)
UIShim.advance(1 / 60, 1 / 60)
frameDone()
return table.concat(lines, "\n")
