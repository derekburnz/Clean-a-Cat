--!nocheck
-- TapArrow (issue 3918, switch tapArrow): the arrows over the bow on the table and over the photo camera are the game's
-- arrow picture and never outlive their step. Each scene puts the thing up as ScrubController does, checks its arrow
-- shows and goes while the player is out of the wash view, ends the step with no drag and no tap (as Give up does: the tap box stops taking taps), and fails (a script
-- error, which the gate counts) when an arrow is left.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SPA = "StarterPlayer.StarterPlayerScripts.Client.Spa."
local BowTable = h.UIShim.require(SPA .. "BowTable")
local PhotoTap = h.UIShim.require(SPA .. "PhotoTap")
local WashView = h.UIShim.require(SPA .. "WashView")
local BowTableRules = h.UIShim.require("ReplicatedStorage.Shared.BowTableRules")

local function flags()
	h.hud(true)
	h.flag("tapArrow", true)
	h.flag("bowTable", true)
	h.flag("bowTableSeen", true)
	h.flag("bowShow", true)
	h.flag("bowPoint", true)
	h.flag("washView", true)
end

-- The scene has no wash camera, so it says itself whether the player is in the wash view (true, as at the tub).
local inView = true
local function watched(body)
	return function()
		if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_calmTips") then
			return -- dev's switch state: calmTips (issue 5341) replaced this, scene CalmTips; the other sizes check it
		end
		local real = WashView.active
		WashView.active = function()
			return inView
		end
		inView = true
		local ok, why = pcall(body)
		WashView.active = real
		if not ok then
			error(why, 0)
		end
	end
end

local function block(name, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(1, 1, 1)
	part.Parent = parent
	return part
end

local function arrows(root)
	local out = {}
	for _, piece in root:GetDescendants() do
		if piece:IsA("BillboardGui") and piece:FindFirstChild("IconBox") and piece.Enabled then
			table.insert(out, piece)
		end
	end
	return #out
end

local function expect(label, root, count)
	local seen = arrows(root)
	if seen ~= count then
		error(`tapArrow: {seen} arrows {label}, not {count}`)
	end
end

-- The player walks off with the step not done, then comes back.
local function walkOff(folder)
	inView = false
	h.UIShim.advance(0.3)
	expect("with the player out of the wash view", folder, 0)
	inView = true
	h.UIShim.advance(0.3)
	expect("back in the wash view", folder, 1)
end

local function bow()
	flags()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local madeAssets = assets == nil
	if assets == nil then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = ReplicatedStorage
	end
	local madeTable = nil
	if assets:FindFirstChild(BowTableRules.ASSET) == nil then
		madeTable = Instance.new("Model")
		madeTable.Name = BowTableRules.ASSET
		local top = block("Top", madeTable)
		madeTable.PrimaryPart = top
		local spot = Instance.new("Attachment")
		spot.Name = BowTableRules.spotName(1, 1)
		spot.Parent = top
		madeTable.Parent = assets
	end
	local folder = Instance.new("Folder")
	folder.Name = "TapArrowScene"
	folder.Parent = workspace
	local button = block("BowButton", folder)
	button.CanQuery = true
	local look = Instance.new("Model")
	look.Name = "Look"
	look.PrimaryPart = block("Bow", look)
	look.Parent = button
	local held = BowTable.hold(button, 1, 1, CFrame.new(), function(part, at)
		part.CFrame = at
		look:PivotTo(at)
	end)
	if not held then
		error("tapArrow: the bow did not sit on the table")
	end
	h.UIShim.advance(0.3)
	expect("over the bow to grab", folder, 1)
	walkOff(folder)
	button.CanQuery = false -- Give up: ScrubController hides the bow
	h.UIShim.advance(0.3)
	expect("after the bow step ended", folder, 0)
	folder:Destroy()
	if madeTable then
		madeTable:Destroy()
	end
	if madeAssets then
		assets:Destroy()
	end
end

local function photo()
	flags()
	local folder = Instance.new("Folder")
	folder.Name = "TapArrowScene"
	folder.Parent = workspace
	local target = block("Camera", folder)
	target.CanQuery = true
	PhotoTap.show(target, nil)
	h.UIShim.advance(0.3)
	expect("over the photo camera", folder, 1)
	walkOff(folder)
	target.CanQuery = false -- the photo was taken, or the cat given up
	h.UIShim.advance(0.3)
	expect("after the photo step ended", folder, 0)
	folder:Destroy()
end

return {
	scenes = {
		{ "TapArrowBow", watched(bow) },
		{ "TapArrowPhoto", watched(photo) },
	},
}
