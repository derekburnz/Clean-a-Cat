--!nocheck
-- joincheck.luau (issue 4241), run by joincheck.mjs after the UI gate's setup with dev's switches. Starts every client
-- controller the way Main.client does, taps nothing, lets time pass and reports every window that is open:
--   a new player (tutorial not done) and a returning mid-game player with everything offered, each watched at
--   5 seconds, 30 seconds and 4 minutes after the join.
-- "No menu opens by itself" (library/vault/recurring/menu-opens-by-itself.md): a window opens from a tap or from a
-- ring the player walked into, never from joining or from waiting. The character stands far from every ring.
-- Prints "CHECK <state>:<seconds>" per look and "FAIL <state>:<seconds>:<Window> open with no tap".
-- SELFTEST (set by joincheck.mjs --selftest): a window is opened from a timer; the check must report it.
local h, UIShim, SELFTEST = ...
local UI = h.UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local need = function(path: string): any
	return UIShim.require(path)
end

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
end

-- every remote, as the server's NetService makes them, so no controller waits forever for one
do
	local Remotes = need("ReplicatedStorage.Shared.Remotes")
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

-- a character far from every ring and station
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

-- every controller, loaded, Init then Start, as Main.client does. One that cannot load in the cloud's stand-in for
-- Roblox is noted and left out: the check then says how many it started.
local folder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local CONTROLLERS = "StarterPlayer.StarterPlayerScripts.Client.Controllers."
local names: { string } = {}
for _, child in folder:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(names, child.Name)
	end
end
table.sort(names)
local all: { [string]: any } = {}
local started = 0
-- Each step runs in a thread of its own: a controller that waits at start (for a remote, a child, the character)
-- parks only itself, as in the game, and still counts as started.
local function step(what: string, name: string, fn: (...any) -> ...any, ...: any): (boolean, any)
	local done, ok, result = false, true, nil
	local args = table.pack(...)
	task.spawn(function()
		ok, result = pcall(fn, table.unpack(args, 1, args.n))
		done = true
	end)
	if not done then
		UIShim.advance(0.1)
	end
	if done and not ok then
		out(`NOTE {name}.{what}: {result}`)
		return false, nil
	end
	return true, if done then result else nil
end
for _, name in names do
	local ok, mod = step("require", name, need, CONTROLLERS .. name)
	if ok and type(mod) == "table" then
		all[name] = mod
	elseif ok then
		out(`NOTE {name}.require: did not come back`)
	end
end
for _, name in names do
	local mod = all[name]
	if mod and mod.Init and not step("Init", name, mod.Init, all) then
		all[name] = nil
	end
end
for _, name in names do
	local mod = all[name]
	if mod and (mod.Start == nil or step("Start", name, mod.Start)) then
		started += 1
	end
end
out(`STARTED {started} of {#names}`)

local function look(state: string, at: number)
	out(`CHECK {state}:{at}`)
	for _, name in UI.windowNames() do
		if UI.isOpen(name) then
			out(`FAIL {state}:{at}:{name} open with no tap`)
		end
	end
end
local function watch(state: string)
	UI.closeAll()
	UIShim.advance(0.5)
	if SELFTEST then
		task.delay(2, function()
			UI.open(UI.windowNames()[1])
		end)
	end
	UIShim.advance(5)
	look(state, 5)
	UIShim.advance(25, 0.25)
	look(state, 30)
	UIShim.advance(210, 1)
	look(state, 240)
end

-- 1. a new player: tutorial not done, nothing owned
player:SetAttribute("TutorialDone", false)
watch("new")

-- 2. a returning mid-game player with everything offered (the navigation crawler's state)
h.allButtons(true)
UI.setCoins(3783)
player:SetAttribute("TutorialDone", true)
pcall(function()
	UI.setInvite(true)
end)
watch("returning")

return table.concat(lines, "\n")
