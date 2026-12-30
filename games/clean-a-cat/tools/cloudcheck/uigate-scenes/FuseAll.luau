--!nocheck
-- FuseAll (issue 3519, switch fuseAll; Derek 2026-12-17: "easier to find/navigate the fusing", "maybe add a fuse
-- all"): the Pets window as dev has it with nine Clover, three Ooze and one each of Midas and Dragon, a crate held.
-- PetsFuseAll: the gold Fuse all button shows in the "Your pets" heading row, inside the left column. PetsFuseAllSure:
-- after a tap on it the confirm covers the window's inside with one card per fuse (Clover one star x9 > x3, Clover
-- two stars x3 > x1, Ooze x3 > x1) and its Back and Fuse all buttons inside it. PetsFuseAllMany: eight pets of three
-- each, so the confirm's cards scroll. Each fails (a script error) when a piece is missing or outside its box.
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
}

local function find(name, class)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA(class or "GuiObject") then
			return piece
		end
	end
	return nil
end

local function inside(piece, box, what)
	local a, b = piece.AbsolutePosition, box.AbsolutePosition
	local aEnd, bEnd = a + piece.AbsoluteSize, b + box.AbsoluteSize
	if a.X < b.X - 1 or a.Y < b.Y - 1 or aEnd.X > bEnd.X + 1 or aEnd.Y > bEnd.Y + 1 then
		error(`fuseAll: {what} runs outside its box ({a} {aEnd} in {b} {bEnd})`, 0)
	end
end

local function open(pets)
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.UI.setPets(pets, {}, false)
	h.UI.setPetCrates("normal", 2)
	h.UI.open("Pets")
	h.UIShim.advance(1)
	local button = find("FuseAll", "TextButton")
	if button == nil or not button.Visible then
		error("fuseAll: the Fuse all button does not show", 0)
	end
	inside(button, find("Own"), "Fuse all")
	return button
end

local function some()
	local pets = {}
	for index = 1, 9 do
		table.insert(pets, { id = index, kind = "Clover", star = 1 })
	end
	for index = 10, 12 do
		table.insert(pets, { id = index, kind = "Ooze", star = 1 })
	end
	table.insert(pets, { id = 13, kind = "Midas", star = 1 })
	table.insert(pets, { id = 14, kind = "Dragon", star = 2 })
	return pets
end

local function sure(pets, cards)
	local button = open(pets)
	h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
	h.UIShim.advance(1)
	local panel = nil -- the confirm is the Frame named FuseAll; the button of that name is a TextButton
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "FuseAll" and piece.ClassName == "Frame" then
			panel = piece
		end
	end
	if panel == nil or not panel.Visible then
		error("fuseAll: a tap on Fuse all does not open the confirm", 0)
	end
	local rows = panel:FindFirstChild("Rows", true)
	local count = 0
	for _, child in rows:GetChildren() do
		if child:IsA("Frame") then
			count += 1
		end
	end
	if count ~= cards then
		error(`fuseAll: the confirm shows {count} fuse cards, not {cards}`, 0)
	end
	for _, name in { "Back", "Go" } do
		local b = panel:FindFirstChild(name, true)
		if b == nil or not b.Visible then
			error(`fuseAll: the confirm's {name} button is missing`, 0)
		end
		inside(b, panel, `the confirm's {name}`)
	end
end

return {
	scenes = {
		{
			"PetsFuseAll",
			function()
				open(some())
			end,
		},
		{
			"PetsFuseAllSure",
			function()
				-- (fuseAllClear, issue 4196) a dev size pins every dev switch on: there the confirm draws one card
				-- per pet (Clover, Ooze), not one per star step
				local clear = game:GetService("ReplicatedStorage")
					:GetAttribute("UIGatePin_fuseAllClear")
				sure(some(), if clear then 2 else 3)
			end,
		},
		{
			"PetsFuseAllMany",
			function()
				local pets = {}
				local kinds = { "Clover", "Ooze", "Midas", "Dragon", "Angler" }
				for at, kind in kinds do
					for index = 1, 3 do
						table.insert(pets, { id = at * 10 + index, kind = kind, star = 1 })
					end
				end
				sure(pets, #kinds)
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
	end,
}
