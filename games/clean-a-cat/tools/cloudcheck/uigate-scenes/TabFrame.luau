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
				table.insert(seen, { name = name, top = top, height = height })
			end
		end
	end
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
	},
	close = function()
		h.UI.closeAll()
		for _, name in { "quests", "questTabs", "questPassAwards", "passButton" } do
			if quests[name] ~= nil then
				h.flag(name, quests[name])
			end
		end
		table.clear(quests)
	end,
}
