--!nocheck
-- AdventCalm (issue 4008, switch adventCalm): the advent doors on 22 December at 5:22 PM Eastern, as in Derek's
-- picture: door 22 opened (nothing waits), then door 22 waiting. The scene fails (a script error) when a door that
-- cannot be opened now is painted like one that can, when two doors to come look different from each other, or when a
-- door to come has no clock.
local h = ...

local function check(ready)
	h.UIShim.advance(1.5) -- past the pop-in
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local doors = {}
	for _, tile in gui:GetDescendants() do
		local n = tonumber(string.match(tile.Name, "^Door_(%d+)$"))
		if n and tile:IsA("GuiObject") and tile.Visible then
			doors[n] = tile
		end
	end
	local function rim(tile)
		return tile:FindFirstChildOfClass("UIStroke")
	end
	for n = 1, 24 do
		local tile = doors[n]
		if tile == nil then
			error(`AdventCalm: door {n} is not drawn`)
		end
		if ready and n ~= ready then
			if tile.BackgroundColor3 == doors[ready].BackgroundColor3 then
				error(`AdventCalm: door {n} has the ready door's colour`)
			elseif rim(tile).Color == rim(doors[ready]).Color then
				error(`AdventCalm: door {n} has the ready door's rim`)
			end
		end
		if (tile:FindFirstChild("Pic_Clock") ~= nil) ~= (n > 22) then
			error(`AdventCalm: door {n}'s clock is wrong`)
		end
	end
	local a, b = doors[23], doors[24]
	if a.BackgroundColor3 ~= b.BackgroundColor3 or rim(a).Color ~= rim(b).Color then
		error("AdventCalm: door 24 stands out before its day")
	elseif rim(a).Thickness ~= rim(b).Thickness then
		error("AdventCalm: door 24's rim stands out before its day")
	end
end

local function show(opened)
	h.flag("christmasEvent", true)
	h.flag("advent", true)
	h.flag("adventHidden", true)
	h.flag("adventLook", true)
	h.flag("adventToday", true)
	h.flag("adventCalm", true)
	h.allButtons(true)
	local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
	local at = AdventRules.DECEMBER_1 + 21 * 86400 + 22 * 3600 + 22 * 60
	local today = AdventRules.today(opened, at, true, "eastern")
	h.UI.setAdvent(true, today ~= nil, {
		doors = AdventRules.doors(opened, at, true, "eastern"),
		nextText = if today then nil else "12:00 AM",
		startText = nil,
	})
	h.UI.open("Advent")
	check(today)
end

return {
	scenes = {
		{
			"AdventCalmDone",
			function()
				show({ 22 })
			end,
		},
		{
			"AdventCalmReady",
			function()
				show({})
			end,
		},
	},
}
