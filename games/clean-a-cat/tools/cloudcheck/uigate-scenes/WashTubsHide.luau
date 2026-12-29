--!nocheck
-- WashTubsHide (issue 4687, switch washTubsHide; Derek 2026-12-25: "helpers tubs /helpers tubs cats showing in corner
-- of minigame"): the real WashScreenController's room on each of the town ring's six plots, with Jo's, Lou's and Sam's
-- wash stands where the game puts them (SpaLayout) and a cat in each. It fails (a script error, which the gate counts)
--   * switch on: when a part of a stand, of a cat in one, or of a prop in one of the room's back corners still shows
--     while the wash is up, when one that loads during the wash does, when the player's own tub is hidden, or when
--     anything is still hidden after the wash
--   * switch off: when Lou's stand does not show on the turned plots (the fault as Derek saw it: the switch is the
--     rollback, and this is the proof that the scene can fail)
-- Both states are tried at every size: a switch dev has on is set past the gate's pin, and put back after.
-- The stands are the main pieces of Model-Agent's CleanACat_Station_WashStandLou as plain boxes, and the fake Roblox
-- has no part query and no render steps, so this scene brings them. Studio stays the judge of the real models. Nothing is drawn.
-- WashLight (issue 5253, switch washLight): a wash with a full street of figures and loose parts. It fails when half a
-- second of it looks at each part more than MOST_LOOKS times with the switch on, when it does not without (the proof
-- that it can fail), or when a figure shows: at the start, right after other code clears its fade, or one that comes
-- during the wash.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SpaLayout = h.UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local WashScreenRules = h.UIShim.require("ReplicatedStorage.Shared.WashScreenRules")
local WorkerRules = h.UIShim.require("ReplicatedStorage.Shared.WorkerRules")
local WashCamera = h.UIShim.require(CLIENT .. "Effects.WashCamera")
local WashView = h.UIShim.require(CLIENT .. "Spa.WashView")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local REASON = "washTubsHideScene"
local SWITCHES = {
	"washView",
	"washScreen",
	"washSolo",
	"washClear",
	"washSeal",
	"washStage",
	"washGlide",
	"spaTidy",
	"noVipRoom",
}
-- the stand's body, a rim piece, the tap, the foam, the topiary by it: size, then place in the stand's own frame
local STAND = {
	{ Vector3.new(3.9, 0.9, 3.9), Vector3.new(-0.7, 1.4, -0.9) },
	{ Vector3.new(0.5, 0.3, 1.1), Vector3.new(-2.5, 1.9, -0.9) },
	{ Vector3.new(0.5, 0.3, 1.1), Vector3.new(1.1, 1.9, -0.9) },
	{ Vector3.new(0.2, 0.8, 0.2), Vector3.new(-1.7, 2.5, 0.5) },
	{ Vector3.new(0.9, 0.5, 0.9), Vector3.new(-0.2, 2, -0.5) },
	{ Vector3.new(1.6, 1.6, 1.6), Vector3.new(-1.6, 2, 2.4) },
}
local CAT = { { Vector3.new(1.5, 2, 2), Vector3.new(-0.7, 2.8, -0.9) } }
local TUB = { { Vector3.new(5.6, 2, 5.6), Vector3.new(0, 1, 0) } }
local PROP = { { Vector3.new(1, 2, 1), Vector3.new(0, 1, 0) } }

local function switch(name, on)
	ReplicatedStorage:SetAttribute("LiveFlag_" .. name, on)
end

local function fail(what)
	error("washTubsHide: " .. what, 0)
end

local function build(name, at, pieces, parent, worker)
	local model = Instance.new("Model")
	model.Name = name
	if worker then
		model:SetAttribute(WorkerRules.WORKER_ATTRIBUTE, worker)
	end
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanQuery = true
		part.LocalTransparencyModifier = 0
		part.Size = piece[1]
		part.CFrame = at * CFrame.new(piece[2])
		part.Parent = model
	end
	model.Parent = parent
	return model
end

