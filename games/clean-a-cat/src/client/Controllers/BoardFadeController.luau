--!strict
-- BoardFadeController: a board that stands between the camera and the player turns see-through (switch boardFade,
-- issue 1687; the rules and the reason are in Shared/BoardFadeRules). It looks ten times a second at the props the
-- wash screen also hides (Spa/BoardProp's boards, marked WashScreenRules.HIDE_ATTRIBUTE, straight under Workspace).
--
-- It only ever writes a part or decal that is not fully hidden: a shelf item BoardProp.showDisplay hid, and a board
-- the wash screen has hidden, read 1 and are left alone. Nothing is fired and nothing is saved.
--
-- A part, decal or title added under a board later (a shelf item made after the board) joins it as it arrives. A
-- faded board's root carries BoardFadeRules.FADED_ATTRIBUTE, which BuildBoardController reads to take its "come
-- back" line off: that line is a BillboardGui on the bell, which cannot fade and whose Enabled is that controller's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardFadeRules = require(Shared:WaitForChild("BoardFadeRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WashScreenRules = require(Shared:WaitForChild("WashScreenRules"))

local BoardFadeController = {}

type Prop = {
	level: number, -- the see-through level last written, 0 when solid
	looks: { Instance }, -- its parts and decals
	titles: { SurfaceGui }, -- its title screens: a SurfaceGui cannot fade, so it is off while the board is faded
	titlesOff: boolean, -- this controller turned the titles off, so it alone turns them back on
}

local props: { [PVInstance]: Prop } = {}

local function track(child: Instance)
	if
		not child:IsA("PVInstance")
		or props[child :: PVInstance] ~= nil
		or child:GetAttribute(WashScreenRules.HIDE_ATTRIBUTE) ~= true
	then
		return
	end
	local looks: { Instance } = {}
	local titles: { SurfaceGui } = {}
	local function take(item: Instance)
		if item:IsA("BasePart") or item:IsA("Decal") then
			table.insert(looks, item)
		elseif item:IsA("SurfaceGui") then
			table.insert(titles, item :: SurfaceGui)
		end
	end
	take(child)
	for _, item in child:GetDescendants() do
		take(item)
	end
	local prop: Prop = { level = 0, looks = looks, titles = titles, titlesOff = false }
	props[child :: PVInstance] = prop
	-- what arrives later: a part is written at the next look; a title that arrives on a faded board goes off now
	child.DescendantAdded:Connect(function(item: Instance)
		take(item)
		if prop.titlesOff and item:IsA("SurfaceGui") then
			(item :: SurfaceGui).Enabled = false
		end
	end)
end

-- The prop's box: its middle and half its size, with PAD round it.
local function boxOf(root: PVInstance): (CFrame, Vector3)
	local pad = Vector3.one * BoardFadeRules.PAD
	if root:IsA("Model") then
		local at, size = (root :: Model):GetBoundingBox()
		return at, size / 2 + pad
	end
	local part = root :: BasePart
	return part.CFrame, part.Size / 2 + pad
end

local function write(root: PVInstance, prop: Prop, level: number)
	for _, item in prop.looks do
		local look = item :: any
		local now: number = look.LocalTransparencyModifier
		if now < 1 and now ~= level then
			look.LocalTransparencyModifier = level
		end
	end
	local off = level > 0
	if off ~= prop.titlesOff then
		prop.titlesOff = off
		for _, title in prop.titles do
			title.Enabled = not off
		end
		root:SetAttribute(BoardFadeRules.FADED_ATTRIBUTE, if off then true else nil)
	end
	prop.level = level
end

local function look()
	local on = LiveFlags.isOn(BoardFadeRules.FLAG)
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local body = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local from: Vector3? = if on and camera then camera.CFrame.Position else nil
	local to: Vector3? = if body and body:IsA("BasePart") then (body :: BasePart).Position else nil
	for root, prop in props do
		if root.Parent ~= Workspace then
			props[root] = nil -- gone with its plot; its parts go with it
			continue
		end
		local inTheWay = false
		if from and to then
			local at, half = boxOf(root)
			inTheWay =
				BoardFadeRules.crosses(at:PointToObjectSpace(from), at:PointToObjectSpace(to), half)
		end
		-- written at every look, changed or not: the wash screen puts a part back as it found it, and a shelf item
		-- shown while the board is faded starts solid. A look reads each part once, so it stays cheap.
		write(root, prop, BoardFadeRules.next(prop.level, inTheWay))
	end
end

function BoardFadeController.Init(_controllers: { [string]: any }) end

function BoardFadeController.Start()
	for _, child in Workspace:GetChildren() do
		track(child)
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		task.defer(track, child) -- the mark and the parts are there a moment after the board is parented
	end)
	task.spawn(function()
		while true do
			task.wait(BoardFadeRules.LOOK_SECONDS)
			look()
		end
	end)
end

return BoardFadeController
