--!nocheck
-- HintClearsControls (issue 3005, switch hintClearControls; Studio on an iPhone 14: the opening's "Put the cat in the
-- tub" sat on top of the jump button). The first-time spa task hint (UI.setTask, the finger's tap with its words) is
-- aimed at spots just above and on the jump button (the boxes in the space under Roblox's top bar, where TouchGui
-- places them) and over the thumbstick; the scene fails (a script error) when the
-- words' pill crosses either touch control's box (the gate's thumbs check boxes, under the top bar) on a touch
-- screen. The gate's finger is kept higher than Studio's, so this did not fail before the switch: it guards the rule,
-- and tests/specs/ShowHowRules.spec.luau covers the move with Studio's iPhone 14 numbers.
local h = ...

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local FOV = 50
local DEPTH = 10 -- studs in front of the camera

-- the world point that the gate's pinhole camera (at the origin, looking down -Z) shows at viewport px (x, y)
local function worldAt(x, y)
	local size = workspace.CurrentCamera.ViewportSize
	local f = (size.Y / 2) / math.tan(math.rad(FOV) / 2)
	return Vector3.new((x - size.X / 2) * DEPTH / f, -(y - size.Y / 2) * DEPTH / f, -DEPTH)
end

local function zones(W, H)
	local small = math.min(W, H) <= 500
	return {
		{ "the thumbstick", if small then { 0, H - 180, 200, H } else { 0, H - 230, 200, H } },
		{
			"the jump button",
			if small
				then { W - 95, H - 90, W - 25, H - 20 }
				else { W - 170, H - 210, W - 50, H - 90 },
		},
	}
end

return {
	scenes = {
		{
			"HintClearsControls",
			function()
				if not UserInputService.TouchEnabled then
					return -- no touch controls at this size
				end
				h.hud(true)
				h.UIShim.setProjecting(true)
				for _, name in
					{
						"washShowHow",
						"stepHint",
						"firstPointer",
						"hintOnCat",
						"showHand",
						"hintClearControls",
					}
				do
					h.flag(name, true)
				end
				local cam = workspace.CurrentCamera
				cam.FieldOfView = FOV
				cam.CFrame = CFrame.new()
				game:GetService("Players").LocalPlayer:SetAttribute("MetSteps", "")
				h.UI.setWashStage(nil)
				local size = cam.ViewportSize
				local W, H = size.X, size.Y
				-- viewport px; the jump button stands 90 to 20 px up from the bottom on a phone
				local spots = {
					{ "above jump", W - 60, H - 200 },
					{ "high on jump", W - 60, H - 150 },
					{ "words on jump", W - 60, H - 130 },
					{ "words low on jump", W - 60, H - 115 },
					{ "on jump", W - 60, H - 55 },
					{ "left of jump", W - 130, H - 60 },
					{ "over the thumbstick", 100, H - 150 },
				}
				local misses = {}
				for _, spot in spots do
					local point = worldAt(spot[2], spot[3])
					h.UI.setTask("tubCat", function()
						return point
					end)
					h.UIShim.advance(2)
					local layer = game:GetService("Players").LocalPlayer.PlayerGui
						:FindFirstChild("ShowHow")
					local words = layer and layer:FindFirstChild("Words", true)
					if not (words and words.Visible) then
						table.insert(misses, `{spot[1]}: the words never showed`)
					else
						-- both in the space under the top bar, where TouchGui places its controls
						local x1, y1 = words.AbsolutePosition.X, words.AbsolutePosition.Y
						local x2, y2 = x1 + words.AbsoluteSize.X, y1 + words.AbsoluteSize.Y
						for _, zone in zones(W, H - GuiService:GetGuiInset().Y) do
							local r = zone[2]
							local w = math.min(x2, r[3]) - math.max(x1, r[1])
							local hh = math.min(y2, r[4]) - math.max(y1, r[2])
							if w > 0.5 and hh > 0.5 then
								table.insert(misses, `{spot[1]}: the words cross {zone[1]}`)
							end
						end
					end
					h.UI.setTask(nil, nil)
					h.UIShim.advance(0.5)
				end
				if #misses > 0 then
					error("HintClearsControls: " .. table.concat(misses, "; "), 0)
				end
			end,
		},
	},
	close = function()
		h.UIShim.setProjecting(false)
		h.UI.setTask(nil, nil)
		game:GetService("Players").LocalPlayer:SetAttribute("MetSteps", nil)
	end,
}
