--!nocheck
-- PassOpenSmooth (issue 3520): with passOpenSmooth on, a CatPass draw fills only the reward columns in view in its
-- own frame and the rest over the next frames. The scene draws the track with the switch off, then again with it on, and fails (a
-- script error) when that draw filled every column at once, or when the track it ends with differs from
-- the one drawn with it off (any column's pieces by class and name).
local h = ...

local STATE = {
	season = 1,
	daysLeft = 23,
	points = 1440,
	level = 15,
	inLevel = 40,
	free = { ["1"] = true, ["2"] = true },
	paid = {},
	owned = false,
	paidOn = true,
}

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

-- each column's pieces as "Class:Name" lines, sorted; and how many columns hold their tiles
local function look(t)
	local columns, filled = {}, 0
	for _, holder in t:GetChildren() do
		if holder:IsA("Frame") and string.sub(holder.Name, 1, 5) == "Level" then
			local lines = {}
			for _, piece in holder:GetDescendants() do
				table.insert(lines, piece.ClassName .. ":" .. piece.Name)
			end
			table.sort(lines)
			columns[holder.Name] = table.concat(lines, ",")
			if holder:FindFirstChild("Free", true) then
				filled += 1
			end
		end
	end
	return columns, filled
end

return {
	scenes = {
		{
			"PassOpenSmooth",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("passOpenSmooth", false)
				-- (passKeep, issue 3601) a kept track draws nothing again for the same state: PassKeep checks that one
				h.flag("passKeep", false)
				if
					game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_passKeep") == true
				then
					return -- dev pins it on (--devstate)
				end
				h.UI.setCatPass(STATE, 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				local t = track()
				if t == nil then
					return -- no track at this size or state
				end
				local before, total = look(t)
				if total < 10 then
					return -- too few levels to test
				end
				h.flag("passOpenSmooth", true)
				-- drawn again: at once, or (passOpenFast, on in dev) later in the same frame; a millisecond runs that
				-- draw and no frame after it
				h.UI.setCatPass(STATE, 199, true)
				h.UIShim.advance(0.001)
				local _, now = look(track())
				if now >= total then
					error(`PassOpenSmooth: the draw filled all {total} columns in one frame`)
				end
				h.UIShim.advance(3)
				local after, last = look(track())
				if last ~= total then
					error(`PassOpenSmooth: {last} of {total} columns filled after three seconds`)
				end
				for name, lines in before do
					if after[name] ~= lines then
						error(`PassOpenSmooth: {name} differs from the draw with the switch off`)
					end
				end
			end,
		},
	},
}
