--!nocheck
-- TextFloorTrue (issue 4517, switch textFloorTrue): the least size of small words follows the screen, 14 px on a phone,
-- where Roblox held them at 19 px and they ran over the ends of their pills and over pictures. Drawn in Pets, whose
-- rarity pills are at that least size: the gate's `pillfit` fails them on a phone with the switch off. The floor also
-- goes back when the switch does.
-- TextFloorTrueCopies: the copies TextInk lays on outlined words (its plugs and face) follow when the switch goes on, or
-- the window changes size, with the words already on screen. Without that a phone drew 19 px letters over 14 px ones.
local h = ...

local COPIES = { TextInkPlug = true, TextInkFace = true }

local function shown(piece)
	while piece do
		if
			(piece:IsA("GuiObject") and not piece.Visible)
			or (piece:IsA("ScreenGui") and not piece.Enabled)
		then
			return false
		end
		piece = piece.Parent
	end
	return true
end

-- the outlined words on screen whose copies are held at another least size than they are
local function strays(what)
	h.UIShim.advance(0.6)
	local seen, wrong, first = 0, 0, ""
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, copy in gui:GetDescendants() do
		local words = copy.Parent
		-- hidden copies are left out: TextInkPlugs brings them up to date when they show again
		if COPIES[copy.Name] and shown(copy) then
			local mine = copy:FindFirstChildOfClass("UITextSizeConstraint")
			local floor = words:FindFirstChildOfClass("UITextSizeConstraint")
			seen += 1
			if
				(if floor then floor.MinTextSize else 0) ~= (if mine then mine.MinTextSize else 0)
			then
				wrong += 1
				first = words.Text
			end
		end
	end
	if seen == 0 then
		error(`TextFloorTrueCopies: no outlined words to look at {what}`)
	end
	if wrong > 0 then
		error(
			`TextFloorTrueCopies: {wrong} of {seen} copies kept another least size {what}, such as on "{first}"`
		)
	end
end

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
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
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
					error(
						`TextFloorTrue: the least size is {floor.MinTextSize}, want {want} at scale {scale}`
					)
				end
				if
					not game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_textFloorTrue")
				then
					h.flag("textFloorTrue", false)
					local off = floor.MinTextSize
					h.flag("textFloorTrue", true)
					if off ~= 19 or floor.MinTextSize ~= want then
						error(
							`TextFloorTrue: {off} with the switch off, {floor.MinTextSize} on again`
						)
					end
				end
				label:Destroy()
				h.UI.open("Pets")
				h.UIShim.advance(0.6)
			end,
		},
		{
			"TextFloorTrueCopies",
			function()
				for _, key in { "textInk", "inkPlugs", "inkCover", "pets", "petsWindow" } do
					h.flag(key, true)
				end
				h.hud(true)
				h.flag("textFloorTrue", false)
				h.UI.setPets({ { id = 1, kind = "Clover", star = 1 } }, {}, false)
				h.UI.open("Pets")
				strays("with the switch off")
				h.flag("textFloorTrue", true)
				strays("once the switch went on")
				local camera = workspace.CurrentCamera
				local size = camera.ViewportSize
				camera.ViewportSize = Vector2.new(1920, 1080)
				strays("in a larger window")
				camera.ViewportSize = size
				strays("back in the first one")
				h.UI.closeAll()
				strays("on the HUD, the window closed")
			end,
		},
	},
}
