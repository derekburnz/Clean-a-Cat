--!strict
-- StationTitle: the short name over a town station (StationTitleViewRules; stationLayout, issue 2567). A BillboardGui
-- made on this device only: white Fredoka One words with an ink outline on a soft ink pill, hung on the stand's
-- BangAnchor (or over its top), so it reads from across the square and never hides the sign's picture.
--
--   StationTitle.set(model, text)   shows `text` over `model`, or takes it away with nil
--   StationTitle.set(model, text, loud)  (freePetSign, issue 4054) `loud`: big gold words with an ink outline and no
--                                   pill, for the free pet sign while it holds a gift ("FREE PET!")
--   StationTitle.hudBoxes()         (switch signClear, issue 3894) the boxes of the HUD pieces a name keeps off
--   StationTitle.hide(model)        (switch teleportSpa, issue 4005) hides the model's name while a menu is open
--   StationTitle.keepClear(model, blocks)  hides or shows the model's name by where it stands on the screen
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReadyBangViewRules = require(Shared:WaitForChild("ReadyBangViewRules"))
local StationTitleViewRules = require(Shared:WaitForChild("StationTitleViewRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local StationTitle = {}

local TEXT_ATTRIBUTE = "TitleText"
local LOUD_INK = Color3.fromHex("662E37") -- the warm theme's berry brown: a world name is not under the theme's eye
local COVER = 0.4 -- a HUD piece over this share of the screen is a layer, not a button or a card

-- Where the name hangs: the stand's BangAnchor, else its main part with the lift to the model's top.
local function anchorOf(model: Model): (Instance?, number)
	local anchor = model:FindFirstChild(ReadyBangViewRules.ANCHOR, true)
	if anchor and anchor:IsA("Attachment") then
		return anchor, 0
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if part == nil then
		return nil, 0
	end
	local box, size = model:GetBoundingBox()
	return part, box.Position.Y + size.Y / 2 - (part :: BasePart).Position.Y
end

function StationTitle.set(model: Model, text: string?, loud: boolean?)
	local old = model:FindFirstChild(StationTitleViewRules.NAME, true)
	if
		old
		and old:GetAttribute(TEXT_ATTRIBUTE) == text
		and (old:GetAttribute(StationTitleViewRules.LOUD_ATTRIBUTE) == true) == (loud == true)
	then
		return
	end
	if old then
		old:Destroy()
	end
	if text == nil then
		return
	end
	local holder, lift = anchorOf(model)
	if holder == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = StationTitleViewRules.NAME
	gui:SetAttribute(TEXT_ATTRIBUTE, text)
	gui:SetAttribute(StationTitleViewRules.LOUD_ATTRIBUTE, loud == true)
	local tall = StationTitleViewRules.tall(loud)
	gui.Size = UDim2.fromScale(StationTitleViewRules.width(text, loud), tall)
	gui.StudsOffsetWorldSpace =
		Vector3.new(0, lift + StationTitleViewRules.over(loud) + tall / 2, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = StationTitleViewRules.MAX_DISTANCE
	gui.Adornee = holder
	if loud then
		-- no pill: the words are the sign, gold with a berry outline, still (no bounce, no flash)
		local big = Instance.new("TextLabel")
		big.Name = "Words"
		big.BackgroundTransparency = 1
		big.Size = UDim2.fromScale(1, 1)
		big.Font = Kit.FONT
		big.Text = text
		big.TextScaled = true
		big.TextColor3 = Kit.GOLD
		local outline = Instance.new("UIStroke")
		outline.Color = LOUD_INK
		outline.Thickness = 3
		outline.Parent = big
		big.Parent = gui
		gui.Parent = holder
		return
	end
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Kit.INK
	pill.BackgroundTransparency = 0.25
	Kit.corner(pill, UDim.new(0.5, 0))
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Kit.WHITE
	rim.Thickness = 2
	rim.Parent = pill
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.AnchorPoint = Vector2.new(0.5, 0.5)
	words.Position = UDim2.fromScale(0.5, 0.5)
	words.Size = UDim2.fromScale(0.86, 0.72)
	words.Font = Kit.FONT
	words.Text = text
	words.TextScaled = true
	words.TextColor3 = Kit.WHITE
	local ink = Instance.new("UIStroke")
	ink.Color = Kit.INK
	ink.Thickness = 2
	ink.Parent = words
	words.Parent = pill
	pill.Parent = gui
	gui.Parent = holder
end

-- (signClear) One box per HUD piece on show: the direct children of the HUD's root (the coins, the menu buttons, the
-- goal card, the offers). A window (it has a Holder) and a full screen layer are not pieces.
function StationTitle.hudBoxes(): { StationTitleViewRules.Box }
	local boxes: { StationTitleViewRules.Box } = {}
	local player = Players.LocalPlayer
	local gui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	local hud = if gui then gui:FindFirstChild("HUD") else nil
	local root = if hud then hud:FindFirstChild("Root") else nil
	if root == nil or not root:IsA("GuiObject") then
		return boxes
	end
	local all = (root :: GuiObject).AbsoluteSize
	for _, child in root:GetChildren() do
		if not child:IsA("GuiObject") or not child.Visible or child:FindFirstChild("Holder") then
			continue
		end
		local at, size = child.AbsolutePosition, child.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 or size.X * size.Y > all.X * all.Y * COVER then
			continue
		end
		table.insert(boxes, { l = at.X, t = at.Y, r = at.X + size.X, b = at.Y + size.Y })
	end
	return boxes
end

-- (teleportSpa, issue 4005) Hides the model's name while a menu is open; keepClear shows it again.
function StationTitle.hide(model: Model)
	local gui = model:FindFirstChild(StationTitleViewRules.NAME, true)
	if gui and gui:IsA("BillboardGui") then
		(gui :: BillboardGui).Enabled = false
	end
end

-- (signClear) Hides the model's name while it stands over one of `blocks` or the top bar; nil `blocks` shows it.
function StationTitle.keepClear(model: Model, blocks: { StationTitleViewRules.Box }?)
	local gui = model:FindFirstChild(StationTitleViewRules.NAME, true)
	if gui == nil or not gui:IsA("BillboardGui") then
		return
	end
	local board = gui :: BillboardGui
	local show = true
	local camera = Workspace.CurrentCamera
	local holder = board.Parent
	if blocks and camera and holder then
		local from: Vector3? = if holder:IsA("Attachment")
			then (holder :: Attachment).WorldPosition
			elseif holder:IsA("BasePart") then (holder :: BasePart).Position
			else nil
		if from then
			local point, seen = camera:WorldToScreenPoint(from + board.StudsOffsetWorldSpace)
			local text = board:GetAttribute(TEXT_ATTRIBUTE)
			-- out of view it keeps what it was; nobody sees it
			if not seen or point.Z > StationTitleViewRules.MAX_DISTANCE then
				return
			end
			show = not StationTitleViewRules.hides(
				StationTitleViewRules.box(
					point.X,
					point.Y,
					point.Z,
					tostring(text),
					camera.ViewportSize.Y,
					camera.FieldOfView,
					board:GetAttribute(StationTitleViewRules.LOUD_ATTRIBUTE) == true
				),
				blocks,
				not board.Enabled
			)
		end
	end
	if board.Enabled ~= show then
		board.Enabled = show
	end
end

return StationTitle
