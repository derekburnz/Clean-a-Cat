--!nocheck
-- ClaimAllTop (issue 3597, switch claimAllTop): the Cat Index's green Claim all sits at the right end of the tabs and
-- goals row, not in a row of its own. Fails when the button is missing, a ClaimAllRow still shows, the button is not
-- at the row's right edge, it overlaps the goals or the tabs, or any part of it (the red count too) is cut by a
-- clipping parent.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function shown(inst)
	local node = inst
	while node and not node:IsA("PlayerGui") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		if node:IsA("LayerCollector") and not node.Enabled then
			return false
		end
		node = node.Parent
	end
	return true
end

local function inside(inner, outer)
	local a, b = inner.AbsolutePosition, inner.AbsolutePosition + inner.AbsoluteSize
	local c, d = outer.AbsolutePosition, outer.AbsolutePosition + outer.AbsoluteSize
	return a.X >= c.X - 1 and a.Y >= c.Y - 1 and b.X <= d.X + 1 and b.Y <= d.Y + 1
end

local function apart(one, two)
	local a, b = one.AbsolutePosition, one.AbsolutePosition + one.AbsoluteSize
	local c, d = two.AbsolutePosition, two.AbsolutePosition + two.AbsoluteSize
	return b.X <= c.X + 1 or d.X <= a.X + 1 or b.Y <= c.Y + 1 or d.Y <= a.Y + 1
end

local function want(where)
	-- (issue 4705) at rest: with Roblox's largest text the px it adds do not shrink with the window's opening pop, so for a
	-- few frames the words are wider beside the button than they are once it is open
	h.UIShim.advance(3)
	local top = nil
	for _, d in gui():GetDescendants() do
		if d.Name == "ClaimAllRow" and shown(d) then
			error(`{where}: Claim all still has its own row`)
		end
		if d.Name == "ClaimAllTop" and shown(d) then
			top = d
		end
	end
	if top == nil then
		error(`{where}: no Claim all at the top`)
	end
	local row = top.Parent
	if row.Name ~= "TopRow" then
		error(`{where}: Claim all is in {row.Name}, not the top row`)
	end
	local button = top:FindFirstChild("ClaimAll")
	local dot = button and button:FindFirstChild("Dot", true)
	if button == nil or dot == nil then
		error(`{where}: Claim all or its red count is missing`)
	end
	local rowRight = row.AbsolutePosition.X + row.AbsoluteSize.X
	local right = top.AbsolutePosition.X + top.AbsoluteSize.X
	-- (indexThin, issue 4594) on the shortest phones the thin row stands beside the window's X and ends short of it
	if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("indexThin") then
		local SmallFit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SmallFit")
		rowRight -= SmallFit.closeRoom() * row.Tabs.AbsoluteSize.X / row.Tabs.Size.X.Offset
	end
	if math.abs(rowRight - right) > 2 then
		error(
			`{where}: Claim all ends {math.floor(rowRight - right)} px short of the top row's right edge`
		)
	end
	for _, name in { "Tabs", "Goals" } do
		local other = row:FindFirstChild(name)
		if other and not apart(top, other) then
			error(`{where}: Claim all overlaps the {name}`)
		end
	end
	for _, piece in { button, dot } do
		local node = top.Parent
		while node and not node:IsA("ScreenGui") do
			if node:IsA("GuiObject") and node.ClipsDescendants and not inside(piece, node) then
				error(`{where}: {piece.Name} is cut by {node.Name}`)
			end
			node = node.Parent
		end
	end
	if not inside(dot, button) then
		error(`{where}: the red count pokes out of the button`)
	end
end

local function index()
	h.hud(true)
	h.UI.setCoins(999999)
	h.flag("catIndexWindow", true)
	h.flag("indexTabs", true)
	h.flag("indexOneList", true)
	h.flag("indexMilestones", true)
	h.flag("indexNext", true)
	h.flag("claimAll", true)
	h.flag("claimAllMiddle", true)
	h.flag("claimAllTop", true)
	local entries = h.indexMilestoneEntries(30)
	h.UI.setIndex(entries, { Muffin = true }, 2)
	local rows = h.indexMilestoneRows(entries, {})
	-- two steps waiting: the first reached row's group and one more
	local ready = 0
	for _, row in rows do
		if row.reached and not row.claimed then
			ready += 1
		end
	end
	if ready < 2 then
		for _, row in rows do
			if ready >= 2 then
				break
			end
			if not row.reached then
				row.reached = true
				row.have = row.need
				ready += 1
			end
		end
	end
	h.UI.setIndexMilestones(rows, {})
	h.UI.close("Quests")
	h.UI.open("CatIndex")
	h.UI.showIndexTab("Cats", nil, nil) -- (indexQuick) draws now, not at the frame's end
end

return {
	scenes = {
		{
			"ClaimAllTopIndex",
			function()
				index()
				want("ClaimAllTopIndex")
			end,
		},
	},
	close = function()
		h.UI.close("CatIndex")
		h.flag("claimAllTop", false)
	end,
}
