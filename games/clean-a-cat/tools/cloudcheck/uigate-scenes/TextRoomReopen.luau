--!nocheck
-- TextRoomReopen (issue 4705, UI/TextRoom): with Roblox's largest text, the Build window opened and shut again and again
-- keeps its words at the size they rest at. The window keeps its rows (buildKeep), and a word looked at while the window
-- still popped open was fitted to the smaller box and stayed small once its looks were used up. Fails when a word of a
-- row has another size after eight opens than the same word drawn new in the window at rest.
local h = ...

local REST = 3 -- seconds: the window has popped open and its words have settled

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildRead",
	"buildPrice",
	"builds",
	"buildCatalogue",
	"waitSeats",
	"catHotel",
	"buildKeep",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function sizes()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local out, count = {}, 0
	for _, piece in gui:GetDescendants() do
		if piece:IsA("Frame") and string.match(piece.Name, "^%l+_%u%w+$") then
			for _, words in piece:GetDescendants() do
				-- a held word's ink has its own letters beside it (UI/TextInk's plugs carry a Side)
				if words:IsA("TextLabel") and words.Text ~= "" and words:GetAttribute("Side") == nil then
					local key = `{piece.Name} {words.Parent.Name}.{words.Name} {words.Text}`
					if out[key] == nil then
						count += 1
					end
					out[key] = words.TextSize
				end
			end
		end
	end
	return out, count
end

return {
	scenes = {
		{
			"TextRoomReopen",
			function()
				for _, name in FLAGS do
					h.flag(name, true)
				end
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
				h.UI.setBuildOld(nil)
				h.UI.setBuild(
					BuildViewRules.markShort(
						BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
						1e9
					),
					BuildViewRules.markShort(
						BuildViewRules.upgrades(isOn, function(id: string): boolean
							return id == "BubbleSoap"
						end, "Ribbon"),
						1e9
					)
				)
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				BuildWindow.choose(BuildTabRules.BUILD)
				for open = 1, 8 do
					h.UI.open("Build")
					h.UIShim.advance(if open == 8 then REST else 0.05 * open)
					if open < 8 then
						h.UI.closeAll()
						h.UIShim.advance(0.5)
					end
				end
				local kept, count = sizes()
				if count == 0 then
					error("TextRoomReopen: no words in the Build window's rows")
				end
				-- any switch that changes drops the kept rows
				game:GetService("ReplicatedStorage")
					:SetAttribute("LiveFlag_buildKeepProbe", os.clock())
				BuildWindow.refresh()
				h.UIShim.advance(REST)
				for key, size in sizes() do
					if kept[key] and math.abs(kept[key] - size) > 0.01 then
						error(`TextRoomReopen: {key} is {kept[key]} after eight opens, {size} drawn new`)
					end
				end
			end,
		},
	},
}
