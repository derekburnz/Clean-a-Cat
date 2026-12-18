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
-- (oddsSoft, issue 3505; Derek 2026-12-17: "make the green % of the daily rewards less standing out") the quiet look:
-- a smaller white round with a soft pink rim and a berry sign, in the white and pink theme, same tap area
OddsBadge.SOFT_FLAG = "oddsSoft"
OddsBadge.SOFT_SHRINK = 0.68 -- the soft badge's size as a share of the usual one
OddsBadge.SOFT_MIN = 18 -- real px, so the sign still reads on a small phone
OddsBadge.SOFT_FILL = Color3.fromHex("FFFFFF")
OddsBadge.SOFT_RIM = Color3.fromHex("E58BB0") -- the Daily card's Tomorrow pink
OddsBadge.SOFT_INK = Color3.fromHex("A3375F") -- berry: 6.4 to 1 on white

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

-- (oddsSoft) restyles a badge `attach` made into the quiet look and returns the soft badge's size in design px.
-- The tap area keeps its size (never under MIN_TAP real px), so the chances stay one easy tap away.
function OddsBadge.soften(hit: TextButton): number
	local found = hit:FindFirstChild("Badge")
	if not (found and found:IsA("TextLabel")) then
		return 0
	end
	local badge = found :: TextLabel
	-- the real scale: the screen's, times any UIScale a window above it adds (a window drawn smaller than the
	-- screen scale left the old badge's tap area at 38 px on dev phones)
	local scale = Kit.screenScale()
	local node: Instance? = hit.Parent
	while node do
		local shrink = node:FindFirstChildOfClass("UIScale") :: UIScale?
		if shrink and shrink.Scale > 0 then
			scale *= shrink.Scale
		end
		node = node.Parent
	end
	local tap = math.ceil(OddsBadge.MIN_TAP * 1.1 / scale) -- 10% room for a window that fits itself a little smaller
	if hit.Size.X.Offset < tap then
		hit.Size = UDim2.fromOffset(tap, tap)
	end
	local size = math.max(
		math.ceil(OddsBadge.SOFT_MIN / scale),
		math.floor(badge.Size.X.Offset * OddsBadge.SOFT_SHRINK + 0.5)
	)
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = OddsBadge.SOFT_FILL
	badge.TextColor3 = OddsBadge.SOFT_INK
	badge.TextSize = math.floor(size * 0.66)
	local edge = badge:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Color = OddsBadge.SOFT_RIM
		edge.Thickness = 1.5
	end
	return size
end

return OddsBadge
