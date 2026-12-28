--!nocheck
-- No build timer and no 2 builders (issue 4734; Derek 2026-12-27: "Take out everything about a build that takes time").
-- Each scene has buildInstant on and hands the window a save that still has one build running and one waiting for its
-- tap, the worst case. BuildNoTimerTabs opens every tab and fails when a bar, hammer, bell, Finish button, builders'
-- offer or a word about waiting shows, or when an empty band stands over the tabs or between them and the rows;
-- BuildNoTimerHud when the screen without the window shows a build pill or a mark on the Build button;
-- BuildNoTimerLevel3 (issue 4872) when the Spa Level 3 card does not list three builds or names the Brush Table.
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
	"noVipRoom",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"waitSeats",
	"catHotel",
	"expansionDoor",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"menuIcons",
	"lockDark",
	"tierBar",
	"tierClear",
	"levelEvery",
	"lockTierText",
	"buildTrack",
	"buildPin",
	"buildProgress",
	"bigBuild",
	"buildNow",
	"buildOne",
	"rowFinish",
	"buildNudge",
	"busyOffer",
	"busyRows",
	"busyBuy",
	"builderAd",
	"spaSide",
	"spaEarly",
	"buildInstant",
}

-- a spa at Level 2 with nothing of Level 3 standing
local LEVEL2 = { SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true }

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function gui(): Instance
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local function buildWindow()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
end

-- what the game's controller hands over, with a build running and one ready
local function fill(running, ready: { string })
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.hud(true)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local now = os.time()
	local readySet = {}
	for _, id in ready do
		readySet[id] = true
	end
	local rows = BuildViewRules.markShort(
		BuildViewRules.builds(running, LEVEL2, now, isOn, 1, readySet),
		3000
	)
	BuildViewRules.numberPieces(rows, LEVEL2, 1)
	for _, row in rows do
		if BuildTabRules.DECOR_IDS[row.id] then
			row.group = "decor"
		end
	end
	local upgrades = BuildViewRules.markShort(
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return id == "BubbleSoap"
		end, "Ribbon"),
		3000
	)
	h.UI.setHelperTub(HelperTabRules.view(rows, LEVEL2, running, {}, now, isOn))
	buildWindow().choose("Build")
	h.UI.setBuildOld(nil)
	h.UI.setBuildOffer(BuildViewRules.busyOffer(rows, 1, isOn))
	h.UI.setBuild(rows, upgrades)
	h.UI.setBuildTrack(running, 0, ready)
end

local function leftovers()
	return { station = { item = "ThirdTub", endsAt = os.time() + 130 } }, { "Counter2" }
end

local function shown(item: Instance): boolean
	local at: Instance? = item
	while at and at ~= gui() do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

local function find(name: string, under: Instance?): Instance?
	for _, item in (under or gui()):GetDescendants() do
		if item.Name == name and shown(item) then
			return item
		end
	end
	return nil
end

local function need(name: string, under: Instance?, what: string): Instance
	local item = find(name, under)
	if item == nil then
		error(`buildNoTimer: {what} is missing ({name})`)
	end
	return item
end

local PIECES = { "Hammer", "NowBar", "BusyOffer", "Finish", "Bell" }
local STARTS = { "Pill_", "Finish_", "Bell_" }
local WORDS =
	{ "builder", "Building", "Ready in", "Tap to finish", "Finish", "Wait for", "on the way" }

-- nothing on screen is about a build that takes time
local function noWait(where: string)
	for _, item in gui():GetDescendants() do
		local name = item.Name
		-- the Build picture has a layer named Hammer of its own; the mark on a piece being built is no picture's layer
		local bad = table.find(PIECES, name) ~= nil and item:FindFirstAncestor("Icon") == nil
		for _, start in STARTS do
			bad = bad or string.sub(name, 1, #start) == start
		end
		if bad and item:IsA("GuiObject") and shown(item) then
			error(`buildNoTimer: {name} shows {where} ({item:GetFullName()})`)
		end
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and shown(item) then
			for _, word in WORDS do
				-- the first tab is named Buildings
				local text = string.gsub(item.Text, "Buildings", "")
				if string.find(text, word, 1, true) then
					error(`buildNoTimer: "{item.Text}" shows {where}`)
				end
			end
		end
	end
end

local GAP = 24 -- px: the window's own space between two pieces, never the 60 or so a strip took

-- the tabs stand at the top of the body (or right under the Spa Level card), the rows right under the tabs
local function noBand(tab: string)
	local body = need("Body", nil, "the window's body")
	if find("Pinned", body) then
		error(`buildNoTimer: the builds' strip shows on the {tab} tab`)
	end
	local tabs = need("Tabs", body, "the tabs")
	local rows = need("Rows", body, "the list")
	local top = body.AbsolutePosition.Y
	local card = find("TierBar", body)
	if card and #card:GetChildren() > 0 then
		top = card.AbsolutePosition.Y + card.AbsoluteSize.Y
	end
	local over = tabs.AbsolutePosition.Y - top
	local under = rows.AbsolutePosition.Y - (tabs.AbsolutePosition.Y + tabs.AbsoluteSize.Y)
	if over > GAP or under > GAP then
		error(
			`buildNoTimer: an empty band on the {tab} tab: {over} px over the tabs, {under} under`
		)
	end
end

return {
	scenes = {
		{
			"BuildNoTimerTabs",
			function()
				fill(leftovers())
				h.UI.open("Build")
				task.wait()
				for _, tab in { "Upgrades", "Decor", "Build" } do
					buildWindow().choose(tab)
					task.wait()
					noWait(`on the {tab} tab`)
					noBand(tab)
				end
			end,
		},
		{
			"BuildNoTimerHud",
			function()
				fill(leftovers())
				task.wait()
				noWait("on the screen")
				for _, item in gui():GetDescendants() do
					if item.Name == "Build" and item:IsA("GuiButton") and shown(item) then
						local badge = find("Badge", item)
						if badge then
							error(
								"buildNoTimer: the Build button wears a mark for a finished build"
							)
						end
					end
				end
			end,
		},
		{
			"BuildNoTimerLevel3",
			function()
				fill({}, {})
				h.UI.open("Build")
				task.wait()
				local card = need("build_SpaTier3", nil, "the Spa Level 3 card")
				need("Piece3", card, "the third build")
				if find("Piece4", card) then
					error("buildNoTimer: Spa Level 3 lists more than three builds")
				end
				local count = need("Count", card, "the count")
				if not string.find(count.Text, "0/3", 1, true) then
					error(`buildNoTimer: the count reads "{count.Text}"`)
				end
				for _, item in card:GetDescendants() do
					if item:IsA("TextLabel") and string.find(item.Text, "Brush Table", 1, true) then
						error("buildNoTimer: Spa Level 3 names the Brush Table")
					end
				end
			end,
		},
	},
	close = function()
		h.UI.setBuildOffer(false)
		buildWindow().choose("Build")
	end,
}
