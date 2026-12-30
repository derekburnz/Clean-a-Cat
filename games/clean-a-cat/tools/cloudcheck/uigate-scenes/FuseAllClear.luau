--!nocheck
-- FuseAllClear (issue 4196, switch fuseAllClear; Derek 2026-12-23: "make the fuse all menu better"): the Pets
-- window's Fuse all confirm with one card per pet. PetsFuseClear: nine Clover and three Ooze show as two cards (the
-- old confirm drew three, one per star step), each with its name, its arrow and a gold round under the pet that comes
-- out, all whole inside the list with no scroll, and a Back narrower than the green Fuse button with a gap between.
-- PetsFuseClearMix: twelve Clover and three Ooze, so one card shows two pets coming out. PetsFuseClearMany: five
-- pets of three each. Each fails (a script error) when a piece is missing, cut off or the cards differ in size.
local h = ...

local FLAGS = {
	"hudQuick",
	"hudPolish",
	"pets",
	"petsWindow",
	"petsTidy",
	"equipBest",
	"petBreakdown",
	"slotPics",
	"crateMenu",
	"crateBuyRow",
	"petsRead",
	"fuseShow",
	"fuseSoft",
	"windowFit",
	"coinBand",
	"windowClear",
	"windowRoom",
	"windowCentre",
	"fuseAll",
	"fuseAllClear",
}

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function inside(piece, box, what)
	local a, b = piece.AbsolutePosition, box.AbsolutePosition
	local aEnd, bEnd = a + piece.AbsoluteSize, b + box.AbsoluteSize
	if a.X < b.X - 1 or a.Y < b.Y - 1 or aEnd.X > bEnd.X + 1 or aEnd.Y > bEnd.Y + 1 then
		error(`fuseAllClear: {what} runs outside its box ({a} {aEnd} in {b} {bEnd})`, 0)
	end
end

local function pets(counts)
	local out = {}
	local id = 0
	for _, entry in counts do
		for _ = 1, entry[2] do
			id += 1
			table.insert(out, { id = id, kind = entry[1], star = entry[3] or 1 })
		end
	end
	return out
end

-- Opens Pets with `list`, taps Fuse all and checks the confirm: `cards` cards, `outs` gold rounds in all.
local function sure(list, cards, outs)
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.UI.setPets(list, {}, false)
	h.UI.setPetCrates("normal", 2)
	h.UI.open("Pets")
	h.UIShim.advance(1)
	local button, panel = nil, nil
	for _, piece in gui():GetDescendants() do
		if piece.Name == "FuseAll" and piece:IsA("TextButton") then
			button = piece
		elseif piece.Name == "FuseAll" and piece.ClassName == "Frame" then
			panel = piece
		end
	end
	if button == nil or not button.Visible then
		error("fuseAllClear: the Fuse all button does not show", 0)
	end
	h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
	h.UIShim.advance(1)
	if panel == nil or not panel.Visible then
		error("fuseAllClear: a tap on Fuse all does not open the confirm", 0)
	end
	local rows = panel:FindFirstChild("Rows", true)
	local count, rounds = 0, 0
	local size = nil
	local fits = rows.CanvasSize.Y.Offset <= rows.AbsoluteSize.Y + 1
	for _, card in rows:GetChildren() do
		if not card:IsA("Frame") then
			continue
		end
		count += 1
		size = size or card.AbsoluteSize
		if (card.AbsoluteSize - size).Magnitude > 1 then
			error(`fuseAllClear: card {card.Name} is {card.AbsoluteSize}, the first is {size}`, 0)
		end
		if fits then
			inside(card, rows, `card {card.Name}`)
		end
		local mid = card:FindFirstChild("Mid")
		local name = mid and mid:FindFirstChild("Name")
		if name == nil or name.Text == "" then
			error(`fuseAllClear: card {card.Name} has no pet name`, 0)
		end
		if mid:FindFirstChild("Arrow") == nil then
			error(`fuseAllClear: card {card.Name} has no arrow`, 0)
		end
		for _, piece in card:GetChildren() do
			if piece:IsA("GuiObject") then
				inside(piece, card, `{piece.Name} of card {card.Name}`)
				if string.sub(piece.Name, 1, 3) == "Out" then
					rounds += 1
				end
			end
		end
	end
	if count ~= cards then
		error(`fuseAllClear: the confirm shows {count} cards, not {cards}`, 0)
	end
	if rounds ~= outs then
		error(`fuseAllClear: {rounds} pets come out on a gold round, not {outs}`, 0)
	end
	local back, go = panel:FindFirstChild("Back", true), panel:FindFirstChild("Go", true)
	for _, b in { back, go } do
		if b == nil or not b.Visible then
			error("fuseAllClear: the confirm's Back or Fuse button is missing", 0)
		end
		inside(b, panel, `the confirm's {b.Name}`)
	end
	if back.AbsoluteSize.X >= go.AbsoluteSize.X * 0.6 then
		error("fuseAllClear: Back is not clearly the smaller button", 0)
	end
	if go.AbsolutePosition.X - (back.AbsolutePosition.X + back.AbsoluteSize.X) < 12 then
		error("fuseAllClear: Back and Fuse stand too close together", 0)
	end
	if back.AbsolutePosition.Y < rows.AbsolutePosition.Y + rows.AbsoluteSize.Y - 1 then
		error("fuseAllClear: the buttons lie over the cards", 0)
	end
	local words = go:FindFirstChild("Words")
	if words == nil or not string.find(words.Text, "^Fuse %d+ pets$") then
		error("fuseAllClear: the Fuse button does not say how many pets", 0)
	end
end

-- The window as the file found it (PetRows.luau's tidy: a later scene of Pets without windowFit must not inherit it).
local function tidy()
	for _, piece in gui():GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card and card:IsA("GuiObject") then
				card.Size = UDim2.fromOffset(card.Size.X.Offset, 0)
				for _, list in card:GetDescendants() do
					if list:IsA("ScrollingFrame") then
						list.CanvasPosition = Vector2.zero
					end
				end
			end
		end
	end
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
end

return {
	scenes = {
		{
			"PetsFuseClear",
			function()
				sure(
					pets({ { "Clover", 9 }, { "Ooze", 3 }, { "Midas", 1 }, { "Dragon", 1, 2 } }),
					2,
					2
				)
			end,
		},
		{
			"PetsFuseClearMix",
			function()
				sure(pets({ { "Clover", 12 }, { "Ooze", 3 } }), 2, 3)
			end,
		},
		{
			"PetsFuseClearMany",
			function()
				sure(
					pets({
						{ "Clover", 3 },
						{ "Ooze", 3 },
						{ "Midas", 3 },
						{ "Dragon", 3 },
						{ "Angler", 3 },
					}),
					5,
					5
				)
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
