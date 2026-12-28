--!nocheck
-- BuildTick (issue 4031, switch buildTick): while a build runs, its next second changes only the countdown words of
-- the rows on the tab shown; the Build window is not drawn again. The scene opens Build on its Buildings tab with a
-- build running (the rows of the other tabs are then not drawn, which is what made every second a whole redraw),
-- sends the next second's rows as the controller does, and fails (a script error) when the list's rows were built
-- again or when the countdown on the screen did not move.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"doorSign",
	"rinser",
	"waitSeats",
	"catHotel",
	"expansionDoor",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"toolLocks",
	"menuIcons",
	"lockDark",
	"tierBar",
	"lockTierText",
	"buildTrack",
	"lockWhy",
	"buildTick",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- every word drawn under `root`, in a fixed order
local function words(root: Instance): string
	local out = {}
	for _, item in root:GetDescendants() do
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text ~= "" then
			table.insert(out, item.Text)
		end
	end
	table.sort(out)
	return table.concat(out, "|")
end

-- The timed build these scenes check shows only with buildInstant off (issue 4733: a bought build stands at once). Dev
-- has the switch on, so it is held off here and put back.
local function timed(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_buildInstant",
		not hold and storage:GetAttribute("UIGatePin_buildInstant") == true
	)
end

return {
	scenes = {
		{
			"BuildTick",
			function()
				timed(true)
				for _, name in FLAGS do
					h.flag(name, true)
				end
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				local function send(now: number): { any }
					local builds = BuildViewRules.builds(
						{ station = { item = "ThirdTub", endsAt = 2500 } },
						{ SecondTub = true },
						now,
						isOn
					)
					h.UI.setBuild(
						builds,
						BuildViewRules.upgrades(isOn, function(id: string): boolean
							return id == "BubbleSoap"
						end, "Ribbon")
					)
					return builds
				end
				BuildWindow.choose(BuildTabRules.BUILD)
				h.UI.setBuildOld(nil)
				local builds = send(1000)
				h.UI.open("Build")
				h.UIShim.advance(0.5)
				-- the list, from the first row drawn in it (a row's card is named "<kind>_<id>")
				local gui = game:GetService("Players").LocalPlayer.PlayerGui
				local list: Instance? = nil
				for _, row in builds do
					local card = gui:FindFirstChild(`{row.kind}_{row.id}`, true)
					local holder = card and card:FindFirstAncestorOfClass("ScrollingFrame")
					if holder then
						list = holder
						break
					end
				end
				if list == nil then
					error("BuildTick: no build row is drawn in the list")
				end
				local window = list:FindFirstAncestorOfClass("ScreenGui") or list.Parent
				local before = list:GetChildren()
				local said = words(window)
				send(1001)
				h.UIShim.advance(0.2)
				if not isOn("buildTick") then
					return -- the old path: the picture only
				end
				local after = list:GetChildren()
				local same = #before == #after
				for index, child in before do
					same = same and after[index] == child
				end
				if not same then
					error("BuildTick: a build's next second drew the Build list again")
				end
				if words(window) == said then
					error("BuildTick: the running build's countdown did not move")
				end
			end,
		},
	},
	close = function()
		timed(false)
	end,
}
