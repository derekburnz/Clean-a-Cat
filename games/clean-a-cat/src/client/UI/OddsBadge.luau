--!strict
-- OddsBadge: the odds button as a small round "%" badge tucked into the top right corner of the crate picture it
-- explains (switch oddsCorner, issue 1501; Derek 2026-12-02: "make the odds button smaller and in the corner").
-- The badge is small, but the tap area round it is at least MIN_TAP real px, so the chances stay one easy tap away.
-- It is a solid deep green with a white sign and an ink edge, so it never sits light on light (issue 1502).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local OddsBadge = {}

OddsBadge.FLAG = "oddsCorner"
OddsBadge.MIN_TAP = 44 -- real px
OddsBadge.SHARE = 0.42 -- the badge's size as a share of the picture
OddsBadge.MIN_SIZE = 24 -- real px, so the sign reads on a small phone
OddsBadge.FILL = Color3.fromHex("1E7A45") -- the deeper green: white on it is 5.4 to 1

-- Puts the badge on `pic` (`picSize` design px square) and returns its tap area, a TextButton named "Chances".
function OddsBadge.attach(pic: GuiObject, picSize: number, hint: string): TextButton
	local scale = Kit.screenScale()
	local size =
		math.max(math.ceil(OddsBadge.MIN_SIZE / scale), math.floor(picSize * OddsBadge.SHARE + 0.5))
	local tap = math.max(size, math.ceil(OddsBadge.MIN_TAP / scale))
	local hit = Instance.new("TextButton")
	hit.Name = "Chances"
	hit.BackgroundTransparency = 1
	hit.AutoButtonColor = false
	hit.Text = ""
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	-- the badge's centre sits a little inside the picture's corner, so most of it overlaps the picture
	hit.Position = UDim2.new(1, -math.floor(size * 0.25), 0, math.floor(size * 0.25))
	if LiveFlags.isOn("windowFit") then
		-- (windowFit, issue 2310, Derek: "percentage symbols covering the actual images") beside the picture's
		-- bottom right corner, over neither the picture nor the words above it
		hit.Position = UDim2.new(1, math.floor(size * 0.5) + 2, 1, -math.floor(size * 0.5))
	end
	hit.Size = UDim2.fromOffset(tap, tap)
	hit.ZIndex = pic.ZIndex + 3
	hit:SetAttribute("Hint", hint)
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.5)
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = OddsBadge.FILL
	badge.Text = "%"
	badge.Font = Kit.FONT
	badge.TextColor3 = Kit.WHITE
	badge.TextSize = math.floor(size * 0.62)
	badge.ZIndex = hit.ZIndex
	Kit.corner(badge, UDim.new(0.5, 0))
	local edge = Kit.stroke(badge, 2)
	edge.Color = Kit.INK
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	badge.Parent = hit
	hit.Parent = pic
	return hit
end

return OddsBadge
