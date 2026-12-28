--!strict
-- PlotController: the street is look only (#88). Other players' spas get an invisible wall around them on this
-- client only, so this player can walk the street and look in through the open fronts and windows but not walk
-- in. It is a comfort rule, not security: the server already checks every action against the acting player's
-- own plot (SpaLayout.spot(name, player)). Has no effect while the street (`spaPlot`) is off.
-- With the switch `visitSpas` (issue 4692) those walls are gone: every spa with an owner can be walked into, and only
-- a spa nobody has stays shut, by a solid piece in each doorway where its shut doors are drawn (VisitRules.barrier).
-- Who has which plot is looked at every CHECK_SECONDS, only while the switch is on. The older switch `spaVisitors`,
-- off, took every wall away.
-- Each wall is a hollow ring of four thin sides on the edge of the plot's box, never a solid block: a character
-- that is inside another plot when the walls go up (the shared spawn sits in plot 1, and a slot change leaves the
-- old walls up for a moment) stands on the floor until the server moves it, instead of being pushed out of a
-- solid part and through the floor (#169).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))

local CHECK_SECONDS = 0.5
local WALL_EXTRA_HEIGHT = 40 -- well above a jump, so nobody stands on top
local WALL_THICKNESS = 1
local FOLDER_NAME = "VisitorWalls"

local PlotController = {}

local walls: Folder? = nil
local stands = "" -- which barrier each plot has now, a word a slot
local watching = false

local function clear()
	local folder = walls
	walls = nil
	stands = ""
	if folder then
		folder:Destroy()
	end
end

local function addWall(folder: Folder, name: string, size: Vector3, frame: CFrame)
	local wall = Instance.new("Part")
	wall.Name = name
	wall.Anchored = true
	wall.CanCollide = true
	wall.CanQuery = false
	wall.CanTouch = false
	wall.CastShadow = false
	wall.Transparency = 1
	wall.Size = size
	wall.CFrame = frame
	wall.Parent = folder
end

local function addRing(folder: Folder, slot: number, plot: Model)
	local cframe, size = plot:GetBoundingBox()
	local height = size.Y + WALL_EXTRA_HEIGHT
	local y = WALL_EXTRA_HEIGHT / 2
	local inX = size.X / 2 - WALL_THICKNESS / 2
	local inZ = size.Z / 2 - WALL_THICKNESS / 2
	-- Front and back span the full width; the two sides fit between them. All sit inside the box, so a
	-- neighbour's ring never reaches into this player's own plot.
	local across = Vector3.new(size.X, height, WALL_THICKNESS)
	local along = Vector3.new(WALL_THICKNESS, height, size.Z - 2 * WALL_THICKNESS)
	addWall(folder, `Wall{slot}Front`, across, cframe * CFrame.new(0, y, -inZ))
	addWall(folder, `Wall{slot}Back`, across, cframe * CFrame.new(0, y, inZ))
	addWall(folder, `Wall{slot}Left`, along, cframe * CFrame.new(-inX, y, 0))
	addWall(folder, `Wall{slot}Right`, along, cframe * CFrame.new(inX, y, 0))
end

-- What each plot needs now, by slot.
local function plan(): { string }
	local mine = SpaLayout.slotOf()
	local taken: { [number]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		if slot then
			taken[slot] = true
		end
	end
	local out: { string } = {}
	for slot = 1, SpaLayout.PLOT_COUNT do
		local kind = VisitRules.barrier(
			LiveFlags.isOn,
			slot == mine,
			taken[slot] == true,
			SpaLayout.inside()
		)
		-- a plot whose model has not arrived yet gets its wall at a later look
		out[slot] = if SpaLayout.plotModel(slot) then kind else "none"
	end
	return out
end

local function draw(wanted: { string })
	clear()
	stands = table.concat(wanted, " ")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for slot, kind in wanted do
		local plot = SpaLayout.plotModel(slot)
		if kind == "ring" and plot then
			addRing(folder, slot, plot :: Model)
		elseif kind == "doors" then
			local frame = SpaLayout.slotFrame(slot)
			for _, door in VisitRules.DOORWAYS do
				addWall(
					folder,
					`Door{slot}{door.name}`,
					door.size,
					frame * CFrame.new(door.position)
				)
			end
		end
	end
	folder.Parent = Workspace
	walls = folder
end

-- (visitSpas) Follows who comes and goes while the switch is on.
local function watch()
	if watching then
		return
	end
	watching = true
	task.spawn(function()
		while LiveFlags.isOn(VisitRules.WALK_IN_FLAG) do
			if SpaLayout.onPlot() then
				local wanted = plan()
				if table.concat(wanted, " ") ~= stands then
					draw(wanted)
				end
			end
			task.wait(CHECK_SECONDS)
		end
		watching = false
	end)
end

local function refresh()
	clear()
	if SpaLayout.onPlot() then
		draw(plan())
	end
	if LiveFlags.isOn(VisitRules.WALK_IN_FLAG) then
		watch()
	end
end

function PlotController.Init(_controllers: { [string]: any }) end

function PlotController.Start()
	for _, flag in { VisitRules.WALK_IN_FLAG, VisitRules.OLD_WALK_IN_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	SpaLayout.changed(function()
		-- The old walls may stand around this player's new plot: take them down now. The plots replicate after
		-- the attribute, so wait for them before drawing again.
		clear()
		task.delay(1, refresh)
	end)
	task.delay(1, refresh)
end

return PlotController
