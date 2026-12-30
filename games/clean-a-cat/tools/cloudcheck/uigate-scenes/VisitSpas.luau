--!nocheck
-- VisitSpas (issue 4692, switch visitSpas; Derek 2026-12-25: "go into other peoples spa's and look around by default
-- not invisible barrier"): the real PlotController on a street of bare plots, the player's own in slot 1 and another
-- player's in slot 2. It fails (a script error, which the gate counts) when, with the switch on, anything solid
-- stands round slot 2 or slot 1, an empty spa is open at a doorway, the doorways do not open once somebody takes
-- the spa or do not shut once they are gone; and, with the switch off, when the old wall round every other spa is not
-- back. Nothing is drawn; the scene shows no window.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIShim = h.UIShim
local PlotController =
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Controllers.PlotController")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")

local function fail(what)
	error("visitSpas: " .. what, 0)
end

-- What stands round each plot, as "2F 2B" style names, sorted.
local function solid()
	local folder = workspace:FindFirstChild("VisitorWalls")
	local out = {}
	for _, wall in if folder then folder:GetChildren() else {} do
		if wall.CanCollide then
			table.insert(out, wall.Name)
		end
	end
	table.sort(out)
	return table.concat(out, " ")
end

local function expect(when, slots, make)
	local want = {}
	for _, slot in slots do
		for _, name in make(slot) do
			table.insert(want, name)
		end
	end
	table.sort(want)
	if solid() ~= table.concat(want, " ") then
		fail(`{when}: "{solid()}" stands, not "{table.concat(want, " ")}"`)
	end
end

local function doors(slot)
	return { `Door{slot}Front`, `Door{slot}Back` }
end
local function ring(slot)
	return { `Wall{slot}Front`, `Wall{slot}Back`, `Wall{slot}Left`, `Wall{slot}Right` }
end

-- Past h.flag's pin, which keeps every switch dev has on at the dev sizes: this scene turns it off as well. The gate
-- puts it back after the file.
local function switch(on)
	ReplicatedStorage:SetAttribute("LiveFlag_visitSpas", on)
end

local started = false

return {
	scenes = {
		{
			"VisitSpas",
			function()
				local kept = {}
				for _, name in
					{
						SpaLayout.PLACED_ATTRIBUTE,
						SpaLayout.INSIDE_ATTRIBUTE,
						SpaLayout.BIG_ATTRIBUTE,
					}
				do
					kept[name] = { ReplicatedStorage:GetAttribute(name) }
					ReplicatedStorage:SetAttribute(name, true)
				end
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

				local ok, why = pcall(function()
					h.flag("spaVisitors", false)
					switch(true)
					if not started then
						started = true
						PlotController.Start()
					end
					UIShim.advance(2)
					expect("switch on", { 3, 4, 5, 6 }, doors)
					other:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 5)
					UIShim.advance(1)
					expect("the neighbour in slot 5", { 2, 3, 4, 6 }, doors)
					other.Parent = nil
					UIShim.advance(1)
					expect("the neighbour gone", { 2, 3, 4, 5, 6 }, doors)
					switch(false)
					UIShim.advance(2)
					expect("switch off", { 2, 3, 4, 5, 6 }, ring)
				end)
				other:Destroy()
				plots:Destroy()
				me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slotWas)
				for name, value in kept do
					ReplicatedStorage:SetAttribute(name, value[1])
				end
				local walls = workspace:FindFirstChild("VisitorWalls")
				if walls then
					walls:Destroy()
				end
				if not ok then
					error(why, 0)
				end
			end,
		},
	},
}
