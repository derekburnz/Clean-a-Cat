--!nocheck
-- toolsMaxed (issue 4013): the Tools tab of a player who owns every top level and the Golden bow. Every row stays, with
-- a grey Maxed button; builtGone, which hides finished rows, is on as it is in the game.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"buildBits",
	"builds",
	"builtGone",
	"bigBuild",
	"toolsBoard",
	"toolLevels",
	"toolRows",
	"toolsMaxed",
	"toolSteep",
	"dryerLevels", -- (issue 4729) the Blow Dryer's row, sold while dryHold is on
	"dryHold",
	"tierSlots",
	"washPace",
	"bowTiers",
	"menuIcons",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function open(owned: { [string]: boolean }?, bow: string)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
	window.choose("Upgrades")
	h.UI.setBuildOld(nil)
	local rows = BuildViewRules.upgrades(isOn, function(id: string): boolean
		return owned == nil or owned[id] == true
	end, bow)
	h.UI.setBuild(BuildViewRules.builds({}, {}, 1000, isOn), rows)
	h.UI.open("Build")
	-- every row the rules give is drawn: none hidden once maxed
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, row in rows do
		local name = `{row.kind}_{row.id}`
		local found = false
		for _, each in gui:GetDescendants() do
			if each.Name == name and each:FindFirstChild("Action") then
				found = true
				break
			end
		end
		if not found then
			error(`ToolsMaxed: no row with a button for {name}`)
		end
	end
end

return {
	scenes = {
		{
			"ToolsMaxedAll",
			function()
				open(nil, "Golden")
			end,
		},
		{
			"ToolsMaxedSome",
			function()
				open({ BubbleSoap = true, SpongeL3 = true, ClipperL2 = true }, "Satin")
			end,
		},
		{
			-- the bow's row, last in the list, scrolled into view
			"ToolsMaxedBow",
			function()
				open(nil, "Golden")
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local row = gui:FindFirstChild("bow_Golden", true)
				local list = row and row:FindFirstAncestorWhichIsA("ScrollingFrame")
				if list == nil then
					error("ToolsMaxed: the bow's row is in no list")
				end
				list.CanvasPosition = Vector2.new(0, 10000)
			end,
		},
	},
	close = function()
		for _, name in FLAGS do
			h.flag(name, false)
		end
	end,
}