-- How many of its parts show; with `tub` (the wash's spot) only those inside the room's walls count.
local function shown(model, tub)
	local n = 0
	for _, part in model:GetDescendants() do
		if
			part:IsA("BasePart")
			and part.LocalTransparencyModifier < 1
			and (
				tub == nil
				or WashScreenRules.inRoom(
					WashScreenRules.turned(part.Position, tub.Position, tub.LookVector),
					tub.Position
				)
			)
		then
			n += 1
		end
	end
	return n
end

-- Workspace:GetPartBoundsInBox as Roblox answers it, near enough: each part's box in the asked box's own axes.
local function inBox(_, frame, size, params)
	local found = {}
	for _, part in workspace:GetDescendants() do
		if not part:IsA("BasePart") or part.CanQuery == false then
			continue
		end
		local skip = false
		for _, out in params.FilterDescendantsInstances do
			skip = skip or part == out or part:IsDescendantOf(out)
		end
		if skip then
			continue
		end
		local at = frame:ToObjectSpace(part.CFrame)
		local half = part.Size / 2
		local x, y, z = at.XVector * half.X, at.YVector * half.Y, at.ZVector * half.Z
		local function meets(axis)
			local reach = math.abs(x[axis]) + math.abs(y[axis]) + math.abs(z[axis])
			return math.abs(at.Position[axis]) <= size[axis] / 2 + reach
		end
		if meets("X") and meets("Y") and meets("Z") then
			table.insert(found, part)
		end
	end
	return found
end

-- RunService's render steps, which the fake Roblox leaves out: the room hides again what it hid on one of them.
local steps = {}
local function unbind(_, name)
	if steps[name] then
		steps[name]:Disconnect()
		steps[name] = nil
	end
end
local function bind(_, name, _priority, fn)
	unbind(nil, name)
	steps[name] = game:GetService("RunService").RenderStepped:Connect(fn)
end

local function fakeEnter()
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

local function wash(slot, on)
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slot)
	local plots = Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	local plot = Instance.new("Model")
	plot.Name = `Plot{slot}`
	plot.Parent = plots
	local folder = Instance.new("Folder")
	folder.Name = WorkerRules.FOLDER
	folder.Parent = plot
	plots.Parent = workspace
	local tubSpot = SpaLayout.slotTubSpot(slot)
	local tub = build("OwnTub", tubSpot, TUB, plot)
	local stands = {}
	for _, id in WorkerRules.IDS do
		local spot = SpaLayout.slotSpot(WorkerRules.WORKERS[id].spot, slot)
		stands[id] = build(id, spot, STAND, folder, id)
		build(`WorkerCat_{id}`, spot, CAT, stands[id], id)
	end
	local props = {}
	for _, x in { -11.5, 11.5 } do
		local spot = SpaLayout.slotFrame(slot)
			* CFrame.new(SpaLayout.plotSpot("SpotTub").position + Vector3.new(x, 0, 11.5))
		table.insert(props, build("Prop", spot, PROP, plot))
	end
	local ok, why = pcall(function()
		WashView.set(REASON, true)
		h.UIShim.advance(1.5)
		if workspace:FindFirstChild("CleanACat_WashRoom") == nil then
			fail(`plot {slot}: no wash room came up`)
		end
		if shown(tub) == 0 then
			fail(`plot {slot}: the player's own tub is hidden`)
		end
		if on then
			for id, stand in stands do
				if shown(stand) > 0 then
					fail(`plot {slot}: {shown(stand)} parts of {id}'s stand show in the wash`)
				end
			end
			for _, prop in props do
				if shown(prop) > 0 then
					fail(`plot {slot}: a prop in a back corner of the room shows in the wash`)
				end
			end
			-- a helper starts a cat during the wash
			local spot = SpaLayout.slotSpot(WorkerRules.WORKERS.Lou.spot, slot)
			local late = build("WorkerCat_Lou", spot, CAT, stands.Lou, "Lou")
			h.UIShim.advance(0.05)
			if shown(late) > 0 then
				fail(`plot {slot}: a cat put in Lou's stand during the wash shows`)
			end
		else
			local turned = math.abs(math.sin(select(2, SpaLayout.slotPose(slot, true)))) > 0.1
			local seen = shown(stands.Lou, tubSpot)
			if (seen > 0) ~= turned then
				fail(`plot {slot}, switch off: {seen} parts of Lou's stand show`)
			end
		end
		WashView.set(REASON, false)
		h.UIShim.advance(1.5)
		if workspace:FindFirstChild("CleanACat_WashRoom") then
			fail(`plot {slot}: the wash room is still up after the wash`)
		end
		for _, part in plots:GetDescendants() do
			if part:IsA("BasePart") and part.LocalTransparencyModifier ~= 0 then
				fail(`plot {slot}: a part of {part.Parent.Name} is still hidden after the wash`)
			end
		end
	end)
	WashView.set(REASON, false)
	h.UIShim.advance(1)
	plots:Destroy()
	if not ok then
		error(why, 0)
	end
end

local ATTRIBUTES = {
	SpaLayout.PLACED_ATTRIBUTE,
	SpaLayout.BIG_ATTRIBUTE,
	SpaLayout.INSIDE_ATTRIBUTE,
	SpaLayout.RING_ATTRIBUTE,
}
local started = false

local MOST_LOOKS = 10 -- at one part in half a second; every frame is 30 or more

