--!nocheck
-- FuseCheer (issue 3886, switch fuseCheer; the bug run of 2026-12-22: "Three pets vanish and the new one lands at the
-- bottom of the list, off screen. Nothing was seen at 0.25 s or 1.5 s after the tap"): the Pets window with thirty
-- pets and three Clover, when the server says the three were fused into one Clover of two stars (its PetFused, then
-- its new list, as PetService sends them).
--   PetsFuseCheer: half a second after: the moment shows in the window, the new pet's picture, two stars and name.
--   PetsFuseCheerAll: a Fuse all that made four pets: ONE moment with the four side by side, each whole inside it.
--   PetsFuseCheerAfter: two seconds after: the moment is gone by itself, the list stands at the new pet's tile and
--   the tile wears the gold ring; three seconds later the ring is gone too.
--   PetsFuseCheerTap: a tap on the moment ends it at once and the ring goes on.
--   PetsFuseCheerShut: the window closed before the moment ended: nothing of it shows when it opens again.
-- Each fails (a script error, which the gate counts) when a piece is missing, outside the window's body or out of
-- sight. A size or switch state with no Pets window is left out.
local h = ...

-- outside dev's switch state: the window's own switches and the placement chain, as dev has them
local CHAIN = {
	"hudQuick",
	"springUi",
	"windowFit",
	"windowClear",
	"windowCentre",
	"coinBand",
	"tabRowStill",
	"tabRowWide",
	"tabRowCalm",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowBig",
	"windowRoom",
	"windowSteady",
	"tabRoom",
	"underBar",
	"tallTuck",
	"groupRoom",
	"tabFill",
	"roomFill",
	"fillNoLift",
	"menuEdgeFit",
	"roomEdge",
	"pets",
	"petsWindow",
	"petsTidy",
	"petSingles",
	"equipBest",
	"bestAlways",
	"petBreakdown",
	"petOneLine",
	"petPerks",
	"bigSteps",
	"rarityLadder",
	"slotPics",
	"petsRead",
	"petFit",
	"petsRoomy",
	"petsFill",
	"crateMenu",
	"crateBuyRow",
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"slotsFill",
	"fuseCheer",
}

local KINDS = { "Midas", "Ooze", "Angler", "Dragon", "King" }
local SETS = { "Clover", "Ghost", "Glitch", "Nebula" } -- the kinds a Fuse all fuses here, three of each

local Rules = h.UIShim.require("ReplicatedStorage.Shared.FuseCheerRules")

-- the open Pets window's body (the box its two lists stand in) and its pets list, or nil
local function windowOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			local columns = card and card:FindFirstChild("Columns", true)
			local own = columns and columns:FindFirstChild("Own")
			local list = own and own:FindFirstChild("List")
			if list then
				return columns.Parent, list
			end
		end
	end
	return nil
end

local function inside(piece, box, what)
	local a, b = piece.AbsolutePosition, box.AbsolutePosition
	local aEnd, bEnd = a + piece.AbsoluteSize, b + box.AbsoluteSize
	if a.X < b.X - 1 or a.Y < b.Y - 1 or aEnd.X > bEnd.X + 1 or aEnd.Y > bEnd.Y + 1 then
		error(`fuseCheer: {what} runs outside its box ({a} {aEnd} in {b} {bEnd})`, 0)
	end
end

-- thirty pets of five kinds (one with You) and three of each of the first `sets` kinds to fuse
local function before(sets)
	local pets = { { id = 1, kind = "Icicle", star = 1, slot = "player" } }
	for id = 2, 30 do
		table.insert(pets, { id = id, kind = KINDS[(id % #KINDS) + 1], star = 1 })
	end
	for set = 1, sets do
		for one = 1, 3 do
			table.insert(pets, { id = 100 + set * 10 + one, kind = SETS[set], star = 1 })
		end
	end
	return pets
end

-- the list after the server fused those sets: the first of each three is now two stars, the other two are gone
local function after(sets)
	local pets, made = {}, {}
	for _, pet in before(sets) do
		if pet.id > 100 and pet.id % 10 ~= 1 then
			continue
		end
		if pet.id > 100 then
			pet.star = 2
			table.insert(made, { id = pet.id, kind = pet.kind, star = 2 })
		end
		table.insert(pets, pet)
	end
	return pets, made
end

-- opens the window on the pets before the fuse and settles it; false where this size or state has no Pets window
local function open(sets)
	local devState = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_windowRoom")
		== true
	h.hud(true)
	if not devState then
		for _, name in CHAIN do
			h.flag(name, true)
		end
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	h.UI.setPets(before(sets), { Jo = true }, false)
	h.UI.setPetCrates("normal", 2)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
	return windowOf() ~= nil
end

-- the server's reply to the fuse, in its order: PetFused for each pet it made, then the new list
local function fuse(sets)
	local pets, made = after(sets)
	if h.UI.petFused == nil then
		error("fuseCheer: the window has no fuse moment (UI.petFused is missing)", 0)
	end
	for _, pet in made do
		h.UI.petFused(pet)
	end
	h.UI.setPets(pets, { Jo = true }, false)
	return made
end

-- the moment's stage while it shows, or nil
local function stageOf(body)
	local stage = body:FindFirstChild("FuseCheer")
	return if stage and stage.Visible then stage else nil
end

-- the moment shows `count` cards, each whole inside the body with its picture, stars and name
local function shows(body, made, count)
	local stage = stageOf(body)
	if stage == nil then
		error("fuseCheer: no fuse moment shows in the window after the fuse", 0)
	end
	inside(stage, body, "the moment")
	local row = stage:FindFirstChild("Row", true)
	local cards = 0
	for _, card in row:GetChildren() do
		if card:IsA("GuiObject") and string.match(card.Name, "^Card%d+$") then
			cards += 1
		end
	end
	if cards ~= count then
		error(`fuseCheer: the moment shows {cards} pets for a fuse that made {count}`, 0)
	end
	for index = 1, count do
		local card = row:FindFirstChild(`Card{index}`)
		local pet = made[index]
		inside(card, stage, `{pet.kind}'s card`)
		local pic = card:FindFirstChild("Pic", true)
		local name = card:FindFirstChild("Name", true)
		local stars = card:FindFirstChild("Stars", true)
		if pic == nil or pic.AbsoluteSize.X < 24 then
			error(`fuseCheer: {pet.kind}'s picture is missing or under 24 px`, 0)
		end
		inside(pic, stage, `{pet.kind}'s picture`)
		if name == nil or name.Text ~= pet.kind then
			error(`fuseCheer: card {index} does not name {pet.kind}`, 0)
		end
		inside(name, stage, `{pet.kind}'s name`)
		local drawn = 0
		for _, star in stars:GetChildren() do
			if star:IsA("GuiObject") then
				drawn += 1
				inside(star, stage, `{pet.kind}'s star`)
			end
		end
		if drawn ~= pet.star then
			error(`fuseCheer: {pet.kind} shows {drawn} stars, it has {pet.star}`, 0)
		end
	end
	if stage:FindFirstChild("CleanACat_Fx_FuseBurst", true) == nil then
		error("fuseCheer: no gold burst behind the first picture", 0)
	end
end

-- the list stands at the fused pet's tile and the tile wears the ring
local function marked(list, kind)
	local ring = list:FindFirstChild("FusedRing", true)
	if ring == nil then
		error("fuseCheer: no tile wears the gold ring after the moment", 0)
	end
	local tile = ring.Parent
	local name = tile:FindFirstChild("Name", true)
	if name == nil or name.Text ~= kind then
		error(
			`fuseCheer: the ring is on {name and name.Text or "a tile with no name"}, not on {kind}`,
			0
		)
	end
	inside(ring, tile, "the gold ring")
	if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn(Rules.CALM_FLAG) then
		-- (fuseCalm, issue 5339) the list stays where it was: at its top in every scene here
		if math.abs(list.CanvasPosition.Y) > 0.5 then
			error("fuseCheer: the fuse moved the pets list (fuseCalm)", 0)
		end
		return
	end
	local top, foot = tile.AbsolutePosition.Y, tile.AbsolutePosition.Y + tile.AbsoluteSize.Y
	local from, to = list.AbsolutePosition.Y, list.AbsolutePosition.Y + list.AbsoluteSize.Y
	-- a tile taller than the list (the short phones) cannot be whole in it: its top is in view then
	if
		top < from - 1
		or (foot > to + 1 and tile.AbsoluteSize.Y <= list.AbsoluteSize.Y)
		or top > to - 24
	then
		error(
			string.format(
				"fuseCheer: the new pet's tile is out of sight in the list (tile %.0f to %.0f, list %.0f to %.0f)",
				top,
				foot,
				from,
				to
			),
			0
		)
	end
end

-- The gate looks at a scene 2.5 s after its code ends (1.5 s to settle, then a second watched for jitter), and the
-- moment lasts about 1.4 s. So the scenes that show it hand the server's reply to the clock: it comes `SEEN - at`
-- seconds on, the moment is `at` seconds old when the gate looks, and its pieces are checked just before.
local SEEN = 2.5

local function fuseAt(sets, at, check)
	task.delay(SEEN - Rules.GATHER - at, function()
		local made = fuse(sets)
		task.delay(Rules.GATHER + at - 0.05, function()
			check(made)
		end)
	end)
end

-- Every scene of the gate shares one client, and these scenes open Pets under windowFit and tabFrame: the window's
-- card keeps the frame height it was given after the switches go back off, and a list keeps the place it was
-- scrolled to. A later Pets scene without those switches then drew its card too tall for the room and shrank
-- (PetTileClear at ipadmini: buttons 42.7 px, issue 3895). So the file hands the window back as it found it: the
-- card at its own height, the lists at their top, nothing remembered.
local function tidy()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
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
			"PetsFuseCheer",
			function()
				if not open(1) then
					return
				end
				local body = windowOf()
				fuseAt(1, 0.5, function(made)
					shows(body, made, 1)
				end)
			end,
		},
		{
			"PetsFuseCheerAll",
			function()
				if not open(4) then
					return
				end
				local body = windowOf()
				fuseAt(4, 0.95, function(made)
					shows(body, made, 4)
				end)
			end,
		},
		{
			"PetsFuseCheerAfter",
			function()
				if not open(1) then
					return
				end
				local body, list = windowOf()
				fuse(1)
				h.UIShim.advance(Rules.GATHER + Rules.total(1) + 0.3)
				if stageOf(body) then
					error("fuseCheer: the moment still shows after its time", 0)
				end
				marked(list, "Clover")
				h.UIShim.advance(Rules.MARK + 0.5)
				if list:FindFirstChild("FusedRing", true) then
					error("fuseCheer: the gold ring is still on the tile after its time", 0)
				end
				-- once more for the gate's look: the ring is 0.6 s old then, and the list is back at its top first
				list.CanvasPosition = Vector2.zero
				fuseAt(1, Rules.total(1) + 0.6, function()
					if stageOf(body) then
						error("fuseCheer: the second moment still shows after its time", 0)
					end
					marked(list, "Clover")
				end)
			end,
		},
		{
			"PetsFuseCheerTap",
			function()
				if not open(1) then
					return
				end
				local body, list = windowOf()
				fuse(1)
				h.UIShim.advance(Rules.GATHER + 0.4)
				local stage = stageOf(body)
				if stage == nil then
					error("fuseCheer: no fuse moment shows in the window after the fuse", 0)
				end
				h.UIShim.fire(h.UIShim.eventOf(stage:FindFirstChild("Sink"), "Activated"))
				h.UIShim.advance(0.1)
				if stageOf(body) then
					error("fuseCheer: a tap did not end the moment", 0)
				end
				marked(list, "Clover")
			end,
		},
		{
			"PetsFuseCheerShut",
			function()
				if not open(1) then
					return
				end
				fuse(1)
				h.UIShim.advance(Rules.GATHER + 0.4)
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.open("Pets")
				h.UIShim.advance(1.2)
				local body, list = windowOf()
				if body == nil then
					return
				end
				if stageOf(body) then
					error("fuseCheer: the moment shows again when the window opens again", 0)
				end
				if list:FindFirstChild("FusedRing", true) then
					error("fuseCheer: the ring shows again when the window opens again", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
