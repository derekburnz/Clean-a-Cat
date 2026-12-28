--!nocheck
-- HelperCatDirt (issue 4925, switch dirtWhole). The server's cat on a helper's stand reaches the device as an empty
-- model, and its pieces over the next frames. Three cats arrive that way: Cocoa with a pale muzzle and mud before his
-- brown fur (so a first look takes him for a pale cat), Cocoa fur first, and Cotton. Each is compared with a copy that
-- arrives whole, as the counter's does. Fails when a mud piece or a piece of fur ends in another colour than the
-- copy's, or when the film does not go with the helper's bar.
local h = ...

local GrimeCoat = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Effects.GrimeCoat")

local BROWN, WHITE, CREAM = "7A4F2E", "FBF7F1", "E6CFA8"
local WET, DRAB = "877B6A", "6B6252"

-- name, colour, size and place of each piece, in the order they arrive; a name with _Mud is a mud patch
local CATS = {
	{
		"Cocoa, mud first",
		{
			{ "Muzzle", CREAM, 0.3, 2 },
			{ "Cat_Mud01", WET, 0.4, 0.5 },
			{ "Cat_Mud02", DRAB, 0.4, 1 },
			{ "Body", BROWN, 1.4, 0.8 },
			{ "Cat_Mud03", WET, 0.4, 1.6 },
			{ "Head", BROWN, 1.1, 2.2 },
		},
		"4A2F17",
	},
	{
		"Cocoa, fur first",
		{
			{ "Body", BROWN, 1.4, 0.8 },
			{ "Head", BROWN, 1.1, 2.2 },
			{ "Cat_Mud01", WET, 0.4, 0.5 },
			{ "Cat_Mud02", DRAB, 0.4, 1 },
		},
		"4A2F17",
	},
	{
		"Cotton",
		{
			{ "Body", WHITE, 1.4, 0.8 },
			{ "Cat_Mud01", WET, 0.4, 0.5 },
			{ "Head", WHITE, 1.1, 2.2 },
			{ "Cat_Mud02", DRAB, 0.4, 1 },
		},
		"7A5432",
	},
}

local function empty()
	local model = Instance.new("Model")
	model.Name = "WorkerCat_Jo"
	model:SetAttribute("Dirty", true)
	model:SetAttribute("DirtLevel", 3)
	model:SetAttribute("WorkerProgress", 0)
	return model
end

local function add(model, piece)
	local name, hex, size, height = table.unpack(piece)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromHex(hex)
	part.Size = Vector3.new(size, size, size)
	part.CFrame = CFrame.new(0, height, 0)
	if string.find(name, "_Mud") then
		local patch = Instance.new("Model")
		patch.Name = name
		part.Parent = patch
		patch.Parent = model
	else
		part.Parent = model
	end
end

local function look(model)
	local out = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			out[item.Name] = item.Color:ToHex()
		end
	end
	return out
end

local function same(what, late, whole)
	for name, hex in look(whole) do
		local got = look(late)[name]
		if got ~= hex then
			error(`HelperCatDirt: {what}: {name} is {got}, and {hex} on the cat that came whole`, 0)
		end
	end
end

return {
	scenes = {
		{
			"HelperCatDirt",
			function()
				for _, name in
					{ "grimeCoat", "filthyFilm", "lowDirt", "trueBrown", "deepBrown", "dirtWhole" }
				do
					h.flag(name, true)
				end
				local everyPiece = h.UIShim.everyPiece
				h.UIShim.everyPiece = true -- every part of a piece that arrives is named, as on Roblox
				GrimeCoat.start()
				for _, cat in CATS do
					local what, pieces, wet = table.unpack(cat)
					local whole = empty()
					for _, piece in pieces do
						add(whole, piece)
					end
					whole.Parent = workspace
					local late = empty()
					late.Parent = workspace
					h.UIShim.advance(0.1)
					for _, piece in pieces do
						add(late, piece)
						h.UIShim.advance(0.05)
					end
					h.UIShim.advance(0.2)
					if string.lower(look(whole).Cat_Mud01) ~= string.lower(wet) then
						error(
							`HelperCatDirt: {what}: the whole cat's mud is {look(whole).Cat_Mud01}`,
							0
						)
					end
					same(what, late, whole)
					late:SetAttribute("WorkerProgress", 1)
					h.UIShim.advance(0.1)
					for _, piece in pieces do
						local name, hex = piece[1], piece[2]
						local got = look(late)[name]
						if
							not string.find(name, "_Mud")
							and string.lower(got) ~= string.lower(hex)
						then
							error(
								`HelperCatDirt: {what}: {name} is {got} at the end of the wash, not {hex}`,
								0
							)
						end
					end
					whole:Destroy()
					late:Destroy()
				end
				h.UIShim.everyPiece = everyPiece
			end,
		},
	},
}