local function crowd(on)
	switch("washLight", on)
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)
	local plots = Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	local plot = Instance.new("Model")
	plot.Name = "Plot1"
	plot.Parent = plots
	plots.Parent = workspace
	local spot = SpaLayout.slotTubSpot(1)
	local body = {}
	for index = 1, 20 do
		body[index] = { Vector3.one, Vector3.new(0, index / 4, 0) }
	end
	local figures, count = {}, 0
	local function figure(name, away, parent)
		local model = build(name, spot * CFrame.new(away, 0, 4), body, parent)
		for _, part in model:GetChildren() do
			part.CanQuery = false
		end
		count += #body
		table.insert(figures, model)
		return model
	end
	for index = 1, 8 do
		figure(`CleanACat_NPC_Test{index}`, index * 6, plot)
	end
	figure("CleanACat_Cat_Test", 5, workspace)
	local looks = 0
	local methods = h.UIShim.world.internals.methods
	local descends = methods.IsDescendantOf
	local ok, why = pcall(function()
		WashView.set(REASON, true)
		h.UIShim.advance(1.5)
		if workspace:FindFirstChild("CleanACat_WashRoom") == nil then
			fail("washLight: no wash room came up")
		end
		local function allHidden(when)
			for _, model in figures do
				if shown(model) > 0 then
					fail(`washLight {on}: {shown(model)} parts of {model.Name} show {when}`)
				end
			end
		end
		allHidden("in the wash")
		methods.IsDescendantOf = function(...)
			looks += 1
			return descends(...)
		end
		h.UIShim.advance(0.5)
		methods.IsDescendantOf = descends
		if (looks / count > MOST_LOOKS) == on then
			fail(`washLight {on}: {looks} looks at {count} parts in half a second`)
		end
		for _, part in figures[1]:GetChildren() do
			part.LocalTransparencyModifier = 0 -- a carry's fade in, a figure's show
		end
		h.UIShim.advance(1 / 60)
		allHidden("a frame after other code cleared its fade")
		figure("CleanACat_NPC_Late", 3, plot)
		h.UIShim.advance(0.05)
		allHidden("just after one came")
	end)
	methods.IsDescendantOf = descends
	WashView.set(REASON, false)
	h.UIShim.advance(1.5)
	local still = 0
	for _, model in figures do
		still += #model:GetChildren() - shown(model)
		model:Destroy()
	end
	plots:Destroy()
	if not ok then
		error(why, 0)
	end
	if still > 0 then
		fail(`washLight {on}: {still} parts are still hidden after the wash`)
	end
end

local function run(body)
	local methods = h.UIShim.world.internals.methods
	local enter = WashCamera.enter
	local everyPiece = h.UIShim.everyPiece
	h.UIShim.everyPiece = true -- every part of a model that loads is named, as on Roblox
	local own = {
		GetPartBoundsInBox = inBox,
		BindToRenderStep = bind,
		UnbindFromRenderStep = unbind,
		GetPlayerFromCharacter = function() end, -- no figure here is a player
	}
	local before = {}
	for name, fn in own do
		before[name] = methods[name]
		methods[name] = fn
	end
	local slotWas = player:GetAttribute(SpaLayout.SLOT_ATTRIBUTE)
	local was = {}
	for _, name in ATTRIBUTES do
		was[name] = ReplicatedStorage:GetAttribute(name)
	end
	local street = workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if street then
		street.Parent = nil
	end
	WashCamera.enter = fakeEnter
	local names = { "helperRow", "washTubsHide", "washLight", table.unpack(SWITCHES) }
	local switches = {}
	for _, name in names do
		switches[name] = ReplicatedStorage:GetAttribute("LiveFlag_" .. name)
	end
	for _, name in SWITCHES do
		switch(name, true)
	end
	switch("helperRow", false)
	for _, name in ATTRIBUTES do
		ReplicatedStorage:SetAttribute(name, true)
	end
	local ok, why = pcall(function()
		if not started then
			started = true
			h.UIShim.require(CLIENT .. "Controllers.WashScreenController").Start()
		end
		body()
	end)
	switch("washScreen", false) -- the controller lets go of the view
	h.UIShim.advance(0.5)
	for _, name in names do
		switch(name, switches[name])
	end
	for name in own do
		methods[name] = before[name]
	end
	WashCamera.enter = enter
	h.UIShim.everyPiece = everyPiece
	for _, name in ATTRIBUTES do
		ReplicatedStorage:SetAttribute(name, was[name])
	end
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slotWas)
	if street then
		street.Parent = workspace
	end
	if not ok then
		error(why, 0)
	end
end

return {
	scenes = {
		{
			"WashTubsHide",
			function()
				run(function()
					for _, on in { false, true } do
						switch("washTubsHide", on)
						for slot = 1, 6 do
							wash(slot, on)
						end
					end
				end)
			end,
		},
		{
			"WashLight",
			function()
				run(function()
					crowd(false)
					crowd(true)
				end)
			end,
		},
	},
}
