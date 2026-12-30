--!nocheck
-- WashShow (issue 5237, switch washShow; Derek 2026-12-29: "show the players cat that they are washing in tub while they
-- are working on it so that they don't just look idly standing to other people"): the real WashShowController with a
-- real cat, on both ends. First this device's own player washes: it must tell the server each change once, and draw
-- nothing. Then another player washes in the next spa: their cat must sit in their tub's seat, lose its mud, get foam
-- and lose it again, with one bar over it that fills, and their arms must move. It fails (a script error, which the gate
-- counts) when any of that is missing, when a piece is left behind after the wash, the next cat, the player leaving,
-- the camera far off, a friend's wash, the owner's view of a wash or the switch going off, or when the foam is more
-- than MOST_FOAM parts.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local WashShowController = UIShim.require(CLIENT .. "Controllers.WashShowController")
local WorkerBar = UIShim.require(CLIENT .. "Effects.WorkerBar")
local Rules = UIShim.require("ReplicatedStorage.Shared.WashShowRules")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")

local CAT = "CleanACat_Cat_Muffin_Dirty_Sit"
local MOST_FOAM = 24
local PLACED = {
	SpaLayout.PLACED_ATTRIBUTE,
	SpaLayout.INSIDE_ATTRIBUTE,
	SpaLayout.BIG_ATTRIBUTE,
	SpaLayout.RING_ATTRIBUTE,
}
local started = false
local washing = nil -- what ScrubController.watched answers

local function fail(what)
	error("washShow: " .. what, 0)
end

local function switch(on)
	ReplicatedStorage:SetAttribute(`LiveFlag_{Rules.FLAG}`, on)
end

local function count(root, test)
	local n = 0
	for _, item in root:GetDescendants() do
		if test(item) then
			n += 1
		end
	end
	return n
end

local function drawn()
	local folder = workspace:FindFirstChild("WashShows")
	local shows = if folder then folder:GetChildren() else {}
	if #shows > 1 then
		fail(`{#shows} cats are drawn`)
	end
	return shows[1]
end

local function catOf(show)
	return show:FindFirstChildOfClass("Model")
end

local function mud(show)
	return count(catOf(show), function(item)
		return item:IsA("Model") and string.find(item.Name, "_Mud%d+$") ~= nil
	end)
end

local function foam(show)
	return count(show, function(item)
		return item.Name == "CleanACat_Fx_FoamClump"
	end)
end

local function bars(show)
	return count(show, function(item)
		return item.Name == "CleanACat_Fx_WorkerBar"
	end)
end

-- a plain R15 figure's upper body
local function figure(at)
	local model = Instance.new("Model")
	local parts = {}
	for name, size in
		{
			HumanoidRootPart = Vector3.new(2, 2, 1),
			LowerTorso = Vector3.new(2, 0.4, 1),
			UpperTorso = Vector3.new(2, 1.6, 1),
			Head = Vector3.new(1.2, 1.2, 1.2),
			LeftUpperArm = Vector3.new(1, 1.2, 1),
			LeftLowerArm = Vector3.new(1, 1.1, 1),
			RightUpperArm = Vector3.new(1, 1.2, 1),
			RightLowerArm = Vector3.new(1, 1.1, 1),
		}
	do
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame, part.Anchored = name, size, at, true
		part.Parent = model
		parts[name] = part
	end
	local motors = {}
	for _, pair in
		{
			{ "LowerTorso", "UpperTorso" },
			{ "UpperTorso", "Head" },
			{ "UpperTorso", "LeftUpperArm" },
			{ "UpperTorso", "RightUpperArm" },
			{ "LeftUpperArm", "LeftLowerArm" },
			{ "RightUpperArm", "RightLowerArm" },
		}
	do
		local motor = Instance.new("Motor6D")
		motor.Part0, motor.Part1 = parts[pair[1]], parts[pair[2]]
		motor.C0, motor.C1, motor.Transform = CFrame.identity, CFrame.identity, CFrame.identity
		motor.Parent = parts[pair[2]]
		motors[pair[2]] = motor
	end
	return model, motors
end

local function raised(motor)
	local x = motor.Transform:ToEulerAnglesXYZ()
	return math.deg(x)
end

local function body(other, camera, sent)
	local function show(id, dirt, done, clean, foamed)
		other:SetAttribute(
			Rules.ATTRIBUTE,
			Rules.pack({
				id = id,
				asset = CAT,
				dirt = dirt,
				done = done,
				clean = clean,
				foam = foamed,
			})
		)
		UIShim.advance(1.2)
		return drawn()
	end
	local function none(when)
		UIShim.advance(1.2)
		if drawn() then
			fail("a cat is still drawn: " .. when)
		end
	end
	local function near()
		camera.CFrame = SpaLayout.slotTubSpot(2) * CFrame.new(0, 7, 14)
	end

	-- this device washes
	local plan = { "bath", "brushLast" }
	local states = {
		{ "dirty", nil, 0, "0 0 0" },
		{ "dirty", "scrub", 0.5, "2 2 0" },
		{ "dirty", "scrub", 0.55, "2 2 0" },
		{ "bath", nil, 0, "4 4 0" },
		{ "bath", "lather", 1, "6 4 4" },
		{ "bath", nil, 0, "4 4 4" },
		{ "bath", "rinse", 0.5, "7 4 2" },
	}
	local want = {}
	for _, state in states do
		washing = { stage = state[1], plan = plan, bar = state[2], fill = state[3] }
		UIShim.advance(1.2)
		if want[#want] ~= state[4] then
			table.insert(want, state[4])
		end
	end
	if table.concat(sent, ", ") ~= table.concat(want, ", ") then
		fail(`told the server {table.concat(sent, ", ")}, not {table.concat(want, ", ")}`)
	end
	Players.LocalPlayer:SetAttribute(
		Rules.ATTRIBUTE,
		Rules.pack({ id = 1, asset = CAT, dirt = 3, done = 7, clean = 4, foam = 2 })
	)
	camera.CFrame = SpaLayout.slotTubSpot(1) * CFrame.new(0, 7, 14)
	none("the player's own wash")
	Players.LocalPlayer:SetAttribute(Rules.ATTRIBUTE, nil)
	washing = nil

	-- the neighbour washes
	near()
	none("nobody washes")
	local model, motors = figure(SpaLayout.slotTubSpot(2) * CFrame.new(0, 3, 4))
	model.Parent = workspace
	other.Character = model
	local scene = show(5, 3, 0, 0, 0)
	if scene == nil then
		fail("no cat in the other player's tub")
	end
	local tub = ReplicatedStorage.Assets:FindFirstChild("CleanACat_Station_Tub")
	local seat = tub:FindFirstChild("CatSeat", true)
	local at = SpaLayout.slotTubSpot(2) * tub:GetPivot():ToObjectSpace(seat.WorldCFrame)
	local gap = (catOf(scene):GetPivot().Position - at.Position).Magnitude
	if gap > 0.3 then
		fail(`the cat sits {gap} studs off the tub's seat`)
	end
	local whole = mud(scene)
	if whole == 0 or foam(scene) > 0 then
		fail(`a new cat has {whole} mud and {foam(scene)} foam`)
	end
	if bars(show(5, 3, 2, 2, 0)) ~= 1 then
		fail("no bar over the cat")
	end
	local half = mud(scene)
	if half >= whole or half == 0 then
		fail(`half scrubbed, {half} of {whole} mud is left`)
	end
	-- over a whole rub: two looks alone can fall on the same angle, one on each side of the swing's end
	local low, high = math.huge, -math.huge
	for _ = 1, 8 do
		UIShim.advance(0.1)
		local left, right = raised(motors.LeftUpperArm), raised(motors.RightUpperArm)
		if left < 30 or right < 30 then
			fail(`the arms are not at the cat: {left} and {right} degrees up`)
		end
		low, high = math.min(low, left), math.max(high, left)
	end
	if high - low < 5 then
		fail(`the arms do not rub: {low} to {high} degrees up`)
	end
	show(5, 3, 5, 4, 2)
	local some = foam(scene)
	show(5, 3, 6, 4, 4)
	local full = foam(scene)
	if mud(scene) > 0 or some == 0 or full <= some or full > MOST_FOAM then
		fail(`in the bath: {mud(scene)} mud, {some} then {full} foam`)
	end
	show(5, 3, 9, 4, 0)
	if foam(scene) > 0 then
		fail(`rinsed, {foam(scene)} foam is left`)
	end
	if drawn() ~= scene then
		fail("the cat was built again in the middle of its wash")
	end
	-- he steps out: the arms come down, the cat stays
	model.HumanoidRootPart.CFrame *= CFrame.new(0, 0, 40)
	for _, motor in motors do
		motor.Transform = CFrame.identity
	end
	UIShim.advance(1)
	for _, motor in motors do
		motor.Transform = CFrame.identity
	end
	UIShim.advance(0.2)
	if raised(motors.LeftUpperArm) > 1 or drawn() == nil then
		fail("away from the tub the arms still rub, or the cat is gone")
	end
	if show(6, 4, 0, 0, 0) == scene or mud(drawn()) <= half then
		fail("the next cat is not a new, muddy one")
	end

	camera.CFrame = SpaLayout.slotTubSpot(2) * CFrame.new(0, 7, 400)
	none("the camera is far away")
	near()
	UIShim.advance(1.2)
	if drawn() == nil then
		fail("no cat with the camera back")
	end
	other:SetAttribute("FriendWash", 0.2)
	none("a friend washes there")
	other:SetAttribute("FriendWash", nil)
	local watched = Instance.new("Folder")
	watched.Name = "CleanACat_Fx_WatchedWash"
	watched:SetAttribute("Slot", 2)
	watched.Parent = workspace
	none("the owner watches that wash")
	watched:Destroy()
	UIShim.advance(1.2)
	if drawn() == nil then
		fail("no cat after the others let go of the tub")
	end
	other:SetAttribute(Rules.ATTRIBUTE, nil)
	none("the wash is over")
	show(7, 1, 0, 0, 0)
	switch(false)
	none("the switch is off")
	switch(true)
	UIShim.advance(1.2)
	if drawn() == nil then
		fail("no cat with the switch on again")
	end
	other.Parent = nil
	UIShim.fire(Players.PlayerRemoving, other)
	none("the player left")
	model:Destroy()
end

return {
	scenes = {
		{
			"WashShow",
			function()
				local kept = {}
				for _, name in PLACED do
					kept[name] = { ReplicatedStorage:GetAttribute(name) }
					ReplicatedStorage:SetAttribute(name, true)
				end
				local me = Players.LocalPlayer
				local slotWas = me:GetAttribute(SpaLayout.SLOT_ATTRIBUTE)
				local flagWas = ReplicatedStorage:GetAttribute(`LiveFlag_{Rules.FLAG}`)
				me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)
				local plots = Instance.new("Folder")
				plots.Name = SpaLayout.PLOTS_FOLDER
				for slot = 1, 2 do
					local plot = Instance.new("Model")
					plot.Name = `Plot{slot}`
					local floor = Instance.new("Part")
					floor.CFrame = SpaLayout.slotFrame(slot)
					floor.Parent = plot
					plot.Parent = plots
				end
				plots.Parent = workspace
				local other = Instance.new("Player")
				other.Name = "Neighbour"
				other:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 2)
				other.Parent = Players
				local camera = workspace.CurrentCamera
				local cameraWas = camera.CFrame
				local sent = {}
				local event = Remotes.event
				rawset(Remotes, "event", function(name)
					if name == Rules.REMOTE then
						return {
							FireServer = function(_, ...)
								table.insert(sent, table.concat({ ... }, " "))
							end,
						}
					end
					return event(name)
				end)
				switch(true)
				WorkerBar.start()
				if not started then
					started = true
					WashShowController.Init({
						ScrubController = {
							watched = function()
								return washing
							end,
						},
					})
					WashShowController.Start()
				end
				local ok, why = false, "the scene stopped part way, waiting for something"
				task.spawn(function()
					ok, why = pcall(body, other, camera, sent)
				end)
				washing = nil
				switch(false)
				UIShim.advance(1.2)
				rawset(Remotes, "event", event)
				camera.CFrame = cameraWas
				other:Destroy()
				plots:Destroy()
				me:SetAttribute(Rules.ATTRIBUTE, nil)
				me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slotWas)
				for name, value in kept do
					ReplicatedStorage:SetAttribute(name, value[1])
				end
				ReplicatedStorage:SetAttribute(`LiveFlag_{Rules.FLAG}`, flagWas)
				if not ok then
					error(why, 0)
				end
			end,
		},
	},
}
