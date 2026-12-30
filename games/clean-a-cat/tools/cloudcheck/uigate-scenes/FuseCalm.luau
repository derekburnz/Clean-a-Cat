--!nocheck
-- FuseCalm (issue 5339, switch fuseCalm; Derek 2026-12-30: "Don't make pet menu go to the nearest fuse if there's one
-- that has to be fused. Leave it at the top, and also don't extend boxes for fuse"): the Pets window with a fuse ready.
--   FuseCalm: every card is as tall as with no fuse ready; Fuse is at least 44 px, in its card and off the
--   bonuses; the list opens at its top, and a fuse leaves it where it is.
--   FuseCalmFive: the same with the pet that has the most bonuses (King), the tallest card.
local h = ...

local FLAGS = {
	"pets",
	"petsWindow",
	"petsTidy",
	"petSingles",
	"equipBest",
	"petBreakdown",
	"petOneLine",
	"petPerks",
	"bigSteps",
	"rarityLadder",
	"bonusPics",
	"slotPics",
	"petsRead",
	"petFit",
	"petsFill",
	"petsRoomy",
	"crateMenu",
	"crateOpenNow",
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"petRows",
	"petEven",
	"slotsClose",
	"windowFit",
	"windowClear",
	"windowRoom",
	"windowCentre",
	"coinBand",
	"chipFit",
	"warmTheme",
	"epicLilac",
	"fuseCheer",
	"petBright",
}

local Storage = game:GetService("ReplicatedStorage")
local KEY = "LiveFlag_fuseCalm"
local Cheer = h.UIShim.require("ReplicatedStorage.Shared.FuseCheerRules")

local function pets(kind, count)
	local out = { { id = 50, kind = "King", star = 1, slot = "player" } }
	for id = 1, count do
		table.insert(out, { id = id, kind = kind, star = 1 })
	end
	for index, other in { "Dragon", "Ooze", "Angler", "Ghost", "Glitch", "Nebula", "Clover" } do
		table.insert(out, { id = 60 + index, kind = other, star = 1 })
	end
	return out
end

local function list()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Columns"
			and piece:FindFirstChild("Own")
			and piece:FindFirstChild("Slots")
		then
			return piece.Own.List
		end
	end
	error("FuseCalm: no Pets window", 0)
end

local function open(have)
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	h.UI.setPets(have, { Jo = true }, false)
	h.UI.setPetCrates("normal", 0)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
end

local function tallest(own)
	local tall, fuses = 0, {}
	for _, tile in own:GetChildren() do
		if string.match(tile.Name, "^Pet%d+$") then
			tall = math.max(tall, tile.AbsoluteSize.Y)
			local fuse = tile:FindFirstChild("Fuse", true)
			if fuse then
				table.insert(fuses, { tile = tile, button = fuse })
			end
		end
	end
	return tall, fuses
end

local function apart(a, b)
	local p, q = a.AbsolutePosition, b.AbsolutePosition
	local pe, qe = p + a.AbsoluteSize, q + b.AbsoluteSize
	return pe.X <= q.X + 1 or qe.X <= p.X + 1 or pe.Y <= q.Y + 1 or qe.Y <= p.Y + 1
end

local function stays(own, want, when)
	if math.abs(own.CanvasPosition.Y - want) > 0.5 then
		error(`FuseCalm: the list is at {own.CanvasPosition.Y} {when}, not at {want}`, 0)
	end
end

local shown = false
local function run(kind)
	shown = true
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	Storage:SetAttribute(KEY, true) -- dev's state pins its switches: h.flag cannot turn one off
	open(pets(kind, 2)) -- two of the pet: no fuse
	local plain, none = tallest(list())
	assert(#none == 0, "FuseCalm: a fuse with two of a pet")
	open(pets(kind, 3))
	local own = list()
	local tall, fuses = tallest(own)
	assert(#fuses == 1, `FuseCalm: {#fuses} Fuse buttons, not one`)
	if math.abs(tall - plain) > 0.6 then
		error(`FuseCalm: a card is {tall} px tall with a fuse ready, {plain} without`, 0)
	end
	local fuse, tile = fuses[1].button, fuses[1].tile
	local size = fuse.AbsoluteSize
	assert(size.X >= 43.9 and size.Y >= 43.9, `FuseCalm: Fuse is {size.X} by {size.Y} px`)
	local a, b = fuse.AbsolutePosition, tile.AbsolutePosition
	assert(
		a.Y >= b.Y and a.X + size.X <= b.X + tile.AbsoluteSize.X,
		"FuseCalm: Fuse leaves its card"
	)
	for _, line in tile.Stack:GetChildren() do
		if line:IsA("TextLabel") and line.Name ~= "Name" then
			assert(apart(fuse, line), `FuseCalm: Fuse lies on "{line.Text}"`)
		end
	end
	stays(own, 0, "when the window opens")
	own.CanvasPosition = Vector2.new(0, 40)
	h.UI.petFused({ id = 1, kind = kind, star = 2 })
	local after = pets(kind, 1)
	after[2].star = 2
	h.UI.setPets(after, { Jo = true }, false)
	h.UIShim.advance(Cheer.GATHER + Cheer.total(1) + 0.6)
	stays(own, 40, "after a fuse")
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	open(pets(kind, 3)) -- for the picture
	stays(list(), 0, "when it opens again")
end

return {
	scenes = {
		{
			"FuseCalm",
			function()
				run("Jester")
			end,
		},
		{
			"FuseCalmFive",
			function()
				run("Queen")
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		shown = false
		if Storage:GetAttribute("UIGatePin_fuseCalm") ~= true then
			Storage:SetAttribute(KEY, false)
		end
		h.UI.setPets({}, {}, false)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
