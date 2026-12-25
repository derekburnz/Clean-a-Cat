--!nocheck
-- BigTextMenus (issue 4386, switch bigTextMenus): with Roblox's largest text every word in a menu fits its box. Drawn
-- at every size; the faults show at phonecomfort, the gate's size with the largest text, where each scene fails with
-- the switch off: the lines under the Settings switches, "Using" in Supplies and the lines on the Winter Bells booth.
local h = ...

local column = nil

local function on(keys)
	h.flag("bigTextMenus", true)
	h.flag("textSizeFit", true)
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
				on({
					"settingsCard",
					"settingsGrid",
					"settingsEdges",
					"settingsDropdowns",
					"shortText",
					"shortMenuFit",
					"windowRoom",
					"hudQuick",
					"hudSize",
					"rareShout",
					"hintsToggle",
				})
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
		{
			-- a line that grows with its words in a list of fixed width, as "He's your spa cat now!" on Suds's naming
			-- card, which ran over the card's edge on an iPad with the largest text
			"BigMenusColumn",
			function()
				on({})
				local scale = h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
					.textScale(24, 1) -- as Roblox grows this line (issue 4512: it adds px)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				column = Instance.new("Frame")
				column.Name = "BigMenusColumn"
				column.Size = UDim2.fromOffset(600, 60)
				column.Position = UDim2.fromOffset(20, 200)
				column.Parent = gui:FindFirstChildOfClass("ScreenGui")
				Instance.new("UIListLayout").Parent = column
				local line = Instance.new("TextLabel")
				line.AutomaticSize = Enum.AutomaticSize.XY
				line.TextSize = 24
				line.Text = "He's your spa cat now!"
				line.Parent = column
				h.UIShim.advance(0.5)
				local room = math.ceil(line.TextBounds.X / math.max(1, scale * 0.85))
				column.Size = UDim2.fromOffset(room, 60)
				line.Text = "He's your spa cat now"
				line.Text = "He's your spa cat now!"
				h.UIShim.advance(0.5)
				if line.TextBounds.X > room + 1 then
					error(
						`BigMenusColumn: the line is {line.TextBounds.X} wide in a column of {room}`
					)
				end
			end,
		},
		{
			"BigMenusNever",
			function()
				-- words that fit at no size stop at the normal one, and grow back when they get room
				on({})
				local Comfort =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
				local scale = Comfort.textScale(19, 1)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				column = Instance.new("Frame")
				column.Name = "BigMenusNever"
				column.Size = UDim2.fromOffset(300, 60)
				column.Position = UDim2.fromOffset(20, 200)
				column.Parent = gui:FindFirstChildOfClass("ScreenGui")
				local line = Instance.new("TextLabel")
				line.Size = UDim2.fromOffset(30, 20)
				line.TextSize = 19
				line.Text = "He's your spa cat now!"
				line.Parent = column
				for look = 1, 3 do
					h.UIShim.advance(0.5)
					line.Text = `He's your spa cat now{string.rep("!", look)}`
				end
				h.UIShim.advance(0.5)
				local normal = if Comfort.textAdded(1) > 0
					then 19 - Comfort.textAdded(1)
					else 19 / scale
				if math.abs(line.TextSize - normal) > 0.01 then
					error(
						`BigMenusNever: size {line.TextSize} in a small box, not {normal}, the normal size`
					)
				end
				line.Size = UDim2.fromOffset(600, 60)
				h.UIShim.advance(0.5)
				if line.TextSize ~= 19 then
					error(`BigMenusNever: size {line.TextSize} with room again, not 19`)
				end
			end,
		},
		{
			"BigMenusPop",
			function()
				-- a box that changes size on many frames in a row, as in a window that pops open, is looked at once it
				-- rests: "Common" in the Index stayed wider than its button
				on({})
				local scale = h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
					.textScale()
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				column = Instance.new("Frame")
				column.Name = "BigMenusPop"
				column.Size = UDim2.fromOffset(300, 60)
				column.Position = UDim2.fromOffset(20, 200)
				column.Parent = gui:FindFirstChildOfClass("ScreenGui")
				local line = Instance.new("TextLabel")
				line.Size = UDim2.fromOffset(300, 60)
				line.TextSize = 19
				line.Text = "Common"
				line.Parent = column
				h.UIShim.advance(0.5)
				local room = math.ceil(line.TextBounds.X / math.max(1, scale * 0.85))
				for frame = 1, 12 do
					line.Size = UDim2.fromOffset(room + (12 - frame) * 10, 60)
					h.UIShim.advance(1 / 30)
				end
				h.UIShim.advance(0.5)
				if line.TextBounds.X > room + 1 then
					error(`BigMenusPop: the word is {line.TextBounds.X} wide in a box of {room}`)
				end
			end,
		},
	},
	close = function()
		if column then
			column:Destroy()
			column = nil
		end
		h.UI.closeAll()
	end,
}
