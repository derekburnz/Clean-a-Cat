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
		-- (issue 3578 follow-up) a second open of the card in the adventLook look places its X over the coin pill at
		-- phone (AdventLook after AdventLook does it too; issue 3647): the card is opened once in the plain look
		-- and put away, as AdventHiddenPlain does, so the next scene file opens it as on a first visit
		show(false)
		h.UI.close("Advent")
		h.UI.setAdvent(false, false, { doors = {}, nextText = nil })
		h.flag("adventHidden", false)
		h.flag("adventLook", false)
	end,
}
