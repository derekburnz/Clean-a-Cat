--!nocheck
-- HelperMudGone (issue 5060): mud a helper takes off during the player's own wash is still gone when the wash screen
-- closes. The real WashScreenController hides Jo's cat, the real HelperMudController takes its mud off as the bar
-- fills, and the screen closes. It fails (a script error, which the gate counts) when mud that went shows again, when
-- mud that is still due does not come back, or when the cat's fur stays hidden. Nothing is drawn.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SpaLayout = h.UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local WashCamera = h.UIShim.require(CLIENT .. "Effects.WashCamera")
local WashView = h.UIShim.require(CLIENT .. "Spa.WashView")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local REASON = "helperMudGoneScene"
local SWITCHES = { "helperMud", "washView", "washScreen", "washSolo", "washSeal", "washStage" }
local plots: Folder? = nil -- one folder for every run: the controller watches the one it finds at its start

local function fail(what)
	error("HelperMudGone: " .. what, 0)
end

local function part(name, parent)
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.CanQuery = false -- as every figure in the spa
	made.Transparency = 0
	made.LocalTransparencyModifier = 0
	made.Size = Vector3.one
	made.CFrame = SpaLayout.slotTubSpot(1) * CFrame.new(9, 2, 0) -- in the wash room, away from the player's tub
	made.Parent = parent
	return made
end

local function seen(item)
	return item.Transparency < 1 and item.LocalTransparencyModifier < 1
end

-- A cat with a level 1 and a level 2 patch, and its fur.
local function helperCat()
	local cat = Instance.new("Model")
	cat.Name = "WorkerCat_Jo"
	cat:SetAttribute("DirtLevel", 2)
	cat:SetAttribute("Worker", "Jo")
	cat:SetAttribute("WorkerProgress", 0)
	local mud = {}
	for level = 1, 2 do
		local patch = Instance.new("Model")
		patch.Name = `Cat_Mud9{level}`
		patch:SetAttribute("DirtLevel", level)
		mud[level] = part("Mud", patch)
		patch.Parent = cat
	end
	local fur = part("Body", cat)
	cat.Parent = plots
	h.UIShim.advance(0.2)
	return cat, mud, fur
end

-- One wash of the player's own; the helper's bar goes from `before` (as it opens) to `during`.
local function wash(before, during, left)
	local cat, mud, fur = helperCat()
	cat:SetAttribute("WorkerProgress", before)
	WashView.set(REASON, true)
	h.UIShim.advance(1.5)
	if seen(fur) then
		fail("the wash screen did not hide the helper's cat, so this scene proves nothing")
	end
	cat:SetAttribute("WorkerProgress", during)
	h.UIShim.advance(1)
	WashView.set(REASON, false)
	h.UIShim.advance(1.5)
	if not seen(fur) then
		fail("the helper's cat is still hidden after the wash")
	end
	for level, piece in mud do
		if seen(piece) ~= (level <= left) then
			fail(
				`bar {before} to {during}: level {level} mud {if seen(piece)
					then "is back"
					else "is gone"}`
			)
		end
	end
	cat:Destroy()
end

local function run()
	local methods = h.UIShim.world.internals.methods
	local own = {
		GetPartBoundsInBox = function()
			return {}
		end,
		BindToRenderStep = function() end,
		UnbindFromRenderStep = function() end,
	}
	local before = {}
	for name, fn in own do
		before[name] = methods[name]
		methods[name] = fn
	end
	local street = workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if street then
		street.Parent = nil
	end
	local enter = WashCamera.enter
	WashCamera.enter = function()
		return {
			exit = function(done)
				if done then
					done()
				end
			end,
			destroy = function() end,
			moveTo = function() end,
			steer = function()
				return true
			end,
		}
	end
	local switches = {}
	for _, name in SWITCHES do
		switches[name] = ReplicatedStorage:GetAttribute("LiveFlag_" .. name)
		ReplicatedStorage:SetAttribute("LiveFlag_" .. name, true)
	end
	local ok, why = pcall(function()
		if plots == nil then
			local folder = Instance.new("Folder")
			folder.Name = SpaLayout.PLOTS_FOLDER
			folder.Parent = workspace
			plots = folder
			h.UIShim.require(CLIENT .. "Controllers.WashScreenController").Start()
			h.UIShim.require(CLIENT .. "Controllers.HelperMudController").Start()
		else
			plots.Parent = workspace
		end
		wash(0, 0.9, 0) -- all of the mud goes during the wash
		wash(0, 0.6, 1) -- only the top level does
		wash(0.6, 0.9, 0) -- one step before it, one during it
	end)
	WashView.set(REASON, false)
	ReplicatedStorage:SetAttribute("LiveFlag_washScreen", false) -- the controller lets go of the view
	h.UIShim.advance(0.5)
	for _, name in SWITCHES do
		ReplicatedStorage:SetAttribute("LiveFlag_" .. name, switches[name])
	end
	-- the controllers stay started for every scene after this one, so a method the test world lacks keeps its stand-in
	for name in own do
		methods[name] = before[name] or methods[name]
	end
	WashCamera.enter = enter
	if plots then
		plots:ClearAllChildren()
		plots.Parent = nil
	end
	if street then
		street.Parent = workspace
	end
	if not ok then
		error(why, 0)
	end
end

return {
	scenes = {
		{ "HelperMudGone", run },
	},
}
