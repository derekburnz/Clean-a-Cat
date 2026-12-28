--!strict
-- QuestFinaleCard: what the Main Quest's final scene writes over the picture (switch questFinale, issue 4761; Derek
-- 2026-12-27: "show them a final cutscene and be like "Create the best Spa!""). The big words high in the middle and,
-- under them, the crate that came with the last quest as its picture and "+1 Royal Crate", with paper confetti falling
-- behind both. Nothing in it is pressed: the way out is UI/SceneSkip, at the bottom right.
--
--   QuestFinaleCard.show(still) -> Card   makes it, words not up yet, and takes the rest of the HUD off the screen;
--                                         still: Reduced Motion, the words stand at once and nothing falls
--     card.step(t)                        draws it t seconds after the words came; below 0 only the clean picture shows
--     card.remove()                       takes it away and puts the HUD back as it was
--   QuestFinaleCard.pop(t) -> number      pure: the words' size (0 to 1, a little over on the way) t seconds in
--
-- The words are one size on every device whatever the player's text size: they are already the biggest on the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))

local Effects = require(script.Parent.Parent:WaitForChild("Effects"))
local RevealFx = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("RevealFx"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SceneSkip = require(script.Parent:WaitForChild("SceneSkip"))

local QuestFinaleCard = {}

export type Card = { step: (t: number) -> (), remove: () -> () }

QuestFinaleCard.NAME = "QuestFinale"
QuestFinaleCard.POP = 0.4 -- seconds the words take to pop in
QuestFinaleCard.PRIZE_AT = 0.7 -- seconds after the words the crate pops in

local INK = Color3.fromHex("662E37")
local ORDER = 29 -- over the HUD, under SceneSkip (30)
local WORDS = 84 -- design px
local PRIZE = 34
local PICTURE = 72
local GAP = 10
local TOP = 0.08 -- share of the screen over the words
local WIDEST = 0.86 -- share of the screen the words may take
local WIDER = 1.1 -- a device draws words a little wider than they measure
local LATE = 0.6 -- seconds the second half of the confetti sets off after the first; both fall again and again
-- What stays while the HUD is away: Roblox's own thumbstick layer (it hides itself), the loading screen, the Skip button
local KEEP: { [string]: boolean } = {
	[QuestFinaleCard.NAME] = true,
	[SceneSkip.NAME] = true,
	TouchGui = true,
	Freecam = true,
	LoadingScreenBack = true,
	LoadingScreenFront = true,
	PreloadWarm = true,
}

function QuestFinaleCard.pop(t: number): number
	local u = math.clamp(t / QuestFinaleCard.POP, 0, 1)
	if u <= 0 then
		return 0
	end
	local back = u - 1 -- Back, Out
	return 1 + 2.7 * back * back * back + 1.7 * back * back
end

-- Takes every other screen off; the function it returns puts back those it took.
local function hideHud(playerGui: Instance): () -> ()
	local took: { ScreenGui } = {}
	for _, child in playerGui:GetChildren() do
		if child:IsA("ScreenGui") and not KEEP[child.Name] then
			local gui = child :: ScreenGui
			if gui.Enabled then
				gui.Enabled = false
				table.insert(took, gui)
			end
		end
	end
	return function()
		for _, gui in took do
			if gui.Parent then
				gui.Enabled = true
			end
		end
	end
end

local function words(name: string, text: string, size: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = text
	label.TextColor3 = Kit.WHITE
	label.TextSize = size
	label.Active = false
	local edge = Kit.stroke(label, size * 0.12)
	edge.Color = INK
	label.Parent = parent
	return label
end

local function wide(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X * WIDER
end

function QuestFinaleCard.show(still: boolean): Card
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return { step = function() end, remove = function() end }
	end
	local showHud = hideHud(playerGui)

	local paper = Instance.new("ScreenGui")
	paper.Name = QuestFinaleCard.NAME
	paper.ResetOnSpawn = false
	paper.DisplayOrder = ORDER - 1
	paper.ScreenInsets = Enum.ScreenInsets.None -- the confetti falls over the whole screen, under a notch too
	local pieces: { Frame } = {}
	if not still and not Comfort.lessSparkle() then
		local n = RevealFx.count(Effects.tier())
		for i = 1, n do
			local piece = Instance.new("Frame")
			piece.Name = "Piece"
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.BorderSizePixel = 0
			piece.BackgroundColor3 = RevealFx.COLORS[(i - 1) % #RevealFx.COLORS + 1]
			piece.Size = UDim2.fromOffset(RevealFx.PIECE_PX, math.floor(RevealFx.PIECE_PX / 2))
			piece.Visible = false
			piece.Active = false
			piece.Parent = paper
			table.insert(pieces, piece)
		end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = QuestFinaleCard.NAME
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ORDER
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local s = Kit.screenScale()
	local camera = workspace.CurrentCamera
	local across = (if camera then camera.ViewportSize.X else 1280) / s * WIDEST
	local size = math.floor(math.min(WORDS, WORDS * across / wide(QuestFinaleRules.WORDS, WORDS)))
	local prizeText = QuestFinaleRules.prize()
	local prizeWide = math.ceil(wide(prizeText, PRIZE))

	local holder = Instance.new("Frame")
	holder.Name = "Words"
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.fromScale(0.5, TOP)
	holder.Size = UDim2.fromOffset(math.ceil(across), size + GAP + PICTURE)
	local scale = Instance.new("UIScale")
	scale.Scale = s
	scale.Parent = holder

	local title = words("Title", QuestFinaleRules.WORDS, Kit.keepText(size), holder)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, 0, 0, size / 2)
	title.Size = UDim2.new(1, 0, 0, size)
	local titleScale = Instance.new("UIScale")
	titleScale.Parent = title

	local row = Instance.new("Frame")
	row.Name = "Prize"
	row.BackgroundTransparency = 1
	row.Active = false
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.new(0.5, 0, 0, size + GAP + PICTURE / 2)
	row.Size = UDim2.fromOffset(PICTURE + GAP + prizeWide, PICTURE)
	local rowScale = Instance.new("UIScale")
	rowScale.Parent = row
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Active = false
	picture.Size = UDim2.fromOffset(PICTURE, PICTURE)
	Icons.draw(QuestFinaleRules.icon(), picture)
	picture.Parent = row
	local prize = words("Text", prizeText, Kit.keepText(PRIZE), row)
	prize.Position = UDim2.fromOffset(PICTURE + GAP, 0)
	prize.Size = UDim2.new(0, prizeWide, 1, 0)
	row.Parent = holder
	holder.Parent = gui

	local function size01(piece: GuiObject, at: UIScale, to: number)
		piece.Visible = to > 0.01
		at.Scale = math.max(to, 0.01)
	end
	local function step(t: number)
		if still then
			size01(title, titleScale, if t >= 0 then 1 else 0)
			size01(row, rowScale, if t >= 0 then 1 else 0)
			return
		end
		size01(title, titleScale, QuestFinaleCard.pop(t))
		size01(row, rowScale, QuestFinaleCard.pop(t - QuestFinaleCard.PRIZE_AT))
		for i, piece in pieces do
			-- half the paper falls with the words and half a moment later, over and over while the scene lasts
			local late = if i % 2 == 0 then LATE else 0
			local into = t - late
			local fall = RevealFx.STAGGER + RevealFx.FALL
			local x, y, turn, seen = 0, 0, 0, 0
			if into >= 0 then
				x, y, turn, seen = RevealFx.piece(i, #pieces, into % fall)
			end
			piece.Visible = seen > 0
			if seen > 0 then
				piece.Position = UDim2.fromScale(x, y)
				piece.Rotation = turn
				piece.BackgroundTransparency = 1 - seen
			end
		end
	end
	step(-1)
	paper.Parent = playerGui
	gui.Parent = playerGui

	local gone = false
	return {
		step = step,
		remove = function()
			if gone then
				return
			end
			gone = true
			paper:Destroy()
			gui:Destroy()
			showHud()
		end,
	}
end

return QuestFinaleCard
