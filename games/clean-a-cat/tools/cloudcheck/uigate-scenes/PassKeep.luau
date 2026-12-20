--!nocheck
-- PassKeep (issue 3601): with passKeep on, the CatPass track is built while the window is shut, kept when it opens,
-- and a claim builds again only its own level's column. The scene fails (a script error) when the shut window has
-- not built every column after three seconds, when opening it builds a column again, when a claim builds any other
-- column again, or when the kept track differs from one drawn fresh with the switch off (any column's pieces by
-- class and name).
local h = ...

local function stateWith(claimed)
	local free = { ["1"] = true, ["2"] = true }
	for _, level in claimed do
		free[tostring(level)] = true
	end
	return {
		season = 1,
		daysLeft = 23,
		points = 1440,
		level = 15,
		inLevel = 40,
		free = free,
		paid = {},
		owned = false,
		paidOn = true,
	}
end

local function track()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Track"
			and piece:IsA("ScrollingFrame")
			and piece:FindFirstChild("Level1")
		then
			return piece
		end
	end
	return nil
end

-- each column's pieces as "Class:Name" lines, sorted; how many columns hold their tiles; each column's free tile
local function look(t)
	local columns, filled, tiles = {}, 0, {}
	for _, holder in t:GetChildren() do
		if holder:IsA("Frame") and string.sub(holder.Name, 1, 5) == "Level" then
			local lines = {}
			for _, piece in holder:GetDescendants() do
				table.insert(lines, piece.ClassName .. ":" .. piece.Name)
			end
			table.sort(lines)
			columns[holder.Name] = table.concat(lines, ",")
			local tile = holder:FindFirstChild("Free", true)
			if tile then
				filled += 1
				tiles[holder.Name] = tile
			end
		end
	end
	return columns, filled, tiles
end

return {
	scenes = {
		{
			"PassKeep",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				-- the look with the switch off, drawn fresh (ignored where dev pins the switch on: then both are kept)
				h.flag("passKeep", false)
				h.UI.setCatPass(stateWith({}), 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				local fresh = track()
				if fresh == nil then
					return -- no track at this size or state
				end
				local before, total = look(fresh)
				if total < 10 then
					return -- too few levels to test
				end
				h.UI.close("CatPass")
				h.UIShim.advance(0.5)

				h.flag("passKeep", true)
				h.UI.setCatPass(stateWith({ 5 }), 199, true) -- shut: built a few columns a frame
				h.UIShim.advance(3)
				local _, shutFilled, shutTiles = look(track())
				if shutFilled ~= total then
					error(
						`PassKeep: the shut window built {shutFilled} of {total} columns in three seconds`
					)
				end
				h.UI.setCatPass(stateWith({}), 199, true) -- back as drawn fresh: only Level5 is built again
				h.UIShim.advance(3)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				local t = track()
				local opened, _, openTiles = look(t)
				for name, tile in shutTiles do
					local same = openTiles[name] == tile
					if name == "Level5" and same then
						error("PassKeep: Level5's reward changed but its column was kept")
					elseif name ~= "Level5" and not same then
						error(`PassKeep: {name} was built again though nothing in it changed`)
					end
				end
				for name, lines in before do
					if opened[name] ~= lines then
						error(`PassKeep: {name} differs from the track drawn fresh`)
					end
				end

				-- a claim while open: only its column is built again
				h.UI.setCatPass(stateWith({ 3 }), 199, true)
				h.UIShim.advance(3)
				local _, after, claimTiles = look(track())
				if after ~= total then
					error(`PassKeep: {after} of {total} columns hold their tiles after a claim`)
				end
				for name, tile in openTiles do
					local same = claimTiles[name] == tile
					if name == "Level3" and same then
						error("PassKeep: the claimed Level3 was not drawn again")
					elseif name ~= "Level3" and not same then
						error(`PassKeep: a claim on Level3 built {name} again`)
					end
				end
				h.UI.close("CatPass")
				h.UIShim.advance(0.5)
			end,
		},
	},
}
