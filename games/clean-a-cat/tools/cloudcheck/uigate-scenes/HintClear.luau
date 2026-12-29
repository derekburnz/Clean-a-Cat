--!nocheck
-- HintClear (issue 3706, switch hintClear; live bug hunt 2026-12-20: "Take the cat" sat on the jump button, on the
-- Helpers and Pets buttons and on the starter ad's price). The first-time "Take the cat" hint (UI.setTask, the
-- finger's tap with its words) is aimed at a grid of spots over the screen's sides and bottom, then on the jump button;
-- the scene fails (a script error) when the words' pill crosses any shown HUD button, or never shows. On Derek's phone
-- hintClearControls lifted the words off the thumbstick onto the left menu's Helpers and Pets; the gate's left menu
-- stands clear of that spot, so this guards the rule and tests/specs/ShowHowRules.spec.luau covers the move.
local h = ...

local UserInputService = game:GetService("UserInputService")

local FOV = 50
local DEPTH = 10 -- studs in front of the camera

local function worldAt(x, y)
	local size = workspace.CurrentCamera.ViewportSize
	local f = (size.Y / 2) / math.tan(math.rad(FOV) / 2)
	return Vector3.new((x - size.X / 2) * DEPTH / f, -(y - size.Y / 2) * DEPTH / f, -DEPTH)
end

local function seen(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function hudButtons()
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	local hud = gui:FindFirstChild("HUD")
	local view = workspace.CurrentCamera.ViewportSize
	local out = {}
	if not hud then
		return out
	end
	for _, piece in hud:GetDescendants() do
		if piece:IsA("GuiButton") and seen(piece, hud) then
			local size = piece.AbsoluteSize
			if
				size.X > 0
				and size.Y > 0
				and not (size.X > view.X * 0.4 and size.Y > view.Y * 0.4)
			then
				table.insert(out, piece)
			end
		end
	end
	return out
end

local function cross(words, x1, y1, x2, y2)
	local a, b = words.AbsolutePosition, words.AbsolutePosition + words.AbsoluteSize
	local w = math.min(b.X, x2) - math.max(a.X, x1)
	local hh = math.min(b.Y, y2) - math.max(a.Y, y1)
	return w > 0.5 and hh > 0.5
end

return {
	scenes = {
		{
			"HintClearButtons",
			function()
				h.allButtons(true)
				-- set straight: at the dev sizes h.flag keeps a pinned switch on
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_takeNoWords", false) -- these words are what it measures
				h.UIShim.setProjecting(true)
				for _, name in
					{
						"washShowHow",
						"stepHint",
						"firstPointer",
						"hintOnCat",
						"showHand",
						"hintClearControls",
						"hintClear",
					}
				do
					h.flag(name, true)
				end
				local cam = workspace.CurrentCamera
				cam.FieldOfView = FOV
				cam.CFrame = CFrame.new()
				game:GetService("Players").LocalPlayer:SetAttribute("MetSteps", "")
				h.UI.setWashStage(nil)
				-- a grid of spots over the screen's sides and bottom, where the HUD's buttons stand
				local W, H = cam.ViewportSize.X, cam.ViewportSize.Y
				local spots = {}
				for _, fx in { 0.06, 0.14, 0.22, 0.78, 0.86, 0.94 } do
					for _, fy in { 0.3, 0.45, 0.6, 0.75 } do
						table.insert(spots, { `{fx},{fy}`, W * fx, H * fy })
					end
				end
				if UserInputService.TouchEnabled then
					table.insert(spots, { "the jump button", W - 60, H - 55 })
				end
				local misses = {}
				local shown = 0
				for _, spot in spots do
					local point = worldAt(spot[2], spot[3])
					h.UI.setTask("takeCat", function()
						return point
					end)
					h.UIShim.advance(2)
					local layer = game:GetService("Players").LocalPlayer.PlayerGui
						:FindFirstChild("ShowHow")
					local words = layer and layer:FindFirstChild("Words", true)
					if words and words.Visible then
						shown += 1
						for _, button in hudButtons() do
							local a, b =
								button.AbsolutePosition,
								button.AbsolutePosition + button.AbsoluteSize
							if cross(words, a.X, a.Y, b.X, b.Y) then
								table.insert(
									misses,
									`aimed at {spot[1]}: the words cross {button:GetFullName()}`
								)
							end
						end
					end
					h.UI.setTask(nil, nil)
					h.UIShim.advance(0.5)
				end
				if shown == 0 then
					table.insert(misses, `the words never showed ({#spots} spots)`)
				end
				if #misses > 0 then
					error("HintClear: " .. table.concat(misses, "; "), 0)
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
