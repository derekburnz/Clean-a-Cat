--!nocheck
-- Build window rows made clearer (issues 3308 and 3355): locked rows say what opens them (lockWhy), a ready build's
-- row has its own green Finish button (rowFinish) and the rows' buttons are bigger (bigBuild). The same save as
-- LockTierText, with a ready build. Each scene fails when the piece it is about is missing.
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
	"tubInBuild",
	"tubLook",
	"helperTabs",
	"lockTierText",
	"buildTrack",
	"lockWhy",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function open(tab: string, extra: { string }, readyFirst: boolean): { any }
	for _, name in FLAGS do
		h.flag(name, true)
	end
	for _, name in extra do
		h.flag(name, true)
	end
	h.flag("roomsGone", false) -- (issue 4441) LockWhyBuild looks at Hotel Room 3's row; a dev size keeps it on
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local built = { SecondTub = true }
	local ready = {}
	if readyFirst then
		-- the first row that could be bought now waits for its tap instead
		for _, row in BuildViewRules.builds({}, built, 1000, isOn) do
			if row.state == "buy" then
				ready[row.id] = true
				break
			end
		end
	end
	local builds = BuildViewRules.builds({}, built, 1000, isOn, 1, ready)
	BuildViewRules.numberPieces(builds, built, 1)
	for _, row in builds do
		if BuildTabRules.DECOR_IDS[row.id] then
			row.group = "decor"
		end
	end
	h.UI.setHelperTub(HelperTabRules.view(builds, built, {}, {}, 1000, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(tab)
	h.UI.setBuildOld(nil)
	h.UI.setBuild(
		builds,
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return id == "BubbleSoap"
		end, "Ribbon")
	)
	h.UI.open("Build")
	return builds
end

-- scrolls the Build list so the row named `name` is at its top, for the picture
local function scrollTo(name: string)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			local row = item:FindFirstChild(name, true)
			if row and row:IsA("GuiObject") then
				local y = row.AbsolutePosition.Y - item.AbsolutePosition.Y + item.CanvasPosition.Y
				item.CanvasPosition = Vector2.new(0, math.max(0, y - 8))
				return
			end
		end
	end
	error(`no row {name} in a list`)
end

-- fails the scene when no locked row on screen carries "Needs ..." words
local function needsShown()
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if
			(item:IsA("TextLabel") or item:IsA("TextButton"))
			and string.sub(item.Text, 1, 5) == "Needs"
		then
			return
		end
	end
	error("lockWhy: no locked row says Needs")
end

-- A build waits for its tap only with buildInstant off (issue 4734: with it on the row reads Built). Dev has the switch
-- on, so it is held off here and put back.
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
			"LockWhyBuild",
			function()
				local rows = open("Build", {}, false)
				if isOn("roomsGone") then
					-- (issue 4441) the rooms left the list, and with them the last row locked behind another build
					for _, row in rows do
						if row.id == "HotelRoom3" or row.id == "HotelRoom4" then
							error(`roomsGone: {row.id} is still in the list`)
						end
					end
					scrollTo("build_CatHotel")
					return
				end
				scrollTo("build_HotelRoom3")
				needsShown()
			end,
		},
		{
			"LockWhyUpgrades",
			function()
				open("Upgrades", {}, false)
				needsShown()
			end,
		},
		{
			"RowFinishBigBuild",
			function()
				timed(true)
				local builds = open("Build", { "rowFinish", "bigBuild" }, true)
				local readyId = nil
				for _, row in builds do
					if row.state == "ready" then
						readyId = row.id
					end
				end
				if readyId == nil then
					error("rowFinish: no ready row in the scene")
				end
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				local button = BuildWindow.buttonFor("build", readyId)
				local flags = game:GetService("ReplicatedStorage")
				if
					flags:GetAttribute("LiveFlag_buildOne") == true
					and flags:GetAttribute("LiveFlag_buildNow") == true
					and flags:GetAttribute("LiveFlag_buildPin") == true
				then
					-- (buildOne, issue 4141) a size in dev's switch state: the strip's bar finishes a build and the
					-- row has no button of its own (scene file BuildOne.luau checks that look)
					if button ~= nil then
						error("rowFinish: with buildOne on the ready row still has a button")
					end
					return
				end
				if button == nil or button.Name ~= "Finish" then
					error("rowFinish: the ready row has no Finish button")
				end
			end,
		},
		{
			"BigBuildUpgrades",
			function()
				open("Upgrades", { "rowFinish", "bigBuild" }, false)
			end,
		},
	},
	close = function()
		timed(false)
	end,
}
