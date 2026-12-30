--!nocheck
-- LevelSnappy (issue 4012, switch levelSnappy): a level up in the open Helpers window draws only what it changed. Fails
-- when it makes a helper's picture or the Level up button anew, leaves an old number, or leaves a row that differs
-- from the same row drawn from nothing. LevelSnappyShort: the coins run out, so Level up turns to the can't afford
-- look. LevelSnappyTop: the top level, where Level up and the "Next:" line go.
local h = ...

local store = game:GetService("ReplicatedStorage")
local BRIGHT = "LiveFlag_helperBright"
local IDS = { "Jo", "Sam", "Lou" }
local PETS = {
	{ id = 1, kind = "Angler", star = 2, slot = "Jo1" },
	{ id = 2, kind = "Dragon", star = 1, slot = "Jo2" },
	{ id = 3, kind = "Ooze", star = 1, slot = "Sam1" },
}

local function rowIn(id)
	local window = game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui").HUD.Root.Helpers
	return window:FindFirstChild(id, true)
end

local function send(jo, coins)
	local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
	local values = {
		WorkerLevel_Jo = jo,
		WorkerMode_Jo = "leaving",
		WorkerLevel_Sam = 4,
		WorkerLevel_Lou = 1,
	}
	local rows = HelperViewRules.rows(function(name)
		return values[name]
	end, { Jo = "Captain Bubbles" })
	h.UI.setHelpers(HelperViewRules.markShort(rows, coins), true, true)
	-- the pets come again with every level up (PetsWindowController)
	h.UI.setPets(PETS, { Jo = true, Sam = true, Lou = true }, true)
end

local function open(jo, coins)
	h.hud(true)
	h.UI.setCoins(coins)
	for _, name in
		{
			"helpersWindow",
			"workers",
			"pets",
			"helperPets",
			"helperPetTwo",
			"helperStats",
			"helperLooks",
			"helperShort",
			"helperTen",
			"slotPics",
			"levelSnappy",
		}
	do
		h.flag(name, true)
	end
	send(jo, coins)
	h.UI.open("Helpers")
	h.UIShim.advance(1)
end

-- What every row shows and where, in words.
local function picture()
	local out = {}
	for _, id in IDS do
		local row = rowIn(id)
		for _, piece in row:GetDescendants() do
			if piece:IsA("GuiObject") then
				local at, size = piece.AbsolutePosition - row.AbsolutePosition, piece.AbsoluteSize
				local text = if piece:IsA("TextLabel") or piece:IsA("TextButton")
					then piece.Text
					else ""
				table.insert(
					out,
					string.format(
						"%s %s %.0f %.0f %.0f %.0f %s",
						id,
						piece.Name,
						at.X,
						at.Y,
						size.X,
						size.Y,
						text
					)
				)
			end
		end
	end
	table.sort(out)
	return out
end

-- Levels Jo from `from` to `to`; `keeps`: the Level up button is the same one afterwards.
local function levelUp(from, to, coins, keeps)
	open(from, 900000)
	local who, level = {}, rowIn("Jo"):FindFirstChild("Level", true)
	for _, id in IDS do
		who[id] = rowIn(id):FindFirstChild("Who")
	end
	local before = level.Text
	send(to, coins)
	h.UIShim.advance(0.5)
	for _, id in IDS do
		if rowIn(id):FindFirstChild("Who") ~= who[id] then
			error(`levelSnappy: {id}'s picture was made anew`, 0)
		end
	end
	local now = rowIn("Jo"):FindFirstChild("Level", true)
	if keeps and (now ~= level or now.Text == before) then
		error(`levelSnappy: Jo's Level up was made anew or kept its old price ({before})`, 0)
	end
	local kept = picture()
	h.UI.close("Helpers")
	h.UIShim.advance(0.5)
	if store:GetAttribute(BRIGHT) == true then -- it keeps a shut window's rows: once open without it, then all is drawn anew
		store:SetAttribute(BRIGHT, false)
		h.UI.open("Helpers")
		h.UIShim.advance(0.5)
		h.UI.close("Helpers")
		h.UIShim.advance(0.5)
		store:SetAttribute(BRIGHT, true)
	end
	h.UI.open("Helpers")
	h.UIShim.advance(1)
	if rowIn("Jo"):FindFirstChild("Who") == who.Jo then
		error("levelSnappy: the window was not drawn anew on open, so nothing was compared", 0)
	end
	local anew = picture()
	for index = 1, math.max(#kept, #anew) do
		if kept[index] ~= anew[index] then
			error(`levelSnappy: shows "{kept[index]}", drawn anew "{anew[index]}"`, 0)
		end
	end
end

return {
	scenes = {
		{
			"LevelSnappy",
			function()
				levelUp(5, 6, 900000, true)
			end,
		},
		{
			"LevelSnappyShort",
			function()
				levelUp(5, 6, 10, false)
			end,
		},
		{
			"LevelSnappyTop",
			function()
				levelUp(9, 10, 900000, false)
			end,
		},
	},
	close = function()
		h.UI.setPets({}, {}, false)
	end,
}
