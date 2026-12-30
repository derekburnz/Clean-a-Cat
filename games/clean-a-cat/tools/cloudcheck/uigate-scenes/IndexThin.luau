--!nocheck
-- IndexThin (issue 4594, switch indexThin): on a phone the Index's tabs, Claim all and rarity headers are thin one-line
-- bars that still take a full 44 px tap, and the list of cards is taller than with the switch off. Each scene draws the
-- same Index with the switch off first and measures it, then on. Going: no Claim all. One: Claim all beside the tabs.
-- Pets, Looks: those tabs. Jump: a legend jump still lands on its header. A tablet or computer must not change.
-- Fails on a thick bar, a short tap, a cut or overlapping word, a bar under the X, or a list that did not grow.
local h = ...

local FLAGS = {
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
	"tabPics",
	"menuTidy",
	"smallFit",
}

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function topRow()
	return gui():FindFirstChild("TopRow", true)
end

local function list()
	return topRow().Parent.Main.Cards
end

local function open(one, tabName, rarity)
	h.UI.close("CatIndex")
	local entries = h.indexMilestoneEntries(if one then 30 else 5)
	local rows = h.indexMilestoneRows(entries, {})
	local waiting = one
	for _, row in rows do
		row.claimed, row.reached = false, false
		if waiting then
			waiting = false
			row.reached, row.have = true, row.need
		else
			row.have = math.min(row.have, row.need - 1)
		end
	end
	h.UI.setIndex(entries, { Muffin = true }, 2)
	h.UI.setIndexMilestones(rows, {})
	h.UI.open("CatIndex")
	h.UI.showIndexTab(tabName, rarity, nil)
	h.UIShim.advance(0.5)
end

local function bottom(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local function right(piece)
	return piece.AbsolutePosition.X + piece.AbsoluteSize.X
end

local function words(where, label, k)
	local wide = game:GetService("TextService")
		:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(10000, 1000)).X * k
	if wide > label.AbsoluteSize.X + 1 then
		error(
			`{where}: "{label.Text}" is {math.floor(wide)} px in a {math.floor(label.AbsoluteSize.X)} px box`
		)
	end
end

local function check(where, one, tabName, rarity)
	h.hud(true)
	h.UI.setCoins(999999)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.75, 1.3)
	local phone = view.Y / scale < 560
	h.flag("indexThin", false)
	open(one, tabName, rarity)
	local before = list().AbsoluteSize.Y
	local rowBefore = topRow().AbsoluteSize.Y
	h.flag("indexThin", true)
	open(one, tabName, rarity)
	local row, now = topRow(), list().AbsoluteSize.Y
	if not phone then
		if math.abs(now - before) > 1 or math.abs(row.AbsoluteSize.Y - rowBefore) > 1 then
			error(`{where}: the Index changed on a screen that is no phone`)
		end
		return
	end
	print(`{where}: bars {rowBefore} to {row.AbsoluteSize.Y} px, list {before} to {now} px`)
	if row.AbsoluteSize.Y > 32 then
		error(`{where}: the top bars are {row.AbsoluteSize.Y} px tall, wanted 32 at most`)
	end
	-- a dev size pins the switch on, so there is no "before" to measure there
	if rowBefore > 32 and now < before + 18 then
		error(`{where}: the list is {now} px tall, {before} before: it did not get the room`)
	end
	local close = nil
	local above = row
	while above.Parent and close == nil do
		above = above.Parent
		close = above:FindFirstChild("Close", true)
	end
	assert(close, `{where}: no X found`)
	local taps = { row.Tabs.Cats, row.Tabs.Pets, row.Tabs.Cosmetics }
	local top = row:FindFirstChild("ClaimAllTop")
	assert((top ~= nil) == one, `{where}: Claim all is missing or extra`)
	if top then
		table.insert(taps, top.ClaimAll)
	end
	for index, button in taps do
		if button.AbsoluteSize.Y < 44 then
			error(`{where}: {button.Name} takes a tap only {button.AbsoluteSize.Y} px tall`)
		end
		if button.Face.AbsoluteSize.Y > 32 then
			error(`{where}: {button.Name} is drawn {button.Face.AbsoluteSize.Y} px tall`)
		end
		local after = taps[index + 1]
		if after and right(button) > after.AbsolutePosition.X then
			error(`{where}: {button.Name} runs into {after.Name}`)
		end
		-- the bar itself; the clear room round it may reach the X, which lies over it and takes its own taps
		if
			right(button) > close.AbsolutePosition.X
			and button.Face.AbsolutePosition.Y < bottom(close) - 3
		then
			error(`{where}: {button.Name} is under the X`)
		end
		if index <= 3 then
			local face = button.Face
			local k = face.AbsoluteSize.Y / face.Size.Y.Offset
			words(where, face:FindFirstChild("Name"), k)
			local count = face:FindFirstChild("Count")
			if count then
				words(where, count, k)
			end
			-- the picture stays however short the room is: many players cannot read
			local pic = face:FindFirstChild("TabPic")
			if pic == nil or pic.AbsoluteSize.X < 16 then
				error(`{where}: the {button.Name} tab has no picture, or one too small to read`)
			end
		end
	end
	local head = nil
	for _, piece in list():GetChildren() do
		if head == nil and string.sub(piece.Name, 1, 4) == "Head" and piece.Visible then
			head = piece
		end
	end
	assert(head and head:FindFirstChild("Track") == nil, `{where}: a rarity header kept its bar`)
	if rarity then
		local at = gui():FindFirstChild(`Head{rarity}`, true).AbsolutePosition.Y
			- list().AbsolutePosition.Y
		if at < 0 or at > 12 then
			error(`{where}: the jump to {rarity} stopped {math.floor(at)} px from its header`)
		end
	end
end

local function scene(name, one, tabName, rarity)
	return {
		name,
		function()
			check(name, one, tabName, rarity)
		end,
	}
end

return {
	scenes = {
		scene("IndexThinGoing", false, "Cats"),
		scene("IndexThinOne", true, "Cats"),
		scene("IndexThinPets", true, "Pets"),
		scene("IndexThinLooks", false, "Cosmetics"),
		scene("IndexThinJump", false, "Cats", "Rare"),
	},
	close = function()
		h.UI.close("CatIndex")
	end,
}
