--!nocheck
-- buildNow (issue 4023; Derek 2026-12-22: "make the in progress builds more obvious"): a build in progress in the
-- Build window. The strip's wide card that is its own thick bar, the build's row with the hammer, "Building" and the
-- bar where its button was, and the Spa Level card marking the piece being built. Each scene fails when the piece it
-- is about is missing; BuildNowOne also fails when a tick draws the rows or the card again, and BuildNowOff when the
-- old look changed with the switch off (at the sizes with the default switches: a size in dev's switch state keeps
-- every dev switch on).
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
}

-- a spa at Level 2 with nothing of Level 3 built, and one at Level 2 with every piece of Level 3 standing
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

-- the Build window on its Buildings tab as the game's controller fills it: the rows, then the running builds
local function open(on: boolean, built, running, ready: { string }, builders: number)
	timed(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("buildNow", on)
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

-- the first piece on screen with that name, under `under` when given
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
		error(`buildNow: {what} is missing ({name})`)
	end
	return item
end

-- a bar that shows its time and a fill that has started
local function barOf(holder: Instance, what: string)
	local fill = need("Fill", holder, `{what}'s fill`)
	local time = need("Time", holder, `{what}'s time`)
	if time.Text == "" then
		error(`buildNow: {what} shows no time`)
	end
	if fill.Size.X.Scale <= 0 or fill.Size.X.Scale > 1 then
		error(`buildNow: {what}'s fill is {fill.Size.X.Scale} of its bar`)
	end
	if fill.AbsoluteSize.X > holder.AbsoluteSize.X + 1 then
		error(`buildNow: {what}'s fill runs past its bar`)
	end
end

-- the strip's card of the build in `slot`: a frame with the hammer, the fill and the time, and nothing to press
local function card(slot: string): Instance
	local strip = need("Pinned", nil, "the strip")
	-- a finished build's green pill may wear the same name (its item's slot): the card is the one that is no button
	local pill = nil
	for _, item in strip:GetDescendants() do
		if item.Name == `Pill_{slot}` and shown(item) and not item:IsA("GuiButton") then
			pill = item
		end
	end
	if pill == nil then
		error(`buildNow: the running build's card is missing or a button (Pill_{slot})`)
	end
	for _, item in pill:GetDescendants() do
		if item:IsA("GuiButton") then
			error(`buildNow: {item.Name} in the card is a button`)
		end
	end
	need("Hammer", pill, "the card's hammer")
	need("Name", pill, "the card's name")
	barOf(pill, "the card")
	return pill
end

-- the row of the build `id`: the hammer, the word and the bar where its button was, and no countdown in its line
local function row(id: string): Instance
	local found = need(`build_{id}`, nil, "the running build's row")
	if isOn("buildOne") then
		-- (buildOne, issue 4141) a size in dev's switch state: the strip alone has the bar, the row keeps the hammer
		-- and the word (scene file BuildOne.luau checks that look)
		local state = need("State", found, "the row's Building mark")
		need("Hammer", state, "the row's hammer")
		return found
	end
	local column = need("Now", found, "the row's Building column")
	need("Hammer", column, "the row's hammer")
	local word = need("Word", column, "the row's word")
	if word.Text ~= "Building" then
		error(`buildNow: the row says {word.Text}`)
	end
	barOf(need("NowBar", column, "the row's bar"), "the row's bar")
	for _, item in found:GetDescendants() do
		if
			item:IsA("TextLabel")
			and shown(item)
			and string.find(item.Text, "Ready in", 1, true)
		then
			error(`buildNow: the row still says "{item.Text}" beside its bar`)
		end
		if item:IsA("GuiButton") and shown(item) then
			error(`buildNow: the running row has a button ({item.Name})`)
		end
	end
	return found
end

