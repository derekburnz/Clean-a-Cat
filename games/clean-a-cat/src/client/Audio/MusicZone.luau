--!strict
-- MusicZone: tells Audio whether the player stands inside a spa or outside them all (issue 2513, switch xmasMusic),
-- so the Christmas songs play outside and the spa songs inside. Inside means a spa's roof or ceiling stands over the
-- player's head, the same test the outdoor walk uses (OutdoorWalkController). A new place must hold for
-- Playlist.ZONE_HOLD seconds before the music follows, so walking under an awning does not flip it.
--
-- Phone budget: one short upward raycast every CHECK_SECONDS against the plots folder only. Client only, listens only.
--
--   MusicZone.start(Audio, isOn)   binds once; isOn() reads xmasMusic
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Playlist = require(script.Parent:WaitForChild("Playlist"))

local MusicZone = {}

MusicZone.FLAG = "xmasMusic"
MusicZone.CHECK_SECONDS = 0.5
MusicZone.ROOF_REACH = 40 -- studs up from the player's head that a spa's roof can be (OutdoorWalkRules.ROOF_REACH)

local started = false

function MusicZone.start(Audio: any, isOn: () -> boolean)
	if started then
		return
	end
	started = true
	local SpaLayout =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout")) :: any
	local player = Players.LocalPlayer
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include

	local function reading(): Playlist.Zone?
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root == nil or not root:IsA("BasePart") then
			return nil -- no body for a moment (respawn): keep the music as it is
		end
		local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
		if plots == nil then
			return "spa"
		end
		params.FilterDescendantsInstances = { plots }
		-- from just over the head, so the floor of an upper room or a step never counts as a roof
		local head = (root :: BasePart).Position + Vector3.new(0, 3, 0)
		local hit = Workspace:Raycast(head, Vector3.new(0, MusicZone.ROOF_REACH, 0), params)
		local zone: Playlist.Zone = if hit then "spa" else "outdoor"
		return zone
	end

	task.spawn(function()
		local zone: Playlist.Zone = "spa"
		local since: number? = nil
		local wasOn = false
		while true do
			local on = isOn()
			if on ~= wasOn then
				wasOn = on
				Audio.allowOutdoor(on)
			end
			if on then
				local now = reading()
				if now ~= nil then
					zone, since = Playlist.settle(
						zone,
						now :: Playlist.Zone,
						since,
						os.clock(),
						Playlist.ZONE_HOLD
					)
					Audio.setZone(zone)
				end
			end
			task.wait(MusicZone.CHECK_SECONDS)
		end
	end)
end

return MusicZone
