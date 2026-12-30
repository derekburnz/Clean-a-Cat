--!nocheck
-- PetBright (issue 5170, switch petBright; Derek 2026-12-29: "I really like the theme of this daily rewards page with
-- the coloring on the outside having good contrast into the middle, make the pets menu like that also instead of all
-- just light coloring"): the Pets window with a pet of every rarity, three that can fuse, a helper with a pet and a
-- locked one.
--   PetBright: crates to open too. PetBrightGold: three Legendaries that can fuse. PetBrightLow: the end of the
--   list, with a free place.
-- Each fails (a script error) when a pet's card has no colour or no rays, two rarities share a colour, the words on a
-- card or a bar are under 3 to 1 against what is right behind them (4.5 for the small bonus words), a bonus line
-- leaves its plate or the plate its card, or a piece stands anywhere else than with the switch off: it changes
-- colours only.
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
}

local Rules = h.UIShim.require("ReplicatedStorage.Shared.WarmThemeRules")
local Storage = game:GetService("ReplicatedStorage")
local KEY = "LiveFlag_petBright"

local function bright(on)
	Storage:SetAttribute(KEY, on) -- dev's state pins its switches: h.flag cannot turn one off
end

local function own()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Columns"
			and piece:FindFirstChild("Own")
			and piece:FindFirstChild("Slots")
		then
			return piece
		end
	end
	error("PetBright: no Pets window", 0)
end

local function open(on, pets, crates)
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	bright(on)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	h.UI.setPets(pets, { Jo = true }, false)
	h.UI.setPetCrates("normal", crates)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
end

local WATCHED =
	{ Name = true, Gives = true, Fuse = true, Pic = true, Rarity = true, Who = true, Says = true }

-- where each piece stands, by its card, its name and its turn
local function places(columns)
	local found = {}
	for _, side in { columns.Own, columns.Slots } do
		for _, card in side.List:GetChildren() do
			if card:IsA("GuiObject") and card.Name ~= "EmptySlot" then
				local turn = {}
				local function note(piece)
					turn[piece.Name] = (turn[piece.Name] or 0) + 1
					local p, s = piece.AbsolutePosition, piece.AbsoluteSize
					found[`{card.Name} {piece.Name} {turn[piece.Name]}`] = { p.X, p.Y, s.X, s.Y }
				end
				note(card)
				for _, piece in card:GetDescendants() do
					local name = piece.Name
					if
						piece:IsA("GuiObject") and (WATCHED[name] or string.match(name, "^Also%d$"))
					then
						note(piece)
					end
				end
			end
		end
	end
	return found
end

local function inside(outer, piece, what)
	local a, b = outer.AbsolutePosition, outer.AbsolutePosition + outer.AbsoluteSize
	local c, d = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	if c.X < a.X - 1 or c.Y < a.Y - 1 or d.X > b.X + 1 or d.Y > b.Y + 1 then
		error(`PetBright: {what}`, 0)
	end
end

local function readable(label, behind, least, what)
	local line = label:FindFirstChildOfClass("UIStroke")
	if line and line.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
		line = nil -- the rim of the box the words stand on, not an outline of the words
	end
	local got = Rules.contrast(label.TextColor3, if line then line.Color else behind)
	if line then
		-- white words read by their dark line, which has to stand out from the card too
		got = math.min(got, Rules.contrast(line.Color, behind))
	end
	if got < least then
		error(string.format("PetBright: %s's words are %.1f to 1", what, got), 0)
	end
end

local SAID = { Who = true, Says = true, Amount = true, More = true } -- not the copies UI/TextInk lays in them

