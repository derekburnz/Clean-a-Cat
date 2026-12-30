--!nocheck
-- TabWords (issue 3922, switch tabWords; Derek 2026-12-22, over the Upgrades window's three round pictures: "can put
-- quick text with these tabs inside upgrades menu"): every tab of a window's row has a word beside or under its
-- picture, on every tab of the group and at every size. Opens each group's windows in turn and fails (a script error)
-- when a tab has no word, a word is cut, the row reaches the coins or the X, a tap is under 44 px, or (issue 3883)
-- a pill stands somewhere else or has another size than on the group's first tab.
local h = ...

local before = {} -- each switch as it was before these scenes, put back in close
local function turnOn(name)
	if before[name] == nil then
		before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
			== true
	end
	h.flag(name, true)
end

local ROW = {
	"hudQuick",
	"windowFit",
	"windowClear",
	"windowCentre",
	"windowBig",
	"windowTabRow",
	"tabRowStill",
	"tabRowWide",
	"tabRowCalm",
	"rowTapWide",
	"tabWords",
}
local function rowOn()
	for _, name in ROW do
		turnOn(name)
	end
end

-- the open window `name`'s layer, band and tab row, or nil
local function rowOf(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Band" then
			local layer = piece.Parent
			while layer and layer.Name ~= name do
				layer = layer.Parent
			end
			local tabs = piece:FindFirstChild("Tabs")
			if layer and layer.Visible and tabs then
				return layer, piece, tabs
			end
		end
	end
	return nil
end

local function right(piece)
	return piece.AbsolutePosition.X + piece.AbsoluteSize.X
end

-- The Build window with rows in it, as a new player has: with none it is the "All caught up!" note (TabWordsCaughtUp),
-- and what it showed hung on the scenes run before.
local function seedBuild()
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local function isOn(name)
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	for _, name in
		{ "buildWindow", "builds", "buildTabs", "tubBuilds", "dirtLevels", "buildCatalogue" }
	do
		turnOn(name)
	end
	h.UI.setBuildOld(nil)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuild(
		BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
		BuildViewRules.upgrades(isOn, function(id)
			return id == "BubbleSoap"
		end, "Ribbon")
	)
end

local function check(windows)
	local WindowTabs = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
	local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
	rowOn()
	if windows[1] == "Build" then
		seedBuild()
	end
	h.UI.setCoins(1234567)
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	local first = {}
	local wrong = {}
	for _, window in windows do
		h.UI.open(window)
		h.UIShim.advance(1)
		local layer, band, tabs = rowOf(window)
		if layer == nil then
			continue -- this switch state has no such tab
		end
		local close = layer:FindFirstChild("Close", true)
		local coins = band:FindFirstChild("Coins")
		local stop = close.AbsolutePosition.X
		if coins and coins.Visible then
			stop = math.min(stop, coins.AbsolutePosition.X)
		end
		if right(tabs) > stop + 0.5 then
			table.insert(
				wrong,
				string.format("%s: row ends %.1f, stop %.1f", window, right(tabs), stop)
			)
		end
		for _, pill in tabs:GetChildren() do
			if not pill:IsA("GuiButton") then
				continue
			end
			local at = window .. "/" .. pill.Name
			local word = pill:FindFirstChild("Word", true)
			if word == nil or word.Text == "" then
				table.insert(wrong, at .. ": no word")
			end
			local w, t = pill.AbsoluteSize.X, pill.AbsoluteSize.Y
			if w < 43.5 or t < 43.5 then
				table.insert(wrong, string.format("%s: tap %.1f x %.1f", at, w, t))
			end
			local was = first[pill.Name]
			if was == nil then
				first[pill.Name] = { x = pill.AbsolutePosition.X, w = w }
			elseif math.abs(was.x - pill.AbsolutePosition.X) > 0.5 or math.abs(was.w - w) > 0.5 then
				table.insert(
					wrong,
					string.format(
						"%s: x %.1f w %.1f, was %.1f w %.1f",
						at,
						pill.AbsolutePosition.X,
						w,
						was.x,
						was.w
					)
				)
			end
		end
	end
	if next(first) == nil and LiveFlags.isOn("hudQuick") then
		error("TabWords: no tab row in " .. windows[1])
	end
	for _, line in wrong do
		task.spawn(error, "TabWords: " .. line)
	end
end

return {
	scenes = {
		{
			"TabWordsUpgrades",
			function()
				h.hud(true)
				for _, name in
					{
						"shopOnly",
						"spaSupplies",
						"cosmeticsMenu",
						"passWear",
						"looksSwap",
						"spaDecorTab",
					}
				do
					turnOn(name)
				end
				check({ "Build", "Supplies", "SpaDecor", "Build" })
			end,
		},
		{
			-- the row's measures taken from a title standing in the band's middle (as Studio showed it on the first tab:
			-- half the room gone, no words), with signals deferred so the row is laid before they land
			"TabWordsTitleMiddle",
			function()
				h.hud(true)
				for _, name in
					{
						"shopOnly",
						"spaSupplies",
						"cosmeticsMenu",
						"passWear",
						"looksSwap",
						"spaDecorTab",
					}
				do
					turnOn(name)
				end
				check({ "Build" })
				local layer, band = rowOf("Build")
				if layer == nil then
					error("TabWords: no tab row in Build")
				end
				local title = band:FindFirstChild("Title")
				title:SetAttribute("HomeX", nil)
				title.Position =
					UDim2.new(0, math.floor(band.Parent.Parent.Size.X.Offset * 0.6), 0.5, 0)
				h.UIShim.deferSignals = true
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
					.show("Build", layer)
				h.UIShim.advance(1)
				h.UIShim.deferSignals = false
				local _, _, tabs = rowOf("Build")
				local found, x = tabs:FindFirstChild("Word", true), tabs.AbsolutePosition.X
				check({ "Build" })
				local _, _, again = rowOf("Build")
				if found == nil then
					error("TabWords: no words with the title in the middle")
				elseif math.abs(again.AbsolutePosition.X - x) > 0.5 then
					error("TabWords: the row starts at the title, not beside the badge")
				end
			end,
		},
		{
			-- a layout signal centres the title while Window.fit is still placing it (Studio, issue 3883): the title's
			-- kept left place must be the one fit worked out
			"TabWordsHomeKept",
			function()
				h.hud(true)
				for _, name in { "shopOnly", "spaSupplies", "menuFrame" } do
					turnOn(name)
				end
				check({ "Build" })
				local _, band = rowOf("Build")
				local title = band:FindFirstChild("Title")
				local home = title:GetAttribute("HomeX")
				local busy = false
				local hook = title:GetPropertyChangedSignal("Position"):Connect(function()
					if not busy then
						busy = true
						title.Position = UDim2.new(0, 367, 0.5, 0)
						busy = false
					end
				end)
				title.Position = UDim2.new(0, 1, 0.5, 0)
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.open("Build")
				h.UIShim.advance(1)
				hook:Disconnect()
				local now = title:GetAttribute("HomeX")
				if now == 367 or now ~= home then
					error(
						string.format(
							"TabWords: the title's left place is %s, was %s",
							tostring(now),
							tostring(home)
						)
					)
				end
			end,
		},
		{
			-- nothing left to build: the note's picture and line fill a tablet's tall room, no blank band (emptyspace)
			"TabWordsCaughtUp",
			function()
				h.hud(true)
				-- the first two give Build its tab row, roomFill draws the note
				for _, name in { "shopOnly", "spaSupplies", "roomFill" } do
					turnOn(name)
				end
				check({ "Build" })
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.setHelperTub(nil)
				h.UI.setBuild({}, {})
				h.UI.open("Build")
				h.UIShim.advance(1)
				local layer = rowOf("Build")
				if layer and not layer:FindFirstChild("EmptyNote", true) then
					error("TabWords: no caught up note with nothing to build")
				end
			end,
		},
		{
			"TabWordsRewards",
			function()
				-- the row's two tabs: Daily, and Gifts, which is in this window only with these two (issue 4713)
				turnOn("playGifts")
				turnOn("rewardsOne")
				h.hud(true)
				check({ "Checkin", "PlayGifts", "Checkin" })
			end,
		},
		{
			"TabWordsPets",
			function()
				h.hud(true)
				check({ "Pets", "Cosmetics", "Pets" })
			end,
		},
		{
			"TabWordsSettings",
			function()
				h.hud(true)
				check({ "Settings", "Profile", "Settings" })
			end,
		},
	},
	close = function()
		h.UIShim.deferSignals = false
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
