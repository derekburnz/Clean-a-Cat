--!nocheck
-- freezecheck.luau (issue 4542), run by freezecheck.mjs in a fresh client whose switches are set and whose work is
-- being counted (ui-shim.luau, "The work count"). Puts what the server has made by the time a client starts (the
-- remotes, the character, the save's Visits) in place, runs the game's own Main.client and lets the join go by, a
-- 60th of a second at a time. Returns a line for each frame that did a lot, and one for the join:
--   FRAME <number> <looks and writes> <pieces built> <real ms here> <file=its part, the five that did most>
--   JOINED <did Main.client come to its end> <pieces under the PlayerGui> <frames>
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
local function frameDone()
	local did, built = UIShim.work - work, UIShim.made - made
	local workers = UIShim.takeWorkers()
	if did > WORTH_A_LINE then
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
		table.insert(lines, `FRAME {frame} {did} {built} {math.round(NOW() - began)} {table.concat(parts, " ")}`)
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
return table.concat(lines, "\n")
