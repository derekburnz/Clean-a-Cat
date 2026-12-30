--!nocheck
-- PillJumpClear (issue 5093, switch pillJumpClear): the game's own PromptController draws an "Open!" pill beside a part
-- put at several places on the screen, with a stand-in for Roblox's jump button at the bottom right. Fails (a script
-- error) when the pill touches the button, when a pill clear of it moved, or when it does not come back down.
local h = ...

local PromptController =
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Controllers.PromptController")
local PillLayout = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Spa.PillLayout")
local GuiService = game:GetService("GuiService")
local player = game:GetService("Players").LocalPlayer

local FAR = 20 -- studs ahead of the camera
local BUTTON = 70 -- px: the jump button on a phone, 95 px in from the right and 90 up from the bottom
local touch, part = nil, nil
local started = false

local function finish()
	if part then
		part:Destroy()
		part = nil
		h.UIShim.setProjecting(false)
	end
	if touch then
		touch:Destroy()
		touch = nil
	end
end

local function pillGui()
	return player.PlayerGui:FindFirstChild("CleanACat_Prompt")
end

return {
	scenes = {
		{
			"PillJumpClear",
			function()
				h.hud(true)
				h.flag("smallPrompts", true)
				h.flag("promptIcons", true)
				h.flag(PillLayout.JUMP_FLAG, true)
				h.UIShim.eventNames.PromptShown = true
				h.UIShim.eventNames.PromptHidden = true
				h.UIShim.setProjecting(true)
				local cam = workspace.CurrentCamera
				cam.FieldOfView = 70
				cam.CFrame = CFrame.new()
				local W, H = cam.ViewportSize.X, cam.ViewportSize.Y

				touch = Instance.new("ScreenGui")
				touch.Name = "TouchGui"
				local frame = Instance.new("Frame")
				frame.Name = "TouchControlFrame"
				frame.BackgroundTransparency = 1
				frame.Size = UDim2.fromScale(1, 1)
				frame.Parent = touch
				local jump = Instance.new("ImageButton")
				jump.Name = "JumpButton"
				jump.BackgroundTransparency = 1
				jump.Size = UDim2.fromOffset(BUTTON, BUTTON)
				jump.Position = UDim2.new(1, -95, 1, -90)
				jump.Parent = frame
				touch.Parent = player.PlayerGui

				if not started then
					started = true
					PromptController.Start()
				end
				part = Instance.new("Part")
				part.Size = Vector3.new(0.01, 0.01, 0.01)
				part.Anchored = true
				part.Parent = workspace
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Open!"
				prompt.Parent = part
				prompt.Style = Enum.ProximityPromptStyle.Custom
				h.UIShim.fire(
					h.UIShim.eventOf(game:GetService("ProximityPromptService"), "PromptShown"),
					prompt,
					Enum.ProximityPromptInputType.Touch
				)
				local gui = pillGui()
				if gui == nil then
					error("PillJumpClear: no pill was drawn", 0)
				end
				gui.StudsOffsetWorldSpace = Vector3.zero -- Roblox's own default, which the stand-in leaves nil
				local rest = gui.SizeOffset
				local size = gui.Size
				local b1 = jump.AbsolutePosition + GuiService:GetGuiInset()
				local b2 = b1 + jump.AbsoluteSize
				local px = (H / 2) / math.tan(math.rad(cam.FieldOfView) / 2) / FAR -- px a stud
				local misses = {}
				-- { where the pill's middle would stand by itself, does it have to move }
				for _, spot in
					{
						{ "clear, mid screen", W / 2, H / 2, false },
						{ "words on the button", b1.X - 20, b1.Y + 20, true },
						{ "low on the button", b1.X + 10, b2.Y - 10, true },
						{ "just over the button", b1.X, b1.Y - 60, false },
						{ "clear again, left of it", b1.X - 120, b1.Y + 20, false },
					}
				do
					local x = spot[2] - rest.X * size.X.Offset
					part.CFrame = CFrame.new((x - W / 2) / px, (H / 2 - spot[3]) / px, -FAR)
					h.UIShim.advance(1.5)
					local moved = (gui.SizeOffset.Y - rest.Y) * size.Y.Offset
					local left, right = spot[2] - size.X.Offset / 2, spot[2] + size.X.Offset / 2
					local top = spot[3] - moved - size.Y.Offset / 2
					local bottom = top + size.Y.Offset
					if left < b2.X and right > b1.X and top < b2.Y and bottom > b1.Y then
						table.insert(misses, `{spot[1]}: the pill touches the jump button`)
					elseif not spot[4] and math.abs(moved) > 0.5 then
						table.insert(misses, `{spot[1]}: the pill moved {moved} px for nothing`)
					end
				end
				if #misses > 0 then
					error("PillJumpClear: " .. table.concat(misses, "; "), 0)
				end
				finish()
			end,
		},
	},
	close = finish,
}
