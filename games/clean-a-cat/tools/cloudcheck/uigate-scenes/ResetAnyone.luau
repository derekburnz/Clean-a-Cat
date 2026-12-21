--!nocheck
-- ResetAnyone (issue 3783, switch resetAnyone; Derek 2026-12-21: "add a reset save button in settings to bottom right
-- and make players confirm it"): Settings with the Reset save row, then its confirm open. The row must be the bottom
-- right one of the grid (the right column's last, as low as any row), and the confirm's pieces must sit inside the
-- card; the scenes fail through error() otherwise.
local h = ...

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local VIEW = {
	track = "spaMusicA",
	shuffle = true,
	tracks = { { id = "spaMusicA", name = "Warm Bubbles", kind = "spa" } },
}

local function flags()
	h.flag("musicPlayer", true)
	h.flag("shortText", true)
	h.flag("windowRoom", true)
	h.flag("settingsCard", true)
	h.flag("settingsGrid", true)
	h.flag("menuContrast3", true)
	h.flag("shortMenuFit", true)
	h.flag("settingsDropdowns", true)
	h.flag("hudQuick", true)
	h.flag("hudSize", true)
	h.flag("rareShout", true)
	h.flag("hintsToggle", true)
	h.flag("settingsEdges", true)
	h.flag("resetAnyone", true)
end

-- The fullest Settings a player sees (as SettingsEdges opens it), with the server's CanResetSave.
local function open()
	flags()
	h.UI.showSettings({
		music = 0.5,
		sounds = 0.5,
		lessShake = false,
		lessSparkle = false,
		hudSize = "normal",
		rareShouts = true,
	})
	settingsCard().setMusic(VIEW)
	h.UI.setVisitors(true)
	h.UI.setCanReset(true)
	h.UI.open("Settings")
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function rowAtBottomRight()
	local row = gui():FindFirstChild("resetSave", true)
	if row == nil or not row.Visible then
		error("ResetAnyone: no Reset save row")
	end
	local column = row.Parent
	if column == nil or column.Name ~= "Column2" then
		error(
			`ResetAnyone: the Reset save row is in {column and column.Name or "nothing"}, not the right column`
		)
	end
	local bottom = row.AbsolutePosition.Y + row.AbsoluteSize.Y
	for _, other in column.Parent:GetDescendants() do
		if
			other:IsA("GuiObject")
			and other.Visible
			and other.Parent
			and other.Parent.Name:match("^Column")
		then
			if other.AbsolutePosition.Y + other.AbsoluteSize.Y > bottom + 2 then
				error(`ResetAnyone: {other.Name} sits lower than the Reset save row`)
			end
		end
	end
	-- the whole row is the button (as a switch row is): 44 px to tap, with its red Reset pill
	if row:FindFirstChild("Pill") == nil or row.AbsoluteSize.Y < 44 then
		error(
			`ResetAnyone: the Reset save row is {row.AbsoluteSize.Y} px tall or has no Reset pill`
		)
	end
end

local function confirmInside()
	local panel = gui():FindFirstChild("ResetConfirm", true)
	if panel == nil or not panel.Visible then
		error("ResetAnyone: the confirm did not open")
	end
	local left, top = panel.AbsolutePosition.X, panel.AbsolutePosition.Y
	local right, bottom = left + panel.AbsoluteSize.X, top + panel.AbsoluteSize.Y
	for _, name in { "Top", "Goes", "Keep", "Back", "Go" } do
		local piece = panel:FindFirstChild(name, true)
		if piece == nil then
			error(`ResetAnyone: the confirm has no {name}`)
		end
		local x, y = piece.AbsolutePosition.X, piece.AbsolutePosition.Y
		if
			x < left
			or y < top
			or x + piece.AbsoluteSize.X > right + 1
			or y + piece.AbsoluteSize.Y > bottom + 1
		then
			error(`ResetAnyone: the confirm's {name} runs past the card`)
		end
	end
	local back = panel:FindFirstChild("Back", true)
	if back.AbsoluteSize.Y < 44 then
		error(
			`ResetAnyone: Keep playing is {back.AbsoluteSize.Y} px tall, under the 44 px tap size`
		)
	end
end

return {
	scenes = {
		{
			"ResetAnyoneRow",
			function()
				open()
				task.wait()
				rowAtBottomRight()
				-- a phone's list scrolls: show its bottom, where the row is
				local scroll = gui():FindFirstChild("GridScroll", true)
				if scroll and scroll.Visible then
					scroll.CanvasPosition = Vector2.new(0, 100000)
				end
			end,
		},
		{
			"ResetAnyoneConfirm",
			function()
				open()
				settingsCard().showResetConfirm(true)
				task.wait(0.2) -- the window settles its scale, then the buttons their tap size
				confirmInside()
			end,
		},
	},
	close = function()
		settingsCard().showResetConfirm(false)
		settingsCard().setMusic(nil)
		h.UI.setCanReset(false)
		h.flag("resetAnyone", false)
	end,
}
