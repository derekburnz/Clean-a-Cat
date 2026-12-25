--!nocheck
-- TextFloorTrue (issue 4517, switch textFloorTrue): the least size of small words follows the screen, 14 px on a phone,
-- where Roblox held them at 19 px and they ran over the ends of their pills and over pictures. Drawn in Pets, whose
-- rarity pills are at that least size: the gate's `pillfit` fails them on a phone with the switch off. The floor also
-- goes back when the switch does.
local h = ...

return {
	scenes = {
		{
			"TextFloorTrue",
			function()
				h.flag("textFloorTrue", true)
				h.flag("pets", true)
				h.flag("petsWindow", true)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "King", star = 1 },
				}, {}, false)
				h.UI.setPetCrates("normal", 0)
				local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
				local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local scale = Kit.screenScale()
				local label = Instance.new("TextLabel")
				label.Name = "FloorProbe"
				label.Text = "x7"
				label.TextSize = 8
				label.BackgroundTransparency = 1
				label.TextTransparency = 1
				label.Size = UDim2.fromOffset(60, 40)
				Kit.minText(label)
				label.Parent = gui:FindFirstChild("HUD")
				local floor = label:FindFirstChildOfClass("UITextSizeConstraint")
				local want = math.floor(19 * scale + 0.5)
				if floor.MinTextSize ~= want then
					error(`TextFloorTrue: the least size is {floor.MinTextSize}, want {want} at scale {scale}`)
				end
				if not game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_textFloorTrue") then
					h.flag("textFloorTrue", false)
					local off = floor.MinTextSize
					h.flag("textFloorTrue", true)
					if off ~= 19 or floor.MinTextSize ~= want then
						error(`TextFloorTrue: {off} with the switch off, {floor.MinTextSize} on again`)
					end
				end
				label:Destroy()
				h.UI.open("Pets")
				h.UIShim.advance(0.6)
			end,
		},
	},
}
