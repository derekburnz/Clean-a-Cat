--!nocheck
-- IndexNoGoals (issue 4001, switch indexNoGoals): the Cat Index has no goal box beside its tabs, whatever the progress.
-- Going: nothing to claim, the tabs fill the row and the header in view says the next reward. One: a single waiting
-- reward still shows Claim all. OnePets: the same on the Pets tab, the tabs as wide as on Cats. Done: every step
-- claimed, no next reward line. Rare: the list at the Rare block. Special: the longest reward words. Fails on a goal box, a gap in the
-- row, a missing or extra Claim all, or a next reward line that is missing, cut or over the count.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function index(state, rarity, tabName)
	h.hud(true)
	h.UI.setCoins(999999)
	for _, name in
		{
			"catIndexWindow",
			"indexTabs",
			"indexOneList",
			"indexLegend",
			"legendPolish",
			"indexQuick",
			"indexMilestones",
			"indexNext",
			"indexClaimSeen",
			"indexSpecial",
			"specialVisitors",
			"moreCats",
			"claimAll",
			"claimAllMiddle",
			"claimAllTop",
			"indexNoGoals",
			"indexPlainBar",
		}
	do
		h.flag(name, true)
	end
	local entries = h.indexMilestoneEntries(if state == "going" then 5 else 30)
	local rows = h.indexMilestoneRows(entries, {})
	local waiting = 0
	for _, row in rows do
		row.claimed = state == "done"
		row.reached = row.claimed
		if state == "one" and waiting == 0 then
			row.reached = true
			row.have = row.need
			waiting = 1
		elseif not row.claimed then
			row.have = math.min(row.have, row.need - 1)
		end
	end
	h.UI.setIndex(entries, { Muffin = true }, 2)
	h.UI.setIndexMilestones(rows, {})
	h.UI.open("CatIndex")
	h.UI.showIndexTab("Cats", rarity, nil)
	local wide = gui():FindFirstChild("TopRow", true).Tabs.Cats.AbsoluteSize.X
	if tabName then
		h.UI.showIndexTab(tabName, nil, nil)
	end
	return wide
end

-- (indexPlainBar, issue 4003) the list's own bar, as the other windows have, with no pink track beside it, and every
-- header ending before it
local function wantPlainBar(where)
	local cats = gui():FindFirstChild("HeadCommon", true)
	local card = gui():FindFirstChild("TopRow", true).Parent
	local track = card:FindFirstChild("ScrollTrack", true)
	if track and track.Visible then
		error(`{where}: the pink scroll track still shows`)
	end
	if cats then
		local scroll = cats.Parent
		if scroll.ScrollBarThickness ~= 8 then
			error(`{where}: the list's bar is {scroll.ScrollBarThickness} px wide, wanted 8`)
		end
		if cats.Size.X.Offset > -(8 + 4) then
			error(`{where}: the headers run under the scroll bar`)
		end
	end
end

local function want(where, claim)
	wantPlainBar(where)
	local row = gui():FindFirstChild("TopRow", true)
	for _, child in row.Goals:GetChildren() do
		if child:IsA("Frame") then
			error(`{where}: a goal box still shows: {child.Head.Text}`)
		end
	end
	local top = row:FindFirstChild("ClaimAllTop")
	if (top ~= nil) ~= claim then
		error(`{where}: Claim all {if claim then "is missing" else "shows with nothing to claim"}`)
	end
	local last = top or row.Tabs.Cosmetics
	local short = row.AbsolutePosition.X
		+ row.AbsoluteSize.X
		- last.AbsolutePosition.X
		- last.AbsoluteSize.X
	-- (indexThin, issue 4594) on the shortest phones the thin tabs stand beside the window's X and end short of it
	if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("indexThin") then
		local SmallFit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SmallFit")
		short -= SmallFit.closeRoom() * row.Tabs.AbsoluteSize.X / row.Tabs.Size.X.Offset
	end
	if math.abs(short) > 4 then
		error(`{where}: the top row ends {math.floor(short)} px short of the window's edge`)
	end
	if
		top
		and row.Tabs.Cosmetics.AbsolutePosition.X + row.Tabs.Cosmetics.AbsoluteSize.X
			> top.AbsolutePosition.X
	then
		error(`{where}: the tabs run under Claim all`)
	end
end

-- the header of `rarity` says its next reward, whole and clear of the count (`text`: part of the words; nil: no line)
local function wantNext(where, rarity, text)
	local head = gui():FindFirstChild(`Head{rarity}`, true)
	local say = head and head:FindFirstChild("Next")
	if text == nil then
		if say then
			error(`{where}: {rarity} still says {say.Text}`)
		end
		return
	end
	if say == nil or string.find(say.Text, text, 1, true) == nil then
		error(`{where}: the {rarity} header does not say "{text}"`)
	end
	local words = game:GetService("TextService")
		:GetTextSize(say.Text, say.TextSize, say.Font, Vector2.new(10000, 1000)).X
	local box = say.AbsoluteSize.X / say.AbsoluteSize.Y * say.Size.Y.Offset -- design px
	if words > box then
		error(`{where}: "{say.Text}" is {math.floor(words)} px in a {math.floor(box)} px box`)
	end
	local beside = say.AbsolutePosition.Y
			< head.Count.AbsolutePosition.Y + head.Count.AbsoluteSize.Y - 1
		-- (indexBright) the count may stand on the line under it, before its bar
		and head.Count.AbsolutePosition.Y < say.AbsolutePosition.Y + say.AbsoluteSize.Y - 1
	local count = head.Count
	local k = count.AbsoluteSize.X / count.Size.X.Offset
	local countWords = game:GetService("TextService"):GetTextSize(
		count.Text,
		count.TextSize,
		count.Font,
		Vector2.new(10000, 1000)
	).X * k
	local countLeft = count.AbsolutePosition.X + count.AbsoluteSize.X - countWords
	if beside and say.AbsolutePosition.X + say.AbsoluteSize.X > countLeft + 1 then
		error(`{where}: the next reward runs into the count`)
	end
end

return {
	scenes = {
		{
			"IndexNoGoalsGoing",
			function()
				index("going")
				want("IndexNoGoalsGoing", false)
				wantNext("IndexNoGoalsGoing", "Common", " at ")
			end,
		},
		{
			"IndexNoGoalsOne",
			function()
				index("one")
				want("IndexNoGoalsOne", true)
				wantNext("IndexNoGoalsOne", "Common", " ready!")
			end,
		},
		{
			"IndexNoGoalsOnePets",
			function()
				local wide = index("one", nil, "Pets")
				want("IndexNoGoalsOnePets", true)
				local now = gui():FindFirstChild("TopRow", true).Tabs.Pets.AbsoluteSize.X
				if math.abs(now - wide) > 1 then
					error(`IndexNoGoalsOnePets: a tab is {now} px wide on Pets and {wide} on Cats`)
				end
			end,
		},
		{
			"IndexNoGoalsDone",
			function()
				index("done")
				want("IndexNoGoalsDone", false)
				wantNext("IndexNoGoalsDone", "Common", nil)
			end,
		},
		{
			"IndexNoGoalsRare",
			function()
				index("going", "Rare")
				want("IndexNoGoalsRare", false)
				wantNext("IndexNoGoalsRare", "Rare", " at ")
			end,
		},
		{
			"IndexNoGoalsSpecial",
			function()
				index("going", "Special")
				want("IndexNoGoalsSpecial", false)
				wantNext("IndexNoGoalsSpecial", "Special", " at ")
			end,
		},
	},
	close = function()
		h.UI.close("CatIndex")
	end,
}
