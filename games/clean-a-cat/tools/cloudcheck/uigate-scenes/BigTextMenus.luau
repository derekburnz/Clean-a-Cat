--!nocheck
-- BigTextMenus (issue 4386, switch bigTextMenus): with Roblox's largest text every word in a menu fits its box. Drawn
-- at every size; the faults show at phonecomfort, the gate's size with the largest text, where each scene fails with
-- the switch off: the lines under the Settings switches, "Using" in Supplies and the lines on the Winter Bells booth.
local h = ...

local function on(keys)
	h.flag("bigTextMenus", true)
	h.flag("textSizeFit", true)
	h.hud(true)
	for _, key in keys do
		h.flag(key, true)
	end
end

local function onShow(piece, window)
	while piece and piece ~= window do
		if piece:IsA("GuiObject") and not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

-- every word on show in the window fits its box
local function check(scene, name)
	h.UI.open(name)
	h.UIShim.advance(0.8)
	local window = h.UI.windowFrame(name)
	assert(window, `{scene}: the window does not show`)
	for _, words in window:GetDescendants() do
		if
			(words:IsA("TextLabel") or words:IsA("TextButton"))
			and onShow(words, window)
			and words.Text ~= ""
			and not words.TextScaled
			and words.AutomaticSize == Enum.AutomaticSize.None
			and words.AbsoluteSize.X > 0
			and not words.TextFits
		then
			error(`{scene}: "{words.Text}" does not fit its box`)
		end
	end
end

return {
	scenes = {
		{
			"BigMenusSettings",
			function()
				on({ "settingsCard" })
				h.UI.setVisitors(true)
				check("BigMenusSettings", "Settings")
			end,
		},
		{
			"BigMenusSupplies",
			function()
				on({ "gapTidy", "spaSupplies", "supplyRow", "supplyShop", "windowFit" })
				h.UI.setCoins(254613)
				h.UI.setSupplies(
					{ BubbleShampoo = 27, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
					{ "BubbleShampoo" },
					{
						{ rarity = "Rare", percent = 53.8 },
						{ rarity = "Epic", percent = 31 },
						{ rarity = "Legendary", percent = 15.2 },
					},
					254613
				)
				check("BigMenusSupplies", "Supplies")
			end,
		},
	},
	close = function()
		h.UI.closeAll()
	end,
}
