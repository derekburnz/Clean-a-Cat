--!nocheck
-- IndexKeep (issue 4285, switch indexKeep): the Index keeps its cards, headers, legend and tabs between redraws. The
-- scene goes the way a player does (Cats, Pets, Looks, Cats again, a new stamp, a New! mark gone, a claim) and fails
-- when what shows differs from the same state drawn fresh with the switch off (every piece's class, name, words,
-- picture, place, size and colours; a dev size pins the switch on, so there both are kept), when a stamp or a tab tap
-- builds a card again that did not change, when a card's popout says something old, or when another tab's kept
-- pieces can be seen or found by name.
local h = ...

-- seconds: long enough for the words to have settled (UI/TextRoom, issue 4718): with Roblox's largest text a word is
-- fitted to its box a moment after it is drawn, and the two drawings are compared at rest
local REST = 3

local FLAGS = {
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

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function stamps(count, new, claims)
	local entries = h.indexMilestoneEntries(count)
	h.UI.setIndex(entries, new, 2)
	h.UI.setIndexMilestones(h.indexMilestoneRows(entries, claims or {}), {})
	h.UIShim.advance(0.2)
end

local function show(tab)
	h.UI.showIndexTab(tab, nil, nil)
	h.UIShim.advance(0.2)
end

local function stack()
	return gui():FindFirstChild("TopRow", true).Parent
end

local function rgb(colour)
	return string.format("%.3f,%.3f,%.3f", colour.R, colour.G, colour.B)
end

-- every piece that shows, in the order a player sees them, one line each
local function look()
	local out = {}
	local function walk(piece, path)
		if piece:IsA("GuiObject") and not piece.Visible then
			return
		end
		local line = { path, piece.ClassName }
		if piece:IsA("GuiObject") then
			table.insert(line, tostring(piece.LayoutOrder))
			table.insert(line, tostring(piece.Position))
			table.insert(line, tostring(piece.Size))
			table.insert(line, rgb(piece.BackgroundColor3))
			table.insert(line, tostring(piece.AbsolutePosition))
			table.insert(line, tostring(piece.AbsoluteSize))
		end
		if piece:IsA("TextLabel") or piece:IsA("TextButton") then
			table.insert(line, piece.Text)
			table.insert(line, tostring(piece.TextSize))
			table.insert(line, rgb(piece.TextColor3))
		elseif piece:IsA("ImageLabel") then
			table.insert(line, piece.Image)
		elseif piece:IsA("UIStroke") then
			table.insert(line, rgb(piece.Color))
			table.insert(line, tostring(piece.Thickness))
		end
		table.insert(out, table.concat(line, " "))
		for _, child in piece:GetChildren() do
			walk(child, `{path}/{child.Name}`)
		end
	end
	walk(stack(), "")
	table.sort(out)
	return out
end

local function same(where, kept, fresh)
	for index = 1, math.max(#kept, #fresh) do
		if kept[index] ~= fresh[index] then
			error(`{where}: kept "{kept[index]}", drawn fresh "{fresh[index]}"`)
		end
	end
end

local function cards()
	local out, count = {}, 0
	for _, grid in stack().Main.Cards:GetChildren() do
		if string.sub(grid.Name, 1, 4) == "Grid" then
			if not grid.Visible then
				error(`IndexKeep: {grid.Name} is hidden but still goes by its name`)
			end
			for _, card in grid:GetChildren() do
				if card:IsA("TextButton") then
					out[card.Name] = card
					count += 1
				end
			end
		end
	end
	return out, count
end

-- how many of `before`'s cards were built again
local function rebuilt(before)
	local now = cards()
	local again = 0
	for id, card in before do
		if now[id] ~= card then
			again += 1
		end
	end
	return again
end

local STEPS = {
	{ "Pets", 4, { Muffin = true }, "Pets" },
	{ "Cosmetics", 4, { Muffin = true }, "Cosmetics" },
	{ "CatsAgain", 4, { Muffin = true }, "Cats" },
	{ "Stamp", 5, { Muffin = true }, "Cats" },
	{ "StampOnPets", 7, { Muffin = true }, "Pets" },
	{ "MarkGone", 7, {}, "Cats" },
	{ "Many", 30, {}, "Cats" },
	{ "Fewer", 4, { Muffin = true }, "Cats" },
}

-- the window as `STEPS` leave it one after another (kept), or each drawn by itself from nothing (fresh)
local function walkSteps()
	local out = {}
	for _, step in STEPS do
		stamps(step[2], step[3])
		show(step[4])
		h.UIShim.advance(REST)
		out[step[1]] = look()
	end
	return out
end

return {
	scenes = {
		{
			"IndexKeep",
			function()
				h.hud(true)
				for _, name in FLAGS do
					h.flag(name, true)
				end
				h.flag("indexKeep", false)
				h.UI.setPets(
					{ { id = 1, kind = "Clover", star = 1 }, { id = 2, kind = "Ghost", star = 1 } },
					{}
				)
				stamps(4, { Muffin = true })
				h.UI.open("CatIndex")
				h.UIShim.advance(REST)
				local fresh = walkSteps()

				h.flag("indexKeep", true)
				stamps(4, { Muffin = true })
				show("Cats")
				local kept = walkSteps()
				for _, step in STEPS do
					same(`IndexKeep{step[1]}`, kept[step[1]], fresh[step[1]])
				end

				-- a tab tapped and back: not one card built again; a new stamp: only its own
				local before, count = cards()
				if count < 20 then
					error(`IndexKeep: only {count} cards in the list`)
				end
				show("Pets")
				for id, card in cards() do
					if before[id] == card then -- (a pet may share a cat's name)
						error(`IndexKeep: the cat {id} shows on the Pets tab`)
					end
				end
				show("Cats")
				if rebuilt(before) ~= 0 then
					error(`IndexKeep: a tab tap and back built {rebuilt(before)} cards again`)
				end
				stamps(5, { Muffin = true })
				if rebuilt(before) ~= 1 then
					error(`IndexKeep: one new stamp built {rebuilt(before)} cards again`)
				end

				-- a kept card's popout says what is so now: Muffin moves into the hotel after its card was drawn
				local entries = h.indexMilestoneEntries(5)
				entries.Muffin.resident = true
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UIShim.advance(0.2)
				h.UIShim.fire(h.UIShim.eventOf(cards().Muffin, "Activated"))
				h.UIShim.advance(0.2)
				local pop = gui():FindFirstChild("IndexPop", true)
				local says = pop:FindFirstChild("Stamps", true)
				if not pop.Visible or string.find(says.Text, "Resident", 1, true) == nil then
					error(
						`IndexKeep: Muffin's popout says "{says.Text}", not that it is a resident`
					)
				end
				pop.Visible = false
				h.UI.showIndexTab("Cats", nil, nil)
			end,
		},
	},
	close = function()
		h.UI.close("CatIndex")
	end,
}
