--!nocheck
-- BuildTabWidth (issue 2836, switch tabWidth): the Upgrade window's four tabs (Buildings, Tub, Decor, Tools) with the
-- ink switches dev runs (menuContrast3's InkWords on the chosen tab, inkPlugs' copies inside them, edgeRoom's dot).
-- In Studio the chosen tab grew by AutomaticSize around its full-size ink words until it filled the row and pushed
-- the other three off the card; the shim never grows a box from a child sized by Scale, so the gate drew them in
-- place. Each scene fails (a script error) when a tab still grows by AutomaticSize, or when any tab's box leaves the
-- window's card. The check autoscale (uigate-checks.mjs) reports the same kind of box anywhere else.
local h = ...

local FLAGS = {
	"helpersWindow",
	"workers",
	"helperTabs",
	"tubInBuild",
	"builds",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"buildLines",
	"tubLook",
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"toolsBoard",
	"bowTiers",
	"menuContrast3",
	"textInk",
	"inkPlugs",
	"edgeRoom",
	"menuIcons",
	"windowRoom",
	"tabWidth",
}

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- each switch as it was before this file's scenes turned it on, put back in close (later scene files see the state
-- they would without this file)
local before = {}

-- the Build window's card around a piece, or nil for a piece of another window
local function card(piece)
	local at = piece
	while at and at.Name ~= "Card" do
		at = at.Parent
	end
	local window = at
	while
		window and not (window.Name == "Build" and window.Parent and window.Parent.Name == "Root")
	do
		window = window.Parent
	end
	return if window then at else nil
end

local function tabsInside(tab)
	for _, name in FLAGS do
		if before[name] == nil then
			before[name] = isOn(name)
		end
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local built = { SecondTub = true, TubLook1 = true }
	local rows =
		BuildViewRules.markShort(BuildViewRules.builds({}, built, 1000, isOn, 2, {}), 50000)
	h.UI.setHelperTub(HelperTabRules.view(rows, built, {}, {}, 1000, isOn))
	-- a Decor tab at every switch state: the last build row is decor when no switch gave one (as the BuildTabs scene)
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local decor = false
	for _, row in rows do
		decor = decor or BuildTabRules.tabOf(row, true) == BuildTabRules.DECOR
	end
	if not decor then
		rows[#rows].group = "decor"
	end
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(tab)
	h.UI.setBuild(
		rows,
		BuildViewRules.markShort(
			BuildViewRules.upgrades(isOn, function(id)
				return id == "BubbleSoap"
			end, "Ribbon"),
			50000
		)
	)
	h.UI.open("Build")
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local seen = 0
	for _, piece in gui:GetDescendants() do
		if
			piece:IsA("TextButton")
			and string.sub(piece.Name, 1, 3) == "Tab"
			and piece.Parent.Name == "Tabs"
		then
			local around = card(piece)
			if around == nil or not piece.Visible then
				continue
			end
			seen += 1
			if piece.AutomaticSize ~= Enum.AutomaticSize.None then
				error(
					`tabWidth: {piece.Name} still grows by AutomaticSize {piece.AutomaticSize.Name}`
				)
			end
			local left, right =
				piece.AbsolutePosition.X, piece.AbsolutePosition.X + piece.AbsoluteSize.X
			local cardLeft = around.AbsolutePosition.X
			local cardRight = cardLeft + around.AbsoluteSize.X
			if left < cardLeft - 0.5 or right > cardRight + 0.5 then
				error(
					string.format(
						"tabWidth: %s runs from %.1f to %.1f outside the card %.1f to %.1f",
						piece.Name,
						left,
						right,
						cardLeft,
						cardRight
					)
				)
			end
		end
	end
	-- (decorInBuild, issue 3940) the decor rows are in Buildings while that switch is on: no Decor tab then
	local want = if isOn(BuildTabRules.MERGE_FLAG) then 3 else 4
	if seen ~= want then
		error(
			`tabWidth: {seen} tabs drawn, wanted {want} (Buildings, Tub, Tools and, with decorInBuild off, Decor)`
		)
	end
end

return {
	scenes = {
		{
			"BuildTabWidth",
			function()
				tabsInside("Build")
			end,
		},
		{
			"BuildTabWidthTools",
			function()
				tabsInside("Upgrades")
			end,
		},
	},
	close = function()
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
		h.UI.setHelperTub(nil)
	end,
}
