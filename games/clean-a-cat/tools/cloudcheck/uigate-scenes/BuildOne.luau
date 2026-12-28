--!nocheck
-- buildOne (issue 4141; Derek 2026-12-23, on two pictures of the Build window: "the having 2 build lines and finish
-- liunes seems a bit weird just onl;y use the top one and and make the finish bar the full thing (like how the
-- building in progress bar shows)"): only the strip at the window's top carries a build's bar and its finish tap.
-- BuildOneRunning fails when the running build's row or the Spa Level card has a bar or a time of its own;
-- BuildOneReady when the ready row has a button or the strip's ready bar is not the row's full width or not a
-- button; BuildOneBoth when a ready bar and a running card overlap; BuildOneOff when the old look changed with the
-- switch off (at the sizes with the default switches: a size in dev's switch state keeps every dev switch on).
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

-- The timed build these scenes check shows only with buildInstant off (issue 4733: a bought build stands at once). Dev
-- has the switch on, so it is held off here and put back.
local function timed(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_buildInstant",
		not hold and storage:GetAttribute("UIGatePin_buildInstant") == true
	)
end

-- the Build window on its Buildings tab as the game's controller fills it: the rows, then the builds
local function open(on: boolean, built, running, ready: { string }, builders: number)
	timed(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("buildOne", on)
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
		error(`buildOne: {what} is missing ({name})`)
	end
	return item
end

-- a row or card with nothing of its own to watch or press: no bar, no time, no button, no finish words
local function plain(found: Instance, what: string)
	for _, name in { "NowBar", "Now", "Finish", "Time" } do
		if find(name, found) then
			error(`buildOne: {what} still has its own {name}`)
		end
	end
	for _, item in found:GetDescendants() do
		if item:IsA("GuiButton") and shown(item) then
			error(`buildOne: {what} has a button ({item.Name})`)
		end
		if item:IsA("TextLabel") and shown(item) then
			if
				string.find(item.Text, "to finish", 1, true)
				or string.find(item.Text, "Ready in", 1, true)
			then
				error(`buildOne: {what} still says "{item.Text}"`)
			end
		end
	end
end

-- the row's mark where its button was: the picture disc and the word, inside the row
local function state(found: Instance, disc: string, word: string, what: string)
	local mark = need("State", found, `{what}'s mark`)
	need(disc, mark, `{what}'s picture`)
	local label = need("Word", mark, `{what}'s word`)
	if label.Text ~= word then
		error(`buildOne: {what} says "{label.Text}", want "{word}"`)
	end
	local right = mark.AbsolutePosition.X + mark.AbsoluteSize.X
	if right > found.AbsolutePosition.X + found.AbsoluteSize.X then
		error(`buildOne: {what}'s mark runs past its row`)
	end
end

-- the strip's piece of the build in `slot`: a button (ready) or not (running)
local function piece(slot: string, button: boolean): Instance
	local strip = need("Pinned", nil, "the strip")
	for _, item in strip:GetDescendants() do
		if item.Name == `Pill_{slot}` and shown(item) and item:IsA("GuiButton") == button then
			return item
		end
	end
	error(
		`buildOne: the strip has no {if button then "ready bar" else "running card"} (Pill_{slot})`
	)
end

-- the strip's ready bar: a button with the picture, the tick, the name and the finish words, all inside it
local function readyBar(slot: string): Instance
	local bar = piece(slot, true)
	need("Tile", bar, "the ready bar's picture")
	need("Tick", bar, "the ready bar's tick")
	local name = need("Name", bar, "the ready bar's name")
	local say = need("Say", bar, "the ready bar's words")
	if not string.find(say.Text, "to finish", 1, true) then
		error(`buildOne: the ready bar says "{say.Text}"`)
	end
	local right = bar.AbsolutePosition.X + bar.AbsoluteSize.X
	for _, item in { name, say, find("Nudge", bar) } do
		if item and item.AbsolutePosition.X + item.AbsoluteSize.X > right + 1 then
			error(`buildOne: {item.Name} runs past the ready bar`)
		end
	end
	-- on one line the name ends before the words start; stacked, the name stands over them
	local stacked = name.AbsolutePosition.Y + name.AbsoluteSize.Y <= say.AbsolutePosition.Y + 1
	if
		not stacked
		and name.AbsolutePosition.X + name.AbsoluteSize.X > say.AbsolutePosition.X + 1
	then
		error("buildOne: the ready bar's name runs into its words")
	end
	return bar
end

local function full(bar: Instance, what: string)
	local strip = need("Pinned", nil, "the strip")
	if bar.AbsoluteSize.X < strip.AbsoluteSize.X * 0.8 then
		error(`buildOne: {what} is {bar.AbsoluteSize.X} px of a {strip.AbsoluteSize.X} px strip`)
	end
	if
		bar.AbsolutePosition.X + bar.AbsoluteSize.X
		> strip.AbsolutePosition.X + strip.AbsoluteSize.X + 1
	then
		error(`buildOne: {what} runs past the strip`)
	end
end

return {
	scenes = {
		{
			-- Derek's first picture: the Second Tub being built. One bar and one time, in the strip
			"BuildOneRunning",
			function()
				local running = { station = { item = "SecondTub", endsAt = os.time() + 130 } }
				open(true, LEVEL1, running, {}, 1)
				local card = piece("station", false)
				need("Fill", card, "the card's fill")
				need("Time", card, "the card's time")
				full(card, "the running card")
				local found = need("build_SecondTub", nil, "the running build's row")
				plain(found, "the running row")
				state(found, "Hammer", "Building", "the running row")
				-- a tick: nothing is drawn again
				local rows, upgrades = rowsOf(LEVEL1, running, {}, 1, os.time() + 2)
				h.UI.setBuild(rows, upgrades)
				h.UI.setBuildTrack(running, 2, {})
				task.wait()
				if found.Parent == nil or card.Parent == nil then
					error("buildOne: a tick drew the row or the card again")
				end
			end,
		},
		{
			-- Derek's second picture: the Second Tub done. One finish control, the strip's bar, full width
			"BuildOneReady",
			function()
				open(true, LEVEL1, {}, { "SecondTub" }, 1)
				local bar = readyBar("station")
				full(bar, "the ready bar")
				local found = need("build_SecondTub", nil, "the ready build's row")
				plain(found, "the ready row")
				state(found, "Tick", "Ready", "the ready row")
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				if BuildWindow.buttonFor("build", "SecondTub") ~= nil then
					error("buildOne: the guide arrow still finds a button in the ready row")
				end
				if BuildWindow.readyRow() ~= "SecondTub" then
					error(
						"buildOne: the ready build is not reported (the HUD's Build arrow needs it)"
					)
				end
			end,
		},
		{
			-- a finished build beside a running one (two builders): the bar and the card share the strip
			"BuildOneBoth",
			function()
				open(
					true,
					LEVEL2,
					{ station = { item = "ThirdTub", endsAt = os.time() + 45 } },
					{ "Counter2" },
					2
				)
				local card = piece("station", false)
				local bar = nil
				local strip = need("Pinned", nil, "the strip")
				for _, item in strip:GetDescendants() do
					if
						item:IsA("GuiButton")
						and string.sub(item.Name, 1, 5) == "Pill_"
						and shown(item)
					then
						bar = item
					end
				end
				if bar == nil then
					error("buildOne: the finished build's bar is missing")
				end
				need("Say", bar, "the ready bar's words")
				if card.AbsolutePosition.Y == bar.AbsolutePosition.Y then
					local first, second = card, bar
					if bar.AbsolutePosition.X < card.AbsolutePosition.X then
						first, second = bar, card
					end
					if
						first.AbsolutePosition.X + first.AbsoluteSize.X > second.AbsolutePosition.X
					then
						error("buildOne: the ready bar and the running card overlap")
					end
				end
				for _, item in { card, bar } do
					local right = item.AbsolutePosition.X + item.AbsoluteSize.X
					if right > strip.AbsolutePosition.X + strip.AbsoluteSize.X + 1 then
						error(`buildOne: {item.Name} runs past the strip`)
					end
				end
				plain(need("build_ThirdTub", nil, "the running row"), "the running row")
				plain(need("build_Counter2", nil, "the ready row"), "the ready row")
			end,
		},
		{
			-- the Spa Level itself being built: the card says Building and has no second bar
			"BuildOneLevel",
			function()
				local built = table.clone(LEVEL2)
				for _, id in { "ThirdTub", "Counter2", "WaitSeats2", "BrushTable" } do
					built[id] = true
				end
				open(true, built, { room = { item = "SpaTier3", endsAt = os.time() + 300 } }, {}, 1)
				piece("room", false)
				local level = need("build_SpaTier3", nil, "the Spa Level card")
				need("Hammer", level, "the Spa Level card's hammer")
				if find("NowBar", level) then
					error("buildOne: the Spa Level card still has its own bar")
				end
				local says = need("Says", level, "the Spa Level card's line")
				if says.Text ~= "Building" then
					error(`buildOne: the Spa Level card says "{says.Text}"`)
				end
			end,
		},
		{
			-- the switch off: the row's bar and its Finish button as they were
			"BuildOneOff",
			function()
				open(false, LEVEL1, {}, { "SecondTub" }, 1)
				if isOn("buildOne") then
					return -- a size in dev's switch state keeps the switch on: nothing to compare
				end
				local found = need("build_SecondTub", nil, "the ready build's row")
				local button = need("Finish", found, "the ready row's Finish button")
				if not button:IsA("GuiButton") then
					error("buildOne off: the row's Finish is not a button")
				end
				if find("State", found) then
					error("buildOne off: the new mark shows")
				end
				local bar = piece("station", true)
				if find("Tick", bar) and find("Tick", bar).Parent.Name == "Tile" then
					error("buildOne off: the strip's pill is the new bar")
				end
				open(
					false,
					LEVEL1,
					{ station = { item = "SecondTub", endsAt = os.time() + 130 } },
					{},
					1
				)
				need(
					"NowBar",
					need("build_SecondTub", nil, "the running row"),
					"the running row's bar"
				)
			end,
		},
	},
	close = function()
		timed(false)
	end,
}
