--!nocheck
-- spaSide (issue 4205; Derek 2026-12-23: "put spa level up checklist showing whats needed as a bar along the left side
-- menu of build as its a little too cluttered right now"): the Spa Level card leaves the stack over the tabs and
-- stands as a bar down the Build window's left side, with one line per needed build.
-- SpaSideChecklist fails when the bar is missing where it has room, a needed build has no line, picture, name or
-- mark, the old card still shows beside it, the tabs or rows run under the bar, or the bar ends past the list;
-- SpaSideProgress when a built piece has no tick or the piece being built no hammer; SpaSideLevelUp when the level's
-- button is missing from the bar or too small to tap; SpaSideBuilding when the bar does not say Building;
-- SpaSideTabs when the bar moves or goes between tabs; SpaSideOff when the old card changed with the switch off (at
-- the sizes with the default switches: a size in dev's switch state keeps every dev switch on).
-- Where the window is too narrow or too short for the bar (BuildSideRules.width, .least) the card must show instead.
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
	"waitSeats",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"menuIcons",
	"lockDark",
	"tierBar",
	"tierClear",
	"lockTierText",
	"buildTrack",
	"buildPin",
	"buildProgress",
	"bigBuild",
	"rowFinish",
	"buildNudge",
	"buildNow",
}

-- Derek's pictures: a spa at Level 1 with the Second Tub being built, then done
local LEVEL1 = {}
local LEVEL2 = { SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true }

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function gui(): Instance
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local function rowsOf(built, running, ready, builders, at: number)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local readySet = {}
	for _, id in ready do
		readySet[id] = true
	end
	local rows = BuildViewRules.markShort(
		BuildViewRules.builds(running, built, at, isOn, builders, readySet),
		3000
	)
	BuildViewRules.numberPieces(rows, built, 1)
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
	return rows, upgrades
end

-- These scenes tick the three pieces Spa Level 2 asks for with spaEarly off (issue 4765; SpaEarly.luau has it on), so
-- it is held off here and put back.
local function threePieces(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_spaEarly",
		not hold and storage:GetAttribute("UIGatePin_spaEarly") == true
	)
end

-- the Build window on its Buildings tab as the game's controller fills it: the rows, then the builds
local function open(on: boolean, built, running, ready: { string }, builders: number)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("buildOne", true)
	h.flag("spaSide", on)
	threePieces(true)
	h.hud(true)
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local now = os.time()
	local rows, upgrades = rowsOf(built, running, ready, builders, now)
	h.UI.setHelperTub(HelperTabRules.view(rows, built, running, {}, now, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(rows, upgrades)
	h.UI.setBuildTrack(running, 0, ready)
	h.UI.open("Build")
	task.wait()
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
		error(`spaSide: {what} is missing ({name})`)
	end
	return item
end

local EDGE = 2 -- px of slack for outlines and rounding

local function box(item: Instance): (number, number, number, number)
	local at, size = item.AbsolutePosition, item.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

-- the level's card as it was: over the tabs, or the list's first entry on a short screen
local function oldCard(): Instance?
	for _, name in { "TierBar", "TierBarRow" } do
		local holder = find(name)
		if holder and #holder:GetChildren() > 0 then
			return holder
		end
	end
	return nil
end

-- the bar, or nil where the window has no room for it (then the card must be there)
local function side(id: string): Instance?
	local holder = find("Side")
	if holder == nil then
		if oldCard() == nil then
			error("spaSide: neither the side bar nor the Spa Level card shows")
		end
		return nil
	end
	if oldCard() ~= nil then
		error("spaSide: the old Spa Level card still shows beside the side bar")
	end
	local card = need(`build_{id}`, holder, "the bar's card")
	local window = need("Body", nil, "the window's body")
	local wl, wt, wr, wb = box(window)
	local l, t, r, b = box(card)
	if l < wl - EDGE or t < wt - EDGE or r > wr + EDGE or b > wb + EDGE then
		error(`spaSide: the bar ({l},{t} to {r},{b}) runs out of the window's body`)
	end
	-- the tabs and the rows stand to its right
	for _, name in { "Tabs", "Rows" } do
		local other = find(name, window)
		if other and other.AbsolutePosition.X < r then
			error(
				`spaSide: {name} starts at {other.AbsolutePosition.X}, under the bar that ends at {r}`
			)
		end
	end
	-- and it ends where the list does
	local rows = need("Rows", window, "the list")
	local _, _, _, rb = box(rows)
	if b > rb + EDGE then
		error(`spaSide: the bar ends at {b}, past the list's end at {rb}`)
	end
	-- its head: picture, name, count
	need("Icon", card, "the level's picture")
	local name = need("Name", card, "the level's name")
	if not string.find(name.Text, "Spa", 1, true) then
		error(`spaSide: the bar is named "{name.Text}"`)
	end
	need("Count", need("Progress", card, "the count's bar"), "the count")
	return card
end

-- every checklist line whole and inside the bar; returns the lines
local function lines(card: Instance, count: number): { Instance }
	local out = {}
	local l, t, r, b = box(card)
	local last = t
	for index = 1, count do
		local line = need(`Piece{index}`, card, `line {index}`)
		local tile = need("Tile", line, `line {index}'s picture`)
		-- a line each (picture, name, mark), or where the bar is short one row of pictures with the mark on a corner
		local name = find("Name", line)
		if name and name.Text == "" then
			error(`spaSide: line {index} has no name`)
		end
		local ll, lt, lr, lb = box(line)
		if ll < l - EDGE or lr > r + EDGE or lb > b + EDGE then
			error(
				`spaSide: line {index} ({ll},{lt} to {lr},{lb}) runs out of the bar ({l},{t} to {r},{b})`
			)
		end
		if name and lt < last - EDGE then
			error(`spaSide: line {index} starts at {lt}, over what ends at {last}`)
		end
		last = lb
		local _, _, tr = box(tile)
		if name and name.AbsolutePosition.X < tr then
			error(`spaSide: line {index}'s name runs under its picture`)
		end
		if
			name == nil
			and index > 1
			and ll < box(out[index - 1]) + out[index - 1].AbsoluteSize.X
		then
			error(`spaSide: picture {index} runs under picture {index - 1}`)
		end
		if tile.AbsoluteSize.X < 24 or tile.AbsoluteSize.Y < 24 then -- 30 px, less where a short phone shrinks the window
			error(`spaSide: line {index}'s picture is {tile.AbsoluteSize.X} px`)
		end
		table.insert(out, line)
	end
	if find(`Piece{count + 1}`, card) then
		error(`spaSide: more than {count} lines`)
	end
	return out
end

local function chooseTab(name: string)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(name)
	task.wait()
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
			-- Derek's ask: a spa at Level 1, nothing built yet. Three boxes to tick down the left side
			"SpaSideChecklist",
			function()
				open(true, LEVEL1, {}, {}, 1)
				local card = side("SpaTier2")
				if card == nil then
					return
				end
				for index, line in lines(card, 3) do
					need("Todo", line, `line {index}'s empty ring`)
					if find("Done", line) then
						error(`spaSide: line {index} is ticked with nothing built`)
					end
				end
				local count = need("Count", card, "the count")
				if not string.find(count.Text, "0/3", 1, true) then
					error(`spaSide: the count reads "{count.Text}"`)
				end
			end,
		},
		{
			-- one piece stands and the Second Tub is being built: a tick, a hammer and an empty ring
			"SpaSideProgress",
			function()
				timed(true)
				local running = { station = { item = "SecondTub", endsAt = os.time() + 130 } }
				open(true, { Counter1 = true }, running, {}, 1)
				local card = side("SpaTier2")
				if card == nil then
					return
				end
				local ticks, hammers, rings = 0, 0, 0
				for _, line in lines(card, 3) do
					if find("Done", line) then
						ticks += 1
					elseif find("Hammer", line) then
						hammers += 1
					else
						rings += 1
					end
				end
				if ticks ~= 1 or hammers ~= 1 or rings ~= 1 then
					error(
						`spaSide: {ticks} ticks, {hammers} hammers, {rings} rings; want one of each`
					)
				end
				-- a tick of the clock: the bar is not drawn again
				local rows, upgrades = rowsOf({ Counter1 = true }, running, {}, 1, os.time() + 2)
				h.UI.setBuild(rows, upgrades)
				h.UI.setBuildTrack(running, 2, {})
				task.wait()
				if card.Parent == nil then
					error("spaSide: a tick drew the bar again")
				end
			end,
		},
		{
			-- every piece stands: the level's own green button in the bar, big enough to tap
			"SpaSideLevelUp",
			function()
				open(true, { SecondTub = true, Counter1 = true, WaitSeats1 = true }, {}, {}, 1)
				local card = side("SpaTier2")
				if card == nil then
					return
				end
				local button = need("Action", card, "the level's button")
				if not button:IsA("GuiButton") then
					error("spaSide: the level's Action is not a button")
				end
				local l, t, r, b = box(card)
				local bl, bt, br, bb = box(button)
				if bl < l or br > r or bb > b + EDGE then
					error(
						`spaSide: the button ({bl},{bt} to {br},{bb}) runs out of the bar ({l},{t} to {r},{b})`
					)
				end
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				if BuildWindow.buttonFor("build", "SpaTier2") ~= button then
					error("spaSide: the guide arrow does not find the level's button")
				end
				local count = need("Count", card, "the count")
				-- (levelEvery) the level's own pieces, "3/3"; without that switch the row counts itself, "1/1"
				if
					not string.find(
						count.Text,
						if isOn("levelEvery") then "3/3" else "1/1",
						1,
						true
					)
				then
					error(`spaSide: the count reads "{count.Text}"`)
				end
			end,
		},
		{
			-- the level itself being built: the hammer and "Building", no second bar (buildOne)
			"SpaSideBuilding",
			function()
				timed(true)
				local built = table.clone(LEVEL2)
				for _, id in { "ThirdTub", "Counter2", "WaitSeats2", "BrushTable" } do
					built[id] = true
				end
				open(true, built, { room = { item = "SpaTier3", endsAt = os.time() + 300 } }, {}, 1)
				local card = side("SpaTier3")
				if card == nil then
					return
				end
				need("Hammer", card, "the level's hammer")
				local says = need("Says", card, "the level's word")
				if says.Text ~= "Building" then
					error(`spaSide: the bar says "{says.Text}"`)
				end
				if find("NowBar", card) then
					error("spaSide: the bar has a second progress bar")
				end
			end,
		},
		{
			-- the bar keeps its place on every tab
			"SpaSideTabs",
			function()
				open(true, LEVEL1, {}, {}, 1)
				local card = side("SpaTier2")
				if card == nil then
					return
				end
				-- its place in the window's body, as shares of the body (the window itself may be placed again)
				local function place(item: Instance): (number, number, number)
					local body = need("Body", nil, "the window's body")
					local bl, bt, br = box(body)
					local l, t, r = box(item)
					return (l - bl) / (br - bl), (t - bt) / (br - bl), (r - bl) / (br - bl)
				end
				local l, t, r = place(card)
				for _, tab in { "Upgrades", "Build" } do
					chooseTab(tab)
					local again = side("SpaTier2")
					if again == nil then
						error(`spaSide: the bar is gone on the {tab} tab`)
					end
					local al, at, ar = place(again)
					if
						math.abs(al - l) > 0.004
						or math.abs(at - t) > 0.004
						or math.abs(ar - r) > 0.004
					then
						error(
							`spaSide: the bar moved on the {tab} tab ({l},{t},{r} to {al},{at},{ar})`
						)
					end
					lines(again, 3)
				end
			end,
		},
		{
			-- the switch off: the card as it was, no bar at the side
			"SpaSideOff",
			function()
				open(false, LEVEL1, {}, {}, 1)
				if isOn("spaSide") then
					return -- a size in dev's switch state keeps the switch on: nothing to compare
				end
				if find("Side") then
					error("spaSide off: the side bar shows")
				end
				local old = oldCard()
				if old == nil then
					error("spaSide off: the Spa Level card is missing")
				end
				need("build_SpaTier2", old, "the Spa Level card")
				local rows = need("Rows", nil, "the list")
				local body = need("Body", nil, "the window's body")
				if rows.AbsolutePosition.X - body.AbsolutePosition.X > 40 then
					error("spaSide off: the list still leaves room for the bar")
				end
			end,
		},
	},
	close = function()
		timed(false)
		threePieces(false)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	end,
}
