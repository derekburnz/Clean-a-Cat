--!nocheck
-- AdventLook (issue 3506, switch adventLook): the advent doors in their varied, bigger look on 20 December, doors 12
-- to 19 opened and 20 ready, with the Snow Crate doors on. The scene fails (a script error) when a door's prize
-- picture is under half the door's side, when a door is under 50 real px on any screen, or when two shut doors side by
-- side share a colour. With adventCalm on (issue 4008) the doors still to come are plain on purpose and wear a small
-- clock, so the clock is not taken for the prize and the colour rule is for the look without it (scene AdventCalm
-- checks the calm one). Scenes.close puts the calendar away.
local h = ...

local MIN_DOOR = 50 -- real px: the old doors were 44 to 47 on phones

local function check()
	h.UIShim.advance(1.5) -- past the pop-in
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local doors = {}
	for _, piece in gui:GetDescendants() do
		local n = string.match(piece.Name, "^Door_(%d+)$")
		if n and piece:IsA("GuiObject") and piece.Visible then
			doors[tonumber(n)] = piece
		end
	end
	for n = 1, 24 do
		local tile = doors[n]
		if tile == nil then
			error(`AdventLook: door {n} is not drawn`)
		end
		local side = tile.AbsoluteSize.X
		if side < MIN_DOOR then
			error(`AdventLook: door {n} is {side} px, under {MIN_DOOR}`)
		end
		local pic
		for _, child in tile:GetChildren() do
			if string.sub(child.Name, 1, 4) == "Pic_" and child.Name ~= "Pic_Check" and child.Name ~= "Pic_Clock" then
				pic = child
			end
		end
		if pic == nil or pic.AbsoluteSize.X < side * 0.5 then
			error(`AdventLook: door {n}'s prize picture is under half the door`)
		end
	end
	if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("adventCalm") then
		return
	end
	for n = 20, 23 do
		if doors[n].BackgroundColor3 == doors[n + 1].BackgroundColor3 then
			error(`AdventLook: doors {n} and {n + 1} share a colour`)
		end
	end
end

return {
	scenes = {
		{
			"AdventLook",
			function()
				h.flag("christmasEvent", true)
				h.flag("advent", true)
				h.flag("snowCrate", true)
				h.flag("adventLook", true)
				h.allButtons(true)
				local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
				local at = AdventRules.DECEMBER_1 + 19 * 86400 + 9 * 3600
				local opened = { 12, 13, 14, 15, 16, 17, 18, 19 }
				h.UI.setAdvent(true, true, {
					doors = AdventRules.doors(opened, at, true),
					nextText = nil,
					startText = nil,
				})
				h.UI.open("Advent")
				check()
			end,
		},
	},
}
