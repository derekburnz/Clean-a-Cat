--!nocheck
-- AdventHidden (issue 3579, switch adventHidden): the advent doors on 20 December with doors 12 to 19 opened and 20
-- ready, in the adventLook look and without it. The scene fails (a script error) when a door not opened shows a prize
-- picture or amount, or when an opened door shows the wrapped gift. Scenes.close puts the calendar away.
local h = ...

local function check(opened)
	h.UIShim.advance(1.5) -- past the pop-in
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local seen = 0
	for _, tile in gui:GetDescendants() do
		local n = tonumber(string.match(tile.Name, "^Door_(%d+)$"))
		if n == nil or not tile:IsA("GuiObject") or not tile.Visible then
			continue
		end
		seen += 1
		local gift = tile:FindFirstChild("Pic_Gift") ~= nil
		local amount = tile:FindFirstChild("Amount")
		local isOpen = table.find(opened, n) ~= nil
		if isOpen and gift then
			error(`AdventHidden: opened door {n} still shows the wrapped gift`)
		elseif not isOpen and not gift then
			error(`AdventHidden: shut door {n} shows its prize`)
		elseif not isOpen and (amount == nil or amount.Text ~= "?") then
			error(`AdventHidden: shut door {n} shows its amount`)
		end
	end
	if seen ~= 24 then
		error(`AdventHidden: {seen} doors drawn, not 24`)
	end
end

local resetPiece = nil -- the plain drawing's first piece after the last reset

local function show(look)
	h.flag("christmasEvent", true)
	h.flag("advent", true)
	h.flag("adventHidden", true)
	h.flag("adventLook", look)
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
	check(opened)
end

return {
	scenes = {
		{
			"AdventHidden",
			function()
				show(true)
			end,
		},
		{
			"AdventHiddenPlain",
			function()
				show(false)
			end,
		},
	},
	close = function()
		-- Scenes.close runs this after EVERY scene in the gate (Scenes.add chains each file's close), so it acts only
		-- when the scene just run drew the advent card (any advent scene, from any file): the card is then opened
		-- once in the plain look and put away. A card left drawn by one advent scene set where the next one opened
		-- (smallphonedev: 3 px past the bottom after the Advent.luau scenes). The plain drawing's first piece is
		-- remembered, so the next scenes, which do not redraw the card, skip this.
		local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local hud = gui and gui:FindFirstChild("HUD")
		local root = hud and hud:FindFirstChild("Root")
		local layer = root and root:FindFirstChild("Advent")
		local card = layer and layer:FindFirstChild("Advent", true)
		local first = card and card:FindFirstChildWhichIsA("GuiObject")
		if first == nil or first == resetPiece then
			return
		end
		show(false)
		h.UI.close("Advent")
		h.UI.setAdvent(false, false, { doors = {}, nextText = nil })
		h.flag("adventHidden", false)
		h.flag("adventLook", false)
		resetPiece = card:FindFirstChildWhichIsA("GuiObject")
	end,
}
