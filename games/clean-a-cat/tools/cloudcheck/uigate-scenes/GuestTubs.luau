--!nocheck
-- GuestTubs (issue 4913, switch guestTubs; the two player look of issue 4692: "a visitor sees no tub"): the real
-- GuestTubController on a street of bare plots, the player's own in slot 1 and another player's in slot 2, the camera
-- in slot 2's room. It fails (a script error, which the gate counts) when the other spa has no tub on its mat in its
-- owner's look, when a new look, a camera far away, the owner leaving or the watched wash (issue 4754) does not
-- change it, when the player's own spa gets a second tub, or when one is left with the switch off. No window opens.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIShim = h.UIShim
local GuestTubController =
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Controllers.GuestTubController")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")

-- the town as it stands: six walk-in spas on the ring, 150 studs apart
local PLACED = {
	SpaLayout.PLACED_ATTRIBUTE,
	SpaLayout.INSIDE_ATTRIBUTE,
	SpaLayout.BIG_ATTRIBUTE,
	SpaLayout.RING_ATTRIBUTE,
}
local LOOKS = { "CleanACat_Station_Tub", "CleanACat_Station_Tub_Tin", "CleanACat_Station_Tub_Gold" }

-- The gate puts the switches back after the file.
local function switch(name, on)
	ReplicatedStorage:SetAttribute(`LiveFlag_{name}`, on)
end

local function expect(when, slot, look)
	local folder = workspace:FindFirstChild("GuestTubs")
	local tubs = if folder then folder:GetChildren() else {}
	local want = if slot then 1 else 0
	if #tubs ~= want then
		error(`guestTubs: {when}: {#tubs} tubs stand, not {want}`, 0)
	end
	if slot then
		local off = (tubs[1]:GetPivot().Position - SpaLayout.slotTubSpot(slot).Position).Magnitude
		if off > 0.01 then
			error(`guestTubs: {when}: the tub stands {off} studs off its mat`, 0)
		end
		if tubs[1]:GetAttribute("Look") ~= look then
			error(`guestTubs: {when}: the tub is {tubs[1]:GetAttribute("Look")}, not {look}`, 0)
		end
	end
end

local started = false

return {
	scenes = {
		{
			"GuestTubs",
			function()
				local kept = {}
				for _, name in PLACED do
					kept[name] = { ReplicatedStorage:GetAttribute(name) }
					ReplicatedStorage:SetAttribute(name, true)
				end
				local assetsWas = ReplicatedStorage:FindFirstChild("Assets")
				if assetsWas then
					assetsWas.Parent = nil
				end
				local assets = Instance.new("Folder")
				assets.Name = "Assets"
				for _, name in LOOKS do
					local model = Instance.new("Model")
					model.Name = name
					model:SetAttribute("Look", name)
					local part = Instance.new("Part")
					part.Parent = model
					model.PrimaryPart = part
					model.Parent = assets
				end
				assets.Parent = ReplicatedStorage
				local me = Players.LocalPlayer
				local slotWas = me:GetAttribute(SpaLayout.SLOT_ATTRIBUTE)
				local plots = Instance.new("Folder")
				plots.Name = SpaLayout.PLOTS_FOLDER
				for slot = 1, SpaLayout.PLOT_COUNT do
					local plot = Instance.new("Model")
					plot.Name = `Plot{slot}`
					local floor = Instance.new("Part")
					floor.Size = Vector3.new(50, 1, 50)
					floor.CFrame = SpaLayout.slotFrame(slot)
					floor.Parent = plot
					plot.Parent = plots
				end
				plots.Parent = workspace
				me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)
				local other = Instance.new("Player")
				other.Name = "Neighbour"
				other:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 2)
				other.Parent = Players
				local camera = workspace.CurrentCamera
				local cameraWas = camera.CFrame
				local function look(slot, back)
					camera.CFrame = SpaLayout.slotTubSpot(slot) * CFrame.new(0, 6, back)
				end
				local watched = Instance.new("Folder")
				watched.Name = "CleanACat_Fx_WatchedWash"
				watched:SetAttribute("Slot", 2)

				local ok, why = pcall(function()
					switch("tubLook", true)
					switch("guestTubs", true)
					look(2, 12)
					if not started then
						started = true
						GuestTubController.Start()
					end
					UIShim.advance(2)
					expect("the owner's save is loading", nil)
					other:SetAttribute("TubLook", "Tin")
					UIShim.advance(1)
					expect("a tin tub", 2, "CleanACat_Station_Tub_Tin")
					other:SetAttribute("TubLook", "Gold")
					UIShim.advance(1)
					expect("a gold tub bought", 2, "CleanACat_Station_Tub_Gold")
					watched.Parent = workspace
					UIShim.advance(1)
					expect("the owner watches that wash", nil)
					watched.Parent = nil
					UIShim.advance(1)
					expect("the watched wash is over", 2, "CleanACat_Station_Tub_Gold")
					look(2, 400)
					UIShim.advance(1)
					expect("the camera far away", nil)
					look(2, 12)
					UIShim.advance(1)
					expect("the camera back", 2, "CleanACat_Station_Tub_Gold")
					switch("tubLook", false)
					UIShim.advance(1)
					expect("no tub looks", 2, "CleanACat_Station_Tub")
					look(1, 12)
					UIShim.advance(1)
					expect("in the player's own spa", nil)
					look(2, 12)
					UIShim.advance(1)
					other.Parent = nil
					UIShim.advance(1)
					expect("the owner gone", nil)
					other.Parent = Players
					UIShim.advance(1)
					expect("the owner back", 2, "CleanACat_Station_Tub")
					switch("guestTubs", false)
					UIShim.advance(1)
					expect("switch off", nil)
				end)
				camera.CFrame = cameraWas
				watched:Destroy()
				other:Destroy()
				plots:Destroy()
				assets:Destroy()
				if assetsWas then
					assetsWas.Parent = ReplicatedStorage
				end
				me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slotWas)
				for name, value in kept do
					ReplicatedStorage:SetAttribute(name, value[1])
				end
				if not ok then
					error(why, 0)
				end
			end,
		},
	},
}
