--!nocheck
-- TabFrame (issue 3223, switch tabFrame): the tabs of one window group fill one frame. Each scene opens a group's
-- windows in turn, twice (the second round knows every tab's height), and fails (a script error, which the gate
-- counts) when a tab's card on the second round has another top edge or height than the group's first, or when a card
-- leaves the room. Checked in dev's switch state only; a group whose windows a size does not have is left out.
local h = ...

local function cardOf(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card then
				return card, piece
			end
		end
	end
	return nil
end

-- the quest switches as they were before TabFrameQuests, put back in close
local quests = {}

local function framed(names)
	-- only in dev's switch state: there the windows are tab groups and every switch the frame needs is on. With the
	-- switches as they ship (off) these windows are no groups, and a few turned on by hand is a state no player has
	if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_tabFrame") ~= true then
		return
	end
	h.hud(true)
	local seen = {}
	for round = 1, 2 do
		for _, name in names do
			pcall(h.UI.open, name)
			h.UIShim.advance(1.2)
			local card, layer = cardOf(name)
			if card and round == 2 then
				local top, height = card.AbsolutePosition.Y, card.AbsoluteSize.Y
				local roomTop = layer.AbsolutePosition.Y
				local roomBottom = roomTop + layer.AbsoluteSize.Y
				if top < roomTop - 0.5 or top + height > roomBottom + 0.5 then
					error(
						string.format(
							"tabFrame: %s spans %.1f to %.1f, out of the room %.1f to %.1f",
							name,
							top,
							top + height,
							roomTop,
							roomBottom
						)
					)
				end
				-- (roomFill, issue 3646) only tabs of one group share a frame: with questPassAwards and passButton on
				-- (dev) the CatPass and the Trophies are windows of their own, whose heights matched only by chance
				local tabs =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
				local lead = tabs.lead(name)
				local shown = lead == name
				for _, tab in (if lead then tabs.tabsOf(lead) else {}) do
					if tab.window == name and tab.shown() then
						shown = true
					end
				end
				table.insert(
					seen,
					{ name = name, top = top, height = height, lead = if shown then lead else nil }
				)
			end
		end
	end
	local lead = seen[1] and seen[1].lead
	local grouped = {}
	for _, s in seen do
		if s.lead ~= nil and s.lead == lead then
			table.insert(grouped, s)
		end
	end
	seen = grouped
	if #seen < 2 then
		return -- this size or state has no such group
	end
	for _, s in seen do
		if math.abs(s.top - seen[1].top) > 1 or math.abs(s.height - seen[1].height) > 2 then
			local parts = {}
			for _, t in seen do
				table.insert(
					parts,
					string.format("%s top %.1f height %.1f", t.name, t.top, t.height)
				)
			end
			error("tabFrame: the tabs of one group differ: " .. table.concat(parts, ", "))
		end
	end
end

-- (tabFrameFirst, issue 3243) The first open of a group in a visit: nothing remembered, `names` opened in turn and
-- the first once more. Fails when the first card leaves uneven room above and below it (it hung from the top of the
-- room with blank room under it), when a later tab's card has another top edge (the tab row moved) or a shorter
-- frame, or, where the first frame was the whole room, any other height. (A first card with room to spare may still
-- be followed by a taller tab never drawn before: that frame grows once, downwards.) Then the group is closed and
-- its first window opened again: in the middle of the room too.
local EVEN = 12 -- screen px the room above the card (its tab row's taps counted) and below it may differ by
-- the same for the open after: a tall plain window on a notch phone keeps its X's 21 px above the card although the
-- X tucks into the corner there (any window does, tab group or not; seen only in a full run, Pets at 844 x 390 with
-- a notch: 25 px above, 4.5 below)
local EVEN_AGAIN = 24
local function first(names)
	local pins = game:GetService("ReplicatedStorage")
	if pins:GetAttribute("UIGatePin_tabFrameFirst") ~= true then
		return
	end
	h.hud(true)
	h.UI.closeAll()
	h.UIShim.advance(1.5) -- past the second a closed group keeps its place
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	local order = table.clone(names)
	table.insert(order, names[1])
	-- then closed and opened again, every tab's height known now: the frame is in the middle, not at the top edge
	-- the first open's whole room frame left behind
	table.insert(order, "")
	table.insert(order, names[1])
	local seen = {}
	local again = nil
	for i, name in order do
		if name == "" then
			h.UI.closeAll()
			h.UIShim.advance(1.5)
			continue
		end
		pcall(h.UI.open, name)
		h.UIShim.advance(1.2)
		local card, layer = cardOf(name)
		if card == nil then
			return -- this size or state has no such window
		end
		local top, height = card.AbsolutePosition.Y, card.AbsoluteSize.Y
		local roomTop = layer.AbsolutePosition.Y
		local roomBottom = roomTop + layer.AbsoluteSize.Y
		local tabsTop = top
		for _, item in card:GetDescendants() do
			-- the tab row's taps and an X that stands above the card take room above it too
			if item:IsA("GuiButton") and item.Visible and item.AbsoluteSize.Y > 0 then
				tabsTop = math.min(tabsTop, item.AbsolutePosition.Y)
			end
		end
		local at = {
			name = name,
			top = top,
			height = height,
			above = tabsTop - roomTop,
			cardAbove = top - roomTop,
			below = roomBottom - (top + height),
		}
		if i == #order then
			again = at
		else
			table.insert(seen, at)
		end
	end
	local parts = {}
	for _, t in seen do
		table.insert(
			parts,
			string.format(
				"%s top %.1f height %.1f above %.1f below %.1f",
				t.name,
				t.top,
				t.height,
				t.above,
				t.below
			)
		)
	end
	local line = table.concat(parts, ", ")
	-- in the middle: the card itself (its X may stand out above it), or, for a card that fills the room, the card with
	-- its tab row's taps and its X
	local function uneven(at, even)
		return at.below < -0.5
			or at.above < -0.5
			or math.min(math.abs(at.above - at.below), math.abs(at.cardAbove - at.below)) > even
	end
	local one = seen[1]
	if uneven(one, EVEN) then
		error("tabFrameFirst: the first open is not in the middle of the room: " .. line)
	end
	if uneven(again, EVEN_AGAIN) then
		error(
			string.format(
				"tabFrameFirst: opened again, %s is not in the middle: card %.1f, with its taps %.1f, below %.1f; first visit: %s",
				again.name,
				again.cardAbove,
				again.above,
				again.below,
				line
			)
		)
	end
	local whole = one.above <= EVEN and one.below <= EVEN
	local tallest = one.height
	for _, s in seen do
		if
			math.abs(s.top - one.top) > 1
			or s.height < tallest - 2
			or (whole and math.abs(s.height - one.height) > 2)
		then
			error("tabFrameFirst: the frame moved after the first open: " .. line)
		end
		tallest = math.max(tallest, s.height)
	end
end

return {
	scenes = {
		{
			"TabFrameUpgrade",
			function()
				framed({ "Build", "Supplies" })
			end,
		},
		{
			"TabFrameQuests",
			function()
				for _, name in { "quests", "questTabs", "questPassAwards", "passButton" } do
					if quests[name] == nil then
						quests[name] = game:GetService("ReplicatedStorage")
							:GetAttribute("LiveFlag_" .. name) == true
					end
					h.flag(name, true)
				end
				-- (roomFill, issue 3646) the trophies as a player has them (every track at its first tier): with none
				-- set the tab was a blank page the emptyspace check rightly flagged, a state play never shows
				local rules = h.UIShim.require("ReplicatedStorage.Shared.AchievementRules")
				local card =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.AchievementCard")
				card.set(rules.rows(rules.clean({ counts = { wash = 3 } }), function()
					return true
				end))
				framed({ "Quests", "CatPass", "Achievements" })
			end,
		},
		{
			"TabFrameSettings",
			function()
				framed({ "Settings", "Profile" })
			end,
		},
		{
			"TabFramePets",
			function()
				framed({ "Pets", "Cosmetics" })
			end,
		},
		{
			"TabFrameFirstPets",
			function()
				first({ "Pets", "Cosmetics" })
			end,
		},
		{
			"TabFrameFirstLooks",
			function()
				first({ "Cosmetics", "Pets" })
			end,
		},
		{
			"TabFrameFirstAdvent",
			function()
				-- the calendar is a tab of the daily check in while it is offered (Scenes.close puts it away)
				h.UI.setCheckin(1, 0, true)
				local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
				local at = os.time({ year = 2026, month = 12, day = 9, hour = 12 })
				h.UI.setAdvent(
					true,
					true,
					{ doors = AdventRules.doors({}, at, true), nextText = "" }
				)
				first({ "Advent", "Checkin" })
			end,
		},
		{
			"TabFrameFirstGift",
			function()
				local player = game:GetService("Players").LocalPlayer
				player:SetAttribute("GiftLit", true)
				player:SetAttribute("GiftClaimed", false)
				-- (rewardsOne, issue 3529) with the switch on, Play gifts is a tab of the Rewards window only once its
				-- clock has come (offered), as in play; opened unoffered it stood in no group's list, so the first
				-- frame never knew its height
				local side =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				side.setOffered("PlayGifts", true)
				first({ "Gift", "PlayGifts" })
				side.setOffered("PlayGifts", false)
			end,
		},
		{
			"TabFrameFirstIndex",
			function()
				first({ "IndexTabs" }) -- alone in its group while Pets and Looks have their own icons
			end,
		},
		{
			"TabFrameFirstUpgrade",
			function()
				first({ "Build", "Supplies" })
			end,
		},
		{
			"TabFrameFirstSettings",
			function()
				first({ "Profile", "Settings" })
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		local player = game:GetService("Players").LocalPlayer
		player:SetAttribute("GiftLit", nil)
		player:SetAttribute("GiftClaimed", nil)
		for _, name in { "quests", "questTabs", "questPassAwards", "passButton" } do
			if quests[name] ~= nil then
				h.flag(name, quests[name])
			end
		end
		table.clear(quests)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.AchievementCard").set({})
	end,
}
