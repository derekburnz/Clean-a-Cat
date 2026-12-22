--!nocheck
-- IndexDoneGone (issue 3931, switch indexDoneGone): a finished goal has no box beside the Cat Index's tabs. All: every
-- step claimed, no box at all. Rare: only the Rare goal finished, with the Rare cats in view the Index goal is alone.
-- Whole: only the whole Index's goal finished, the rarity in view keeps its box. Fails on an "all done" box or when a
-- goal still going is missing.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

-- a switch as this run has it (dev's switch state keeps every switch on, whatever the scene asks)
local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- the goal boxes shown are exactly `want` (the first word of each)
local function wantGoals(where, want)
	local goals = gui():FindFirstChild("Goals", true)
	if goals == nil then
		error(`{where}: no goals row`)
	end
	local seen = {}
	for _, pill in goals:GetChildren() do
		if pill:IsA("Frame") then
			local text = pill.Head.Text
			if string.find(text, "all done", 1, true) then
				error(`{where}: a finished goal still shows: {text}`)
			end
			table.insert(seen, (string.match(text, "^%a+")))
		end
	end
	table.sort(seen)
	if isOn("indexNoGoals") then
		want = { "" } -- (issue 4001) dev's switch state: no box at all
	end
	local got = table.concat(seen, " ")
	if not table.find(want, got) then
		error(`{where}: goals shown "{got}", wanted "{table.concat(want, '" or "')}"`)
	end
end

-- the Index with every cat washed and the steps `claimed(row)` picks claimed, at the `rarity` block
local function index(rarity, claimed)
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
			"moreCats",
			"indexDoneGone",
		}
	do
		h.flag(name, true)
	end
	h.flag("indexNoGoals", false) -- (issue 4001) no box at all with it on
	local entries = h.indexMilestoneEntries(1000)
	local rows = h.indexMilestoneRows(entries, {})
	for _, row in rows do
		row.claimed = claimed(row)
		if not row.claimed then
			-- still going, nothing to claim: a waiting Claim (indexClaimSeen, on at the dev sizes) would take the box
			row.reached = false
			row.have = row.need - 1
		end
	end
	h.UI.setIndex(entries, {}, 3)
	h.UI.setIndexMilestones(rows, {})
	h.UI.open("CatIndex")
	h.UI.showIndexTab("Cats", rarity, nil)
end

return {
	scenes = {
		{
			"IndexDoneGoneAll",
			function()
				index("Rare", function()
					return true
				end)
				wantGoals("IndexDoneGoneAll", { "" })
			end,
		},
		{
			"IndexDoneGoneRare",
			function()
				index("Rare", function(row)
					return row.group == "Rare"
				end)
				wantGoals("IndexDoneGoneRare", { "Index" })
			end,
		},
		{
			"IndexDoneGoneWhole",
			function()
				index("Rare", function(row)
					return row.group == "Index"
				end)
				wantGoals("IndexDoneGoneWhole", { "Rare" })
			end,
		},
	},
	close = function()
		h.UI.close("CatIndex")
	end,
}
