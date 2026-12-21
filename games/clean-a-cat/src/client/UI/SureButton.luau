--!strict
-- SureButton: the clean "are you sure" button (switch sureClean, issue 3283, SureButtonRules). A window that asks
-- for a second tap builds its green button as before, with the old tick picture and the word from
-- SureButton.word, and hands it to SureButton.dress, which swaps the picture for a white round badge with a deep
-- green tick. With the switch off nothing here is called: the window draws the old tick picture alone.
--
--   SureButton.isOn()            the switch
--   SureButton.word(kind)        the word beside the badge while the switch is on, "" while off
--   SureButton.dress(button, room?, snug?)   swaps the button's tick picture for the badge; in a tile `room` design
--                                px wide the word goes when the two would not fit (a larger text size); `snug` as
--                                SureButtonRules.keepsWord
--   SureButton.badge(holder)     draws the badge into a square holder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SureButtonRules = require(Shared:WaitForChild("SureButtonRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local SureButton = {}

local ICON = "Icon" -- what Icons.draw names the picture it puts in a holder
local BADGE = "SureBadge"
local WORDS = "Words" -- the windows' words() label

function SureButton.isOn(): boolean
	return LiveFlags.isOn(SureButtonRules.FLAG)
end

function SureButton.word(kind: SureButtonRules.Kind): string
	return if SureButton.isOn() then SureButtonRules.word(kind) else ""
end

function SureButton.badge(holder: GuiObject): Frame
	local badge = Instance.new("Frame")
	badge.Name = BADGE
	badge.Size = UDim2.fromScale(1, 1)
	badge.BackgroundColor3 = SureButtonRules.BADGE_FILL
	badge.BorderSizePixel = 0
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, SureButtonRules.RIM)
	for index, bar in SureButtonRules.BARS do
		local line = Instance.new("Frame")
		line.Name = `Tick{index}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(bar.x, bar.y)
		line.Size = UDim2.fromScale(bar.length, SureButtonRules.THICK)
		line.Rotation = bar.turn
		line.BackgroundColor3 = SureButtonRules.TICK
		line.BorderSizePixel = 0
		Kit.corner(line, UDim.new(0.5, 0))
		line.Parent = badge
	end
	badge.Parent = holder
	return badge
end

-- The word's width as the player sees it, in design px: measured, then grown by their Roblox text size.
local function wordWidth(words: TextLabel): number
	local size = words.TextSize
	local wide = TextService:GetTextSize(words.Text, size, Kit.FONT, Vector2.new(10000, 1000)).X
	return wide * math.max(1, Kit.drawnSize(size) / math.max(size, 1))
end

-- The button's picture holder is the child that Icons.draw drew into.
function SureButton.dress(button: GuiObject, room: number?, snug: boolean?)
	for _, child in button:GetChildren() do
		local old = child:FindFirstChild(ICON)
		if old and child:IsA("GuiObject") then
			local holder = child :: GuiObject
			old:Destroy()
			SureButton.badge(holder)
			local found = button:FindFirstChild(WORDS)
			if found and found:IsA("TextLabel") then
				local words = found :: TextLabel
				local side = holder.Size.X.Offset
				if not SureButtonRules.keepsWord(side, wordWidth(words), room, snug) then
					words:Destroy()
				end
			end
			return
		end
	end
end

return SureButton