local function check(columns, want)
	local seen, tiles = {}, 0
	for _, tile in columns.Own.List:GetChildren() do
		if string.match(tile.Name, "^Pet%d+$") then
			tiles += 1
			local tint, clip = tile:FindFirstChild("Bright"), tile:FindFirstChild("Rays")
			assert(tint and clip, `PetBright: {tile.Name} is a plain card`)
			local colours = tint.Color.Keypoints
			local top, foot = colours[1].Value, colours[#colours].Value
			local stack = tile.Stack
			local rarity = stack.Line.Rarity:FindFirstChild("Text").Text
			local key = foot:ToHex()
			assert(
				seen[key] == nil or seen[key] == rarity,
				`PetBright: {rarity} looks like {seen[key]}`
			)
			seen[key] = rarity
			local ray = clip:FindFirstChild("Ray")
			local middle = stack.Pic.AbsolutePosition.Y + stack.Pic.AbsoluteSize.Y / 2
			local from = ray.AbsolutePosition.Y + ray.AbsoluteSize.Y / 2
			assert(math.abs(middle - from) < 2, `PetBright: {tile.Name}'s rays miss its pet`)
			readable(stack:FindFirstChild("Name"), top, 3, tile.Name)
			readable(stack:FindFirstChild("Name"), foot, 3, tile.Name)
			local plate = stack:FindFirstChild("Plate")
			assert(plate, `PetBright: {tile.Name} has no plate`)
			inside(tile, plate, `{tile.Name}'s plate leaves its card`)
			for _, line in plate:GetChildren() do
				if line:IsA("TextLabel") then
					inside(plate, line, `{tile.Name}'s "{line.Text}" leaves its plate`)
					readable(line, plate.BackgroundColor3, 4.5, `{tile.Name}'s "{line.Text}"`)
				end
			end
		end
	end
	assert(tiles == want, `PetBright: {tiles} pets, not {want}`)
	for _, bar in columns.Slots.List:GetChildren() do
		if string.match(bar.Name, "^Slot%d+$") then
			local colours = bar:FindFirstChild("Bright").Color.Keypoints
			for _, piece in bar.Text:GetDescendants() do
				if piece:IsA("TextLabel") and piece.Text ~= "" and SAID[piece.Name] then
					readable(
						piece,
						if piece.Name == "Who" or bar.Text.Says.BackgroundTransparency > 0
							then colours[#colours].Value
							else bar.Text.Says.BackgroundColor3,
						3,
						`{bar.Name}'s "{piece.Text}"`
					)
				end
			end
		end
	end
end

-- `low`: the pictures show the list's last row
local function run(pets, crates, low)
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("petTrim", true)
	open(false, pets, crates)
	local was = places(own())
	open(true, pets, crates)
	local columns = own()
	check(columns, #pets)
	local now = places(columns)
	if low then
		local list = columns.Own.List
		list.CanvasPosition = Vector2.new(0, 100000)
		h.UIShim.advance(0.3)
	end
	for key, place in was do
		local new = now[key]
		assert(new, `PetBright: {key} is gone`)
		for index, value in place do
			if math.abs(value - new[index]) > 0.6 then
				error(
					string.format(
						"PetBright: %s moved: %s then %s",
						key,
						table.concat(place, " "),
						table.concat(new, " ")
					),
					0
				)
			end
		end
	end
end

local shown = false
return {
	scenes = {
		{
			"PetBright",
			function()
				shown = true
				run({
					{ id = 1, kind = "Jester", star = 1, slot = "Jo1" },
					{ id = 2, kind = "Jester", star = 1 },
					{ id = 3, kind = "Jester", star = 1 },
					{ id = 4, kind = "King", star = 1, slot = "player" },
					{ id = 5, kind = "Dragon", star = 1 },
					{ id = 6, kind = "Ooze", star = 1 },
					{ id = 7, kind = "Clover", star = 1 },
				}, 2)
			end,
		},
		{
			"PetBrightGold",
			function()
				shown = true
				run({
					{ id = 1, kind = "Queen", star = 1 },
					{ id = 2, kind = "Queen", star = 1 },
					{ id = 3, kind = "Queen", star = 1 },
					{ id = 4, kind = "Dragon", star = 1, slot = "player" },
				}, 0)
			end,
		},
		{
			"PetBrightLow",
			function()
				shown = true
				run({
					{ id = 1, kind = "King", star = 1 },
					{ id = 2, kind = "Dragon", star = 1 },
					{ id = 3, kind = "Jester", star = 1 },
					{ id = 4, kind = "Ooze", star = 1 },
					{ id = 5, kind = "Clover", star = 1 },
				}, 0, true)
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		shown = false
		if Storage:GetAttribute("UIGatePin_petBright") ~= true then
			bright(false)
		end
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
