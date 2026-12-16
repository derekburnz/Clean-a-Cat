--!strict
-- PadKey: one gamepad button's picture, for every guide that names a button (issue 3262; Derek 2026-12-16: "button
-- guides based on what device they are using / if console show console buttons"). The picture is Roblox's own for
-- the controller in the player's hands (UserInputService:GetImageForKeyCode: A on an Xbox pad, the cross on a
-- PlayStation pad), so nothing is uploaded. Under it sits a dark disc with the button's letter (PadKeyRules), which
-- shows until the picture has loaded and wherever Roblox has none. Never a button: it takes no press.
--
--   PadKey.new(key, size, name?) -> Frame   `size` px tall in its layer; a letter of two or more is a short pill
--   PadKey.letter(key) -> string            the fallback letter for the controller in use
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PadKeyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PadKeyRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local PadKey = {}

PadKey.INK = Color3.fromHex("2E2A33") -- the dark disc of Suds's bubble letters (bubblePad), as a controller's own buttons
PadKey.WIDE = 1.5 -- a two letter pill's width, in heights

local function family(): PadKeyRules.Family
	local ok, probe = pcall(function(): string
		return UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA)
	end)
	return PadKeyRules.family(if ok and type(probe) == "string" then probe else nil)
end

function PadKey.letter(key: Enum.KeyCode): string
	return PadKeyRules.letter(key.Name, family())
end

function PadKey.new(key: Enum.KeyCode, size: number, name: string?): Frame
	local letter = PadKey.letter(key)
	local wide = PadKeyRules.wide(letter)
	local holder = Instance.new("Frame")
	holder.Name = name or ("PadKey" .. key.Name)
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(if wide then math.round(size * PadKey.WIDE) else size, size)
	holder.Active = false

	local disc = Instance.new("TextLabel")
	disc.Name = "Disc"
	disc.Size = UDim2.new(1, -4, 1, -4)
	disc.Position = UDim2.fromOffset(2, 2)
	disc.BackgroundColor3 = PadKey.INK
	disc.Font = Kit.FONT
	disc.Text = letter
	disc.TextColor3 = Kit.WHITE
	-- the letter keeps its size at every player text size, as the bubble's letters do (issue 3045)
	-- never under 13 design px: a window on a small phone draws at 0.75, and the gate wants 9 real px
	disc.TextSize = Kit.keepText(math.max(13, math.floor(size * (if wide then 0.5 else 0.6))))
	disc.Active = false
	Kit.corner(disc, UDim.new(0.5, 0))
	local edge = Kit.stroke(disc, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.WHITE
	disc.Parent = holder

	local ok, image = pcall(function(): string
		return UserInputService:GetImageForKeyCode(key)
	end)
	if ok and type(image) == "string" and image ~= "" then
		local picture = Instance.new("ImageLabel")
		picture.Name = "Picture"
		picture.BackgroundTransparency = 1
		picture.Size = UDim2.fromScale(1, 1)
		picture.ScaleType = Enum.ScaleType.Fit
		picture.Image = image
		picture.Active = false
		picture.Parent = holder
		-- the letter stays until the picture is really there, so a guide is never blank
		local function loaded()
			disc.Visible = not picture.IsLoaded
		end
		picture:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
		loaded()
	end
	return holder
end

return PadKey
