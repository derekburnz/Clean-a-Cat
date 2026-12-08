--!strict
-- ProfileController: the Profile card's numbers (ProfileRules, switch profile, issue 2192). When the card opens (the
-- Profile button in the More tray, UI.onOpened) it sends RequestProfile with no arguments, and again every
-- ProfileRules.REFRESH_SECONDS while the card stays open; the server's Profile answer goes to the card. Nothing here
-- opens anything by itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ProfileRules = require(Shared:WaitForChild("ProfileRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local ProfileController = {}

local function ask()
	if LiveFlags.isOn(ProfileRules.FLAG) then
		Remotes.event(ProfileRules.REQUEST):FireServer()
	end
end

-- Takes only the shape the card draws: a name and two tables of numbers by key.
local function clean(raw: unknown): ProfileRules.View?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: { [string]: any }
	local function counts(t: unknown): ProfileRules.Counts
		local out: ProfileRules.Counts = {}
		if type(t) == "table" then
			for key in ProfileRules.KINDS do
				local value = (t :: { [string]: any })[key]
				out[key] = if type(value) == "number" then value else 0
			end
		end
		return out
	end
	return {
		name = if type(data.name) == "string" then data.name else "",
		all = counts(data.all),
		week = counts(data.week),
	}
end

function ProfileController.Init(_controllers: { [string]: any }) end

function ProfileController.Start()
	Remotes.event(ProfileRules.REMOTE).OnClientEvent:Connect(function(raw: unknown)
		UI.setProfile(clean(raw))
	end)
	UI.onOpened(function(name: string)
		if name == ProfileRules.WINDOW then
			ask()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(ProfileRules.REFRESH_SECONDS)
			if UI.profileOpen() then
				ask()
			end
		end
	end)
end

return ProfileController
