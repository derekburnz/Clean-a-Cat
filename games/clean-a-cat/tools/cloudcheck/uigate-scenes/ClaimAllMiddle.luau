--!nocheck
-- ClaimAllMiddle (issue 3512, switch claimAllMiddle): the one Claim all look. Quests > Awards with three stars waiting:
-- the green Claim all centred in its row, its red count fully inside the window. The Cat Index with two steps reached
-- on different pages: the same Claim all, under the tabs in the tabbed Index (over the banner in the old one). Each
-- fails when the button is missing, not centred, or its red count pokes out of the scroller or the window.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function track(id, name, icon, count, target, stars, ready)
	return {
		id = id,
		name = name,
		icon = icon,
		count = count,
		target = target,
		stars = stars,
		tiers = 4,
		reward = "100 coins",
		ready = ready,
	}
end

local AWARDS = {
	tracks = {
		track("wash", "Wash cats", "Paw", 10, 10, 0, true),
		track("bows", "Bow Master", "Bow", 10, 10, 1, true),
		track("coins", "Big Earner", "Coins", 1000, 1000, 0, true),
		track("pets", "Pet Finder", "Gift", 20, 40, 1, false),
	},
	titles = {},
}

-- the button is shown, centred in its row, and its red count lies inside every clipping box above it
-- whether `inst` and every GuiObject above it are shown (a shut window keeps its old rows)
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

local function want(where)
	task.wait()
	local row = nil
	for _, d in gui():GetDescendants() do
		if d.Name == "ClaimAllRow" and shown(d) then
			row = d
			break
		end
	end
	if row == nil then
		error(`{where}: no Claim all row`)
	end
	local button = row:FindFirstChild("ClaimAll")
	local dot = button and button:FindFirstChild("Dot")
	if button == nil or dot == nil then
		error(`{where}: Claim all or its red count is missing`)
	end
	local rowMid = row.AbsolutePosition.X + row.AbsoluteSize.X / 2
	local mid = button.AbsolutePosition.X + button.AbsoluteSize.X / 2
	if math.abs(rowMid - mid) > 2 then
		error(`{where}: Claim all is {math.floor(mid - rowMid)} px off the middle`)
	end
	local top, bottom = dot.AbsolutePosition, dot.AbsolutePosition + dot.AbsoluteSize
	local node = row.Parent
	while node and not node:IsA("ScreenGui") do
		if node:IsA("GuiObject") and node.ClipsDescendants then
			local a, b = node.AbsolutePosition, node.AbsolutePosition + node.AbsoluteSize
			if top.X < a.X - 1 or top.Y < a.Y - 1 or bottom.X > b.X + 1 or bottom.Y > b.Y + 1 then
				error(`{where}: the red count is cut by {node.Name}`)
			end
		end
		node = node.Parent
	end
end

local function quests()
	h.flag("quests", true)
	h.flag("crateWindow", true)
	h.flag("questTabs", true)
	h.flag("dailyThree", true)
	h.flag("crateRow", true)
	h.flag("questPassAwards", true)
	h.flag("claimAll", true)
	h.flag("claimAllMiddle", true)
	h.UI.setAwards(AWARDS)
	h.UI.open("Quests")
	h.UI.questTab("awards")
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
	h.flag("claimAllTop", false) -- (issue 3597) its own row is the claimAllTop off look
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
			"ClaimAllMiddleQuests",
			function()
				quests()
				-- (issue 3780) dev's switch state pins questClaimRow on: the Quests Claim all is then in the tab row
				-- (scene QuestClaimRowAwards checks it), so its own row is checked only where that switch is off
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_questClaimRow") then
					return
				end
				want("ClaimAllMiddleQuests")
			end,
		},
		{
			"ClaimAllMiddleIndex",
			function()
				index()
				-- (issue 3597) dev's switch state pins claimAllTop on: the Index's Claim all is then at the top
				-- (scene ClaimAllTopIndex checks it), so its own row is checked only where that switch is off
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_claimAllTop") then
					return
				end
				want("ClaimAllMiddleIndex")
			end,
		},
	},
	close = function()
		h.UI.setAwards(nil)
		h.UI.close("CatIndex")
	end,
}