return {
	scenes = {
		{
			-- Derek's picture: the Third Tub being built at Spa Level 2
			"BuildNowOne",
			function()
				local running = { station = { item = "ThirdTub", endsAt = os.time() + 130 } }
				open(true, LEVEL2, running, {}, 1)
				local pill = card("station")
				local strip = need("Pinned", nil, "the strip")
				if pill.AbsoluteSize.X < strip.AbsoluteSize.X * 0.8 then
					error(
						`buildNow: one build's card is {pill.AbsoluteSize.X} px of a {strip.AbsoluteSize.X} px strip`
					)
				end
				local found = row("ThirdTub")
				local level = need("build_SpaTier3", nil, "the Spa Level card")
				need("Hammer", level, "the hammer on the piece being built")
				-- (spaSide, issue 4205) as the bar at the window's side the level has a line per piece, and the
				-- hammer above is on the Third Tub's own line: no "Building: ..." words to read
				local says = nil
				if level.Parent.Name ~= "Side" then
					says = need("Says", level, "the Spa Level card's line")
					if says.Text ~= "Building: Third Tub" then
						error(`buildNow: the Spa Level card says "{says.Text}"`)
					end
				end
				-- a tick: the same rows and the same builds two seconds on. Nothing is drawn again, the time moves.
				local time = need("Time", pill, "the card's time")
				local before = time.Text
				local rows, upgrades = rowsOf(LEVEL2, running, {}, 1, os.time() + 2)
				h.UI.setBuild(rows, upgrades)
				h.UI.setBuildTrack(running, 2, {})
				task.wait()
				if found.Parent == nil or level.Parent == nil then
					error("buildNow: a tick drew the rows again")
				end
				if pill.Parent == nil then
					error("buildNow: a tick drew the strip's card again")
				end
				if time.Text == before then
					error(`buildNow: the card's time stayed {before} over a tick`)
				end
				if says and says.Text ~= "Building: Third Tub" then
					error(`buildNow: after a tick the Spa Level card says "{says.Text}"`)
				end
				if not isOn("buildOne") then
					barOf(need("NowBar", found, "the row's bar"), "the row's bar after a tick")
				end
			end,
		},
		{
			-- two builders at work: two cards share the strip
			"BuildNowTwo",
			function()
				open(true, LEVEL2, {
					station = { item = "ThirdTub", endsAt = os.time() + 130 },
					room = { item = "VipRoom", endsAt = os.time() + 5400 },
				}, {}, 2)
				local one, two = card("station"), card("room")
				if one.AbsolutePosition.Y == two.AbsolutePosition.Y then
					local a, b = one.AbsolutePosition.X, two.AbsolutePosition.X
					local first, second = if a < b then one else two, if a < b then two else one
					if
						first.AbsolutePosition.X + first.AbsoluteSize.X > second.AbsolutePosition.X
					then
						error("buildNow: the two cards overlap")
					end
				end
				row("ThirdTub")
			end,
		},
		{
			-- a finished build waits beside a running one: the green pill keeps its look, the card takes the rest
			"BuildNowReady",
			function()
				open(
					true,
					LEVEL2,
					{ station = { item = "ThirdTub", endsAt = os.time() + 45 } },
					{ "Counter2" },
					2
				)
				card("station")
				local strip = need("Pinned", nil, "the strip")
				local ready = nil
				for _, item in strip:GetDescendants() do
					if item:IsA("GuiButton") and string.sub(item.Name, 1, 5) == "Pill_" then
						ready = item
					end
				end
				if ready == nil then
					error("buildNow: the finished build's pill is not a button any more")
				end
				row("ThirdTub")
			end,
		},
		{
			-- Finish now and the bell keep their places beside the cards
			"BuildNowFinish",
			function()
				for _, name in { "finishNow", "finishPill", "longBuildOffer", "pillBell" } do
					h.flag(name, true)
				end
				local FinishPillRules = h.UIShim.require("ReplicatedStorage.Shared.FinishPillRules")
				local prices = { FinishTier1 = 5, FinishTier2 = 15, FinishTier3 = 35 }
				h.UI.useBuildFinish(function(slot: string, left: number)
					return FinishPillRules.offer(slot, left, {}, function(key: string): number?
						return prices[key]
					end)
				end, function() end)
				h.UI.useBuildBell(function()
					return "room"
				end, function() end)
				-- two builds with their buttons where the switches are dev's: two strip rows on a small phone. With
				-- the default switches that many rows push the window's X onto the coin pill with or without
				-- buildNow (closecoins, a mix of switches no game has), so those sizes get the one build.
				local dev = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_buildNow")
					== true
				local running = { room = { item = "VipRoom", endsAt = os.time() + 5400 } }
				if dev then
					running.station = { item = "ThirdTub", endsAt = os.time() + 200 }
				end
				open(true, LEVEL2, running, {}, 2)
				card("room")
				if dev then
					card("station")
				end
				local strip = need("Pinned", nil, "the strip")
				local buttons = 0
				for _, item in strip:GetDescendants() do
					if item:IsA("GuiButton") and shown(item) then
						buttons += 1
						local right = item.AbsolutePosition.X + item.AbsoluteSize.X
						if right > strip.AbsolutePosition.X + strip.AbsoluteSize.X + 1 then
							error(`buildNow: {item.Name} runs past the strip`)
						end
					end
				end
				if buttons < 2 then
					error(
						`buildNow: {buttons} buttons beside the cards, want Finish now and the bell`
					)
				end
			end,
		},
		{
			-- the Spa Level itself being built: its card shows the bar
			"BuildNowLevel",
			function()
				local built = table.clone(LEVEL2)
				for _, id in { "ThirdTub", "Counter2", "WaitSeats2", "BrushTable" } do
					built[id] = true
				end
				open(true, built, { room = { item = "SpaTier3", endsAt = os.time() + 300 } }, {}, 1)
				card("room")
				local level = need("build_SpaTier3", nil, "the Spa Level card")
				need("Hammer", level, "the Spa Level card's hammer")
				if isOn("buildOne") then
					return -- (buildOne) the strip alone has the bar: scene file BuildOne.luau
				end
				local bar = need("NowBar", level, "the Spa Level card's bar")
				barOf(bar, "the Spa Level card's bar")
				local right = bar.AbsolutePosition.X + bar.AbsoluteSize.X
				if right > level.AbsolutePosition.X + level.AbsoluteSize.X - 4 then
					error("buildNow: the Spa Level card's bar runs to its edge")
				end
			end,
		},
		{
			-- the switch off: the pill, the row and the Spa Level card as they were
			"BuildNowOff",
			function()
				open(
					false,
					LEVEL2,
					{ station = { item = "ThirdTub", endsAt = os.time() + 130 } },
					{},
					1
				)
				if isOn("buildNow") then
					return -- a size in dev's switch state keeps the switch on: the look above again, nothing to compare
				end
				local strip = need("Pinned", nil, "the strip")
				local pill = need("Pill_station", strip, "the running build's pill")
				if not pill:IsA("GuiButton") then
					error("buildNow off: the pill is not the old button")
				end
				local found = need("build_ThirdTub", nil, "the running build's row")
				if find("Now", found) or find("NowBar") or find("Hammer") then
					error("buildNow off: a piece of the new look shows")
				end
				local says = need("Says", found, "the row's line")
				if not string.find(says.Text, "Ready in", 1, true) then
					error(`buildNow off: the row says "{says.Text}"`)
				end
			end,
		},
	},
	close = function()
		timed(false)
	end,
}
