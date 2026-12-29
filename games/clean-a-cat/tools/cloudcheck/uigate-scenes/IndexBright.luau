--!nocheck
-- IndexBright (issue 5180, switch indexBright): the Index in strong colours. Cats part way (13 of 24 Common), Pets, Looks,
-- and Epic (a jump to a purple block, which the warm theme must leave as it is). Fails when a tab, a header, a found
-- card or a legend button has no strong face, when a header's count and bar disagree or stand apart, or when the bar's
-- fill and track are hard to tell apart.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function luminance(c)
	local function part(x)
		return if x <= 0.03928 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * part(c.R) + 0.7152 * part(c.G) + 0.0722 * part(c.B)
end

local function apart(a, b)
	local high, low = luminance(a), luminance(b)
	if high < low then
		high, low = low, high
	end
	return (high + 0.05) / (low + 0.05)
end

local function open(tabName, rarity)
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
			"indexKeep",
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
			"indexThin",
			"tabPics",
			"menuTidy",
			"smallFit",
			"barRound",
			"warmTheme",
			"epicLilac",
			"indexBright",
		}
	do
		h.flag(name, true)
	end
	local entries = h.indexMilestoneEntries(30)
	local rows = h.indexMilestoneRows(entries, {})
	for _, row in rows do
		row.claimed, row.reached = false, false
		row.have = math.min(row.have, row.need - 1)
	end
	h.UI.setIndex(entries, { Muffin = true }, 2)
	h.UI.setIndexMilestones(rows, {})
	h.UI.open("CatIndex")
	h.UI.showIndexTab(tabName, rarity, nil)
	h.UIShim.advance(1)
end

local function face(piece, what)
	if piece:FindFirstChild("BrightFace") == nil then
		error(`indexBright: {what} has no strong colour`, 0)
	end
end

local function check(tabName, rarity)
	open(tabName, rarity)
	local row = gui():FindFirstChild("TopRow", true)
	-- to another tab and back: each tab shows once, and only the picked one is yellow
	h.UI.showIndexTab(if tabName == "Pets" then "Cosmetics" else "Pets", nil, nil)
	h.UIShim.advance(0.5)
	h.UI.showIndexTab(tabName, rarity, nil)
	h.UIShim.advance(1)
	local shown = 0
	for _, button in row.Tabs:GetChildren() do
		if button:IsA("GuiObject") and button.Visible then
			shown += 1
			local tint = (button:FindFirstChild("Face") or button):FindFirstChild("BrightFace")
			local points = tint.Color.Keypoints
			local yellow = points[#points].Value:ToHex():upper() == "FFB52E"
			if yellow ~= (button.Name == tabName) then
				error(`indexBright: on {tabName} the {button.Name} tab has the wrong colour`, 0)
			end
		end
	end
	if shown ~= 3 then
		error(`indexBright: {shown} tabs show`, 0)
	end
	for _, name in { "Cats", "Pets", "Cosmetics" } do
		local button = row.Tabs[name]
		face(button:FindFirstChild("Face") or button, `the {name} tab`)
	end
	local heads, bars, cards = 0, 0, 0
	for _, piece in row.Parent.Main.Cards:GetChildren() do
		if piece:IsA("GuiObject") and piece.Visible and string.sub(piece.Name, 1, 4) == "Head" then
			heads += 1
			face(piece, piece.Name)
			local have, total = string.match(piece.Count.Text, "^(%d+)%s*/%s*(%d+)$")
			local bar = piece:FindFirstChild("Track") or piece:FindFirstChild("ThinTrack")
			if bar then
				bars += 1
				local fill = bar.Fill
				if apart(bar.BackgroundColor3, fill.BackgroundColor3) < 5 then
					error(`indexBright: {piece.Name}'s fill is hard to see on its track`, 0)
				end
				local share = tonumber(have) / tonumber(total)
				local drawn = if fill.Visible then fill.AbsoluteSize.X / bar.AbsoluteSize.X else 0
				-- (barRound) a fill is never shorter than its own round ends
				local ends = bar.AbsoluteSize.Y / bar.AbsoluteSize.X
				if drawn < share - 0.03 or drawn > ends + share * (1 - ends) + 0.03 then
					error(
						`indexBright: {piece.Name} says {piece.Count.Text} and its bar is {drawn} full`,
						0
					)
				end
				local gap = bar.AbsolutePosition.X
					- piece.Count.AbsolutePosition.X
					- piece.Count.AbsoluteSize.X
				if gap < 0 or gap > 16 then
					error(`indexBright: {piece.Name}'s count and bar stand {gap} px apart`, 0)
				end
			elseif
				bar == nil
				and piece:GetAttribute("DesignH") > 40
				and workspace.CurrentCamera.ViewportSize.Y > 500
			then
				error(`indexBright: {piece.Name} has no bar`, 0)
			end
		elseif
			piece:IsA("GuiObject")
			and piece.Visible
			and string.sub(piece.Name, 1, 4) == "Grid"
		then
			for _, card in piece:GetChildren() do
				if card:IsA("TextButton") and not card:FindFirstChild("Mark", true) then
					cards += 1
					face(card, card.Name)
				end
			end
		end
	end
	assert(heads > 0, "indexBright: no header drawn")
	print(`indexBright {tabName}: {heads} headers, {bars} bars, {cards} found cards`)
	for _, piece in gui():GetDescendants() do
		if piece:IsA("TextButton") and string.sub(piece.Name, 1, 4) == "Jump" and piece.Visible then
			face(piece, piece.Name)
		end
	end
end

local function scene(name, tabName, rarity)
	return {
		name,
		function()
			check(tabName, rarity)
		end,
	}
end

return {
	scenes = {
		scene("IndexBrightCats", "Cats"),
		scene("IndexBrightEpic", "Cats", "Epic"),
		scene("IndexBrightPets", "Pets"),
		scene("IndexBrightLooks", "Cosmetics"),
	},
	close = function()
		h.UI.close("CatIndex")
	end,
}
