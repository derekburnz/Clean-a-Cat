--!nocheck
-- ListJumps (issue 5343): a list that is sent to a place lands on it on every screen size, as Studio counts
-- CanvasPosition (screen px). The songs dropdown opened on a song part way down, the Build window's lit row, the Shop's
-- column of tabs with a middle one open, and the CatPass opened at the player's level. Each fails when the list stops short of its place or runs past it.
local h = ...

local function inUi(name)
	return h.UIShim.require(`StarterPlayer.StarterPlayerScripts.Client.UI.{name}`)
end

local function shared(name)
	return h.UIShim.require(`ReplicatedStorage.Shared.{name}`)
end

local function pieces()
	return game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui")
		:GetDescendants()
end

local function top(piece)
	return piece.AbsolutePosition.Y
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

-- screen px `list` can still scroll down and has scrolled
local function rest(list)
	local most = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
	return most - list.CanvasPosition.Y, list.CanvasPosition.Y, most
end

local BUILD = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"buildCatalogue",
	"tierSlots",
	"menuIcons",
	"lockDark",
	"tierBar",
	"waitSeats",
	"catHotel",
	"buildPieces",
}

return {
	scenes = {
		{
			"ListJumpsSongs",
			function()
				for _, name in
					{ "settingsCard", "hudQuick", "hudSize", "musicPlayer", "settingsDropdowns" }
				do
					h.flag(name, true)
				end
				h.UI.showSettings({ music = 1, sounds = 1, hudSize = "large", rareShouts = true })
				local tracks = {}
				for i = 1, 14 do
					table.insert(tracks, { id = `song{i}`, name = `Song {i}`, kind = "spa" })
				end
				inUi("Settings").setMusic({ track = "song9", shuffle = false, tracks = tracks })
				h.UI.open("Settings")
				inUi("Settings").showSongList(true)
				h.UIShim.advance(1, 1 / 60)
				local list, picked
				for _, piece in pieces() do
					if piece:IsA("TextLabel") and piece.Text == "Song 9" then
						local over = piece:FindFirstAncestorWhichIsA("ScrollingFrame")
						if over and string.sub(over.Name, -4) == "List" and over.Visible then
							list, picked = over, piece:FindFirstAncestorWhichIsA("GuiButton")
						end
					end
				end
				assert(picked, "ListJumps: no picked song in an open list")
				local left, _, most = rest(list)
				assert(
					most > 20 and left > 5,
					"ListJumps: the song is at the list's end, so this look sees nothing"
				)
				local over = foot(list) - foot(picked)
				assert(
					picked.Visible and over > -1 and over < picked.AbsoluteSize.Y / 2,
					`ListJumps: the picked song ends {over} px over the list's foot, not right at it`
				)
				-- every option inside the list's view shows
				local shown = 0
				for _, item in list:GetDescendants() do
					if
						item:IsA("GuiButton")
						and foot(item) > top(list) + 2
						and top(item) < foot(list) - 2
					then
						assert(item.Visible, "ListJumps: a song in the list's view is hidden")
						shown += 1
					end
				end
				assert(shown >= 2, "ListJumps: fewer than two songs in view")
			end,
		},
		{
			"ListJumpsBuild",
			function()
				for _, name in BUILD do
					h.flag(name, true)
				end
				h.UI.setCoins(1000)
				local BuildViewRules, BuildWindow = shared("BuildViewRules"), inUi("BuildWindow")
				local function isOn(name)
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end
				local builds = BuildViewRules.builds({}, {}, 1000, isOn)
				BuildViewRules.numberPieces(builds, {}, 1)
				h.UI.setBuildOld(nil)
				h.UI.setBuild(
					builds,
					BuildViewRules.upgrades(isOn, function()
						return false
					end, "Ribbon")
				)
				h.UI.open("Build")
				h.UIShim.advance(1)
				local rows, list = {}, nil
				for _, row in builds do
					local button = BuildWindow.buttonFor(row.kind, row.id)
					if button then
						list = list or button:FindFirstAncestorWhichIsA("ScrollingFrame")
						table.insert(rows, { row = row, y = top(button) })
					end
				end
				table.sort(rows, function(a, b)
					return a.y < b.y
				end)
				local _, _, most = rest(list)
				-- the lowest row that can still stand at the list's top
				local aim
				for _, one in rows do
					if one.y - top(list) < most then
						aim = one.row
					end
				end
				if most > 20 and aim and aim ~= rows[1].row then
					BuildWindow.light(aim.kind, aim.id)
					h.UIShim.advance(1, 1 / 60)
					local at = BuildWindow.buttonFor(aim.kind, aim.id)
					while at.Parent ~= list do
						at = at.Parent
					end
					local off = top(at) - top(list)
					assert(
						math.abs(off) < 14 or rest(list) < 1,
						`ListJumps: the lit row {aim.id} starts {off} px from the list's top`
					)
				end
			end,
		},
		{
			"ListJumpsShopTabs",
			function()
				h.storeTabsState(true)
				for _, key in
					{ "codes", "shopLook", "looksPacks", "catPass", "edgeRoom", "shopOneBar" }
				do
					h.flag(key, true)
				end
				h.flag("shopTrim", false)
				h.UI.open("Shop")
				for _, id in { "Packs", "CatPass", "Boosts", "Crates", "Passes" } do
					h.UI.showShopTab(id)
					h.UIShim.advance(1, 1 / 60)
					local rail
					for _, piece in pieces() do
						if piece.Name == "Rail" and piece:FindFirstChild("Featured") then
							rail = piece
						end
					end
					local tab = rail and rail:FindFirstChild(id)
					if tab and rail:IsA("ScrollingFrame") then
						local left, gone = rest(rail)
						local off = (top(tab) + foot(tab)) / 2 - (top(rail) + foot(rail)) / 2
						assert(
							math.abs(off) < 18 or left < 1 and off > 0 or gone < 1 and off < 0,
							`ListJumps: the open tab {id} is {off} px from the middle of its column`
						)
					end
				end
			end,
		},
		{
			"ListJumpsPass",
			function()
				for _, key in { "catPass", "catPassPaid" } do
					h.flag(key, true)
				end
				local free = {}
				for level = 1, 13 do
					free[tostring(level)] = true
				end
				h.UI.setCatPass({
					season = 1,
					daysLeft = 23,
					points = 1340,
					level = 13,
					inLevel = 40,
					free = free,
					paid = {},
					owned = false,
					paidOn = true,
				}, 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(2, 1 / 60)
				for _, track in pieces() do
					if track.Name == "Track" and track:IsA("ScrollingFrame") then
						-- the next level is 14, with the one before it at the track's left
						local tile = track:FindFirstChild("Level13")
						assert(tile, "ListJumps: no level 13 on the track")
						local off = tile.AbsolutePosition.X - track.AbsolutePosition.X
						assert(
							math.abs(off) < 12,
							`ListJumps: level 13 stands {off} px from the track's left`
						)
						for level = 13, 15 do
							local one = track:FindFirstChild(`Level{level}`)
							assert(
								one and #one:GetChildren() > 0,
								`ListJumps: level {level} is in view and empty`
							)
						end
						return
					end
				end
				error("ListJumps: the levels did not open")
			end,
		},
	},
	close = function()
		inUi("Settings").showDropList("song", false)
		inUi("Settings").setMusic(nil)
		h.UI.setCatPass(nil, nil, false)
	end,
}
