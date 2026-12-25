--!strict
-- BoxPointer: the big arrow on top of the opening's closed box (switch boxPoint, issue 4599, BoxPointRules). It is the
-- game's own Pointer picture turned to point down, its tip just over the box's top, bouncing. Kids tap the arrow, not
-- only the box, so a tap on it does what a tap on the box does; for that it lives in the PlayerGui (a billboard in the
-- world takes no tap). Effects/OpeningScene makes it as the box lands and destroys it as the box opens.
--
--   BoxPointer.new(over, top, why, onTap) -> Pointer?   `over`: the box's part; `top`: studs from its middle to the
--                                                  box's top; `why`: can it be opened now, is it done
--                                                  (switch arrowGate, ArrowGateRules)
--   pointer.step(t, still)                         places it at scene time t
--   pointer.seen() -> boolean                      whether it is on the screen now (issue 4642)
--   pointer.destroy()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local BoxPointRules = require(Shared:WaitForChild("BoxPointRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BoxPointer = {}

BoxPointer.NAME = "CleanACat_BoxPointer"

export type Pointer = {
	step: (t: number, still: boolean) -> (),
	seen: () -> boolean,
	destroy: () -> (),
}

function BoxPointer.new(
	over: BasePart,
	top: number,
	why: ArrowGateRules.Why,
	onTap: () -> ()
): Pointer?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local UI = ((script.Parent :: Instance).Parent :: Instance):WaitForChild("UI")
	local Icons = require(UI:WaitForChild("HUD"):WaitForChild("Icons")) :: any
	local Kit = require(UI:WaitForChild("Kit")) :: any

	local gui = Instance.new("BillboardGui")
	gui.Name = BoxPointer.NAME
	gui.Adornee = over
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Active = true
	gui.ResetOnSpawn = false
	gui.MaxDistance = math.huge
	gui.SizeOffset = Vector2.new(0, 0.5) -- its bottom edge, the tip, rests on the spot at every size

	local button = Instance.new("TextButton")
	button.Name = "Tap"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Selectable = false -- a gamepad opens the box with its prompt's button
	button.Size = UDim2.fromScale(1, 1)
	button.Parent = gui
	local holder = Instance.new("Frame")
	holder.Name = "IconBox"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Rotation = -90 -- the picture points left
	holder.Parent = button
	Icons.draw("Pointer", holder)

	button.Activated:Connect(function()
		local character = Players.LocalPlayer.Character
		if
			character
			and (character:GetPivot().Position - over.Position).Magnitude <= BoxPointRules.REACH
		then
			onTap()
		end
	end)

	local stays = ArrowGateRules.watch(why, LiveFlags.isOn)
	local drawn = 0
	local function step(t: number, still: boolean)
		gui.Enabled = stays(os.clock())
		local px = BoxPointRules.size((Kit.screenScale()))
		if px ~= drawn then
			drawn = px
			gui.Size = UDim2.fromOffset(px, px)
		end
		gui.StudsOffsetWorldSpace = Vector3.new(0, top + BoxPointRules.lift(t, still), 0)
	end
	step(0, true)
	gui.Parent = playerGui
	return {
		step = step,
		seen = function(): boolean
			local camera = Workspace.CurrentCamera
			if camera == nil then
				return false
			end
			-- at rest, so the bounce never turns the edge arrow on and off
			local rest = over.Position + Vector3.new(0, top + BoxPointRules.LIFT, 0)
			local tip = camera:WorldToViewportPoint(rest)
			return BoxPointRules.onScreen(tip, drawn, camera.ViewportSize)
		end,
		destroy = function()
			gui:Destroy()
		end,
	}
end

return BoxPointer
