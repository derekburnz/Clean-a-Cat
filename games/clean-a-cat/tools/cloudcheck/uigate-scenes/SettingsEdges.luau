--!nocheck
-- SettingsEdges (issue 3278, switch settingsEdges; Derek's phone picture of 2026-12-16): the fullest Settings a phone
-- shows (every row, the Songs dropdown and Skip, HUD size, the row cards) with the switch on. Without it the
-- scrolling list cut the left column's card outlines, the right column's cards ran under the scroll bar and the
-- Songs dropdown and Skip stood taller than their row's card. The gate's own strokeclip check only sees an outline
-- whose box is inside the list, and these boxes stood past it, so the scenes measure the pieces themselves and fail
-- through error(). They also hold the two later asks of the same day: on a PC the Songs dropdown starts right after the
-- row's note (it left a blank stretch), and the Profile tab's avatar photo is round inside its pill.
local h = ...

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local VIEW = {
	track = "xmasWish",
	shuffle = true,
	tracks = {
		{ id = "spaMusicA", name = "Warm Bubbles", kind = "spa" },
		{ id = "xmasWish", name = "Merry Christmas", kind = "xmas" },
	},
}

local function flags()
	h.flag("settingsCard", true)
	h.flag("settingsGrid", true)
	h.flag("menuContrast3", true)
	h.flag("shortMenuFit", true)
	h.flag("settingsDropdowns", true)
	h.flag("musicPlayer", true)
	h.flag("hudQuick", true)
	h.flag("hudSize", true)
	h.flag("rareShout", true)
	h.flag("hintsToggle", true)
	h.flag("shortText", true)
	h.flag("profile", true)
	h.flag("settingsEdges", true)
end

-- Every row card in the scrolling list: whole outline inside the list at the left, clear of the bar at the right, and
-- every control of the row inside the card's height.
local function measure()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local scroll = gui:FindFirstChild("GridScroll", true)
	if scroll == nil then
		error("SettingsEdges: no GridScroll")
	end
	-- every device: the Songs dropdown starts right after the row's note, with no blank stretch (a PC's wide row)
	local drop = gui:FindFirstChild("SongsDrop", true)
	local song = drop and drop.Parent
	local note = song and song:FindFirstChild("IconBox")
	if drop == nil or note == nil or not drop.Visible then
		error("SettingsEdges: no Songs dropdown")
	end
	local unit = note.AbsoluteSize.X / note.Size.X.Offset
	local blankRun = (drop.AbsolutePosition.X - (note.AbsolutePosition.X + note.AbsoluteSize.X))
		/ unit
	if blankRun > 40 or blankRun < 6 then
		error(
			`SettingsEdges: {math.floor(blankRun)} design px between the Songs row's note and its dropdown`
		)
	end
	-- the Profile tab's photo is round in its pill (a stand-in letter, where the photo cannot load, has no corners)
	for _, tab in gui:GetDescendants() do
		if tab.Name == "Profile" and tab:GetAttribute("WindowTab") then
			local photo = tab:FindFirstChild("Icon", true)
			if
				photo
				and photo:IsA("ImageLabel")
				and photo:FindFirstChildOfClass("UICorner") == nil
			then
				error("SettingsEdges: the Profile tab's photo is square")
			end
		end
	end
	if not scroll.Visible then
		return -- a screen tall enough for every row: nothing scrolls, nothing is cut
	end
	local scale = scroll.AbsoluteSize.X / scroll.Size.X.Offset
	local left = scroll.AbsolutePosition.X
	local right = left + scroll.AbsoluteSize.X - scroll.ScrollBarThickness * scale
	local seen = 0
	for _, card in scroll:GetDescendants() do
		if card.Name ~= "RowCard" or not card.Visible or not card.Parent.Visible then
			continue
		end
		seen += 1
		local row = card.Parent
		local stroke = 3 * scale
		local x1 = card.AbsolutePosition.X - stroke
		local x2 = card.AbsolutePosition.X + card.AbsoluteSize.X + stroke
		if x1 < left - 0.5 then
			error(
				`SettingsEdges: {row.Name}'s card is cut {math.floor((left - x1) * 10) / 10} px at the left`
			)
		end
		if x2 > right - 1 then
			error(
				`SettingsEdges: {row.Name}'s card runs {math.floor((x2 - right) * 10) / 10} px into the scroll bar`
			)
		end
		local top, bottom = card.AbsolutePosition.Y, card.AbsolutePosition.Y + card.AbsoluteSize.Y
		for _, piece in row:GetChildren() do
			if piece:IsA("GuiButton") and piece.Visible and piece.Name ~= "Slider" then
				local edge = 3 * scale
				local y1 = piece.AbsolutePosition.Y - edge
				local y2 = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y + edge
				if y1 < top - 0.5 or y2 > bottom + 0.5 then
					error(
						`SettingsEdges: {row.Name}'s {piece.Name} stands {math.floor(
							math.max(top - y1, y2 - bottom) * 10
						) / 10} px past its row card`
					)
				end
				if
					piece.AbsolutePosition.X + piece.AbsoluteSize.X + edge
					> card.AbsolutePosition.X + card.AbsoluteSize.X
				then
					error(
						`SettingsEdges: {row.Name}'s {piece.Name} stands past its row card's right side`
					)
				end
			end
		end
	end
	if seen < 6 then
		error(`SettingsEdges: only {seen} row cards found`)
	end
end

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
	h.UI.open("Settings")
end

return {
	scenes = {
		{
			"SettingsEdges",
			function()
				open()
				measure()
			end,
		},
		{
			-- with Send feedback and Reset my game under the list (a dev server)
			"SettingsEdgesButtons",
			function()
				h.flag("feedback", true)
				h.UI.setFeedback(true, 0, 3)
				h.UI.setCanReset(true)
				open()
				measure()
			end,
		},
	},
	close = function()
		settingsCard().setMusic(nil)
	end,
}
