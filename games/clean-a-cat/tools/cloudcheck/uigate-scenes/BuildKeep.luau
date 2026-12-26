--!nocheck
-- BuildKeep (issue 4286, switch buildKeep): the Build window keeps the pieces it drew. The scene opens Build, shuts it
-- and opens it again, changes the coins, the running build and the tab in between, and after each step fails (a script
-- error) when a row that did not change was built again, or when the kept window differs in any piece, word, place,
-- size or colour from the same window drawn whole.
local h = ...

-- seconds: long enough for the window to have popped open and its words to have settled (UI/TextRoom, issue 4705). The
-- two drawings are compared at rest: one was drawn as the window opened, the other in the open window
local REST = 3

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
	"buildPin",
	"buildNow",
	"buildOne",
	"shortRed",
	"spaSide",
	"buildKeep",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local PROPS = {
	"Visible",
	"Position",
	"Size",
	"AnchorPoint",
	"LayoutOrder",
	"ZIndex",
	"BackgroundColor3",
	"BackgroundTransparency",
	"Text",
	"TextSize",
	"TextColor3",
	"TextTransparency",
	"Image",
	"ImageTransparency",
	"Color",
	"Thickness",
	"Transparency",
	"Padding",
	"PaddingTop",
	"PaddingBottom",
	"PaddingLeft",
	"PaddingRight",
	"MinTextSize",
	"MaxTextSize",
}

-- a value in words: the gate's stand-in values print as table addresses
local function said(value: any): string
	local kind = typeof(value)
	if kind == "Color3" then
		return value:ToHex()
	elseif kind == "UDim" then
		return `{value.Scale},{value.Offset}`
	elseif kind == "UDim2" then
		return `{said(value.X)},{said(value.Y)}`
	elseif kind == "Vector2" then
		return `{value.X},{value.Y}`
	elseif kind == "ColorSequence" then
		local parts = {}
		for _, point in value.Keypoints do
			table.insert(parts, `{point.Time}:{said(point.Value)}`)
		end
		return table.concat(parts, ",")
	elseif type(value) == "table" then
		return kind
	end
	return tostring(value)
end

-- every piece under `root` as lines, siblings in the order of what they are, not of when they were made
local function drawing(root: Instance): string
	local parts = { root.ClassName, root.Name, tostring(root:GetAttribute("Says")) }
	for _, name in PROPS do
		local ok, value = pcall(function()
			return (root :: any)[name]
		end)
		if name == "Thickness" and root:GetAttribute("TextInk_Set") ~= nil then
			continue -- (UI/TextInk) an outline it wrote: see the note on the ink below
		end
		if ok and value ~= nil then
			table.insert(parts, `{name}={said(value)}`)
		end
	end
	local inner = {}
	for _, child in root:GetChildren() do
		-- not the ink of outlined letters: its px follow the window's scale at the moment it was written, so two
		-- whole drawings, one from an open (while the window pops in) and one from a refresh, differ there too
		if child:GetAttribute("Side") == nil then
			table.insert(inner, drawing(child))
		end
	end
	table.sort(inner)
	return table.concat(parts, ";") .. "\n" .. table.concat(inner, "")
end

local function firstDifference(a: string, b: string): string
	local left, right = string.split(a, "\n"), string.split(b, "\n")
	for index, line in left do
		if line ~= right[index] then
			return `kept: {line} / whole: {right[index]}`
		end
	end
	return "the whole drawing has more pieces"
end

return {
	scenes = {
		{
			"BuildKeep",
			function()
				for _, name in FLAGS do
					h.flag(name, true)
				end
				h.UI.setBuildOld(nil)
				local storage = game:GetService("ReplicatedStorage")
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
				local BuildWindow =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				local gui = game:GetService("Players").LocalPlayer.PlayerGui
				local function send(now: number, coins: number, built: { [string]: boolean })
					h.UI.setBuild(
						BuildViewRules.markShort(
							BuildViewRules.builds(
								{ station = { item = "ThirdTub", endsAt = 2500 } },
								built,
								now,
								isOn
							),
							coins
						),
						BuildViewRules.markShort(
							BuildViewRules.upgrades(isOn, function(id: string): boolean
								return id == "BubbleSoap"
							end, "Ribbon"),
							coins
						)
					)
				end
				local function body(): Instance
					for _, item in gui:GetDescendants() do
						local parent = item.Parent
						if item.Name == "TierBar" and parent and parent:FindFirstChild("Rows") then
							return parent
						end
					end
					error("BuildKeep: the Build window was not found")
				end
				local function rows(): { [string]: Instance }
					local out = {}
					for _, item in body():GetDescendants() do
						if item:IsA("Frame") and string.match(item.Name, "^%l+_%u%w+$") then
							out[item.Name] = item
						end
					end
					return out
				end
				local function reopen(change: () -> ())
					h.UI.closeAll()
					h.UIShim.advance(0.5)
					change()
					h.UI.open("Build")
					h.UIShim.advance(REST)
				end
				local probe = 0
				-- the window as it stands against the same window drawn whole: any switch that changes drops what was kept
				local function check(step: string)
					local kept = drawing(body())
					local before = rows()
					probe += 1
					storage:SetAttribute("LiveFlag_buildKeepProbe", probe)
					BuildWindow.refresh()
					h.UIShim.advance(REST)
					for name, card in rows() do
						if before[name] == card then
							error(`BuildKeep: {step}: the compare drawing kept {name}`)
						end
					end
					local whole = drawing(body())
					if kept ~= whole then
						error(`BuildKeep: {step}: {firstDifference(kept, whole)}`)
					end
				end
				-- how many rows drawn before are still the same ones
				local function same(before: { [string]: Instance }): (number, number)
					local stayed, all = 0, 0
					for name, card in rows() do
						all += 1
						if before[name] == card then
							stayed += 1
						end
					end
					return stayed, all
				end

				local built = { SecondTub = true }
				BuildWindow.choose(BuildTabRules.BUILD)
				reopen(function()
					send(1000, 1e9, built)
				end)
				local first = rows()
				reopen(function()
					send(1000, 1e9, built)
				end)
				local stayed, all = same(first)
				if all == 0 or stayed ~= all then
					error(`BuildKeep: a reopen built {all - stayed} of {all} rows again`)
				end
				check("a reopen")
				reopen(function()
					send(1007, 1e9, built) -- the running build moved on while the window was shut
				end)
				check("a running build")
				send(1008, 1e9, built) -- and its next second, in place, with the window open
				h.UIShim.advance(0.2)
				BuildWindow.refresh()
				h.UIShim.advance(1)
				check("a second in place")
				reopen(function()
					send(1009, 0, built) -- no coins: every Build button changes its face
				end)
				check("no coins")
				reopen(function()
					send(1010, 1e9, { SecondTub = true, WaitSeats1 = true })
				end)
				check("a build finished")
				BuildWindow.choose(BuildTabRules.UPGRADES)
				h.UIShim.advance(1)
				check("the Tools tab")
				BuildWindow.choose(BuildTabRules.BUILD)
				h.UIShim.advance(1)
				check("back on Buildings")
				BuildWindow.light("build", "WaitSeats2")
				h.UIShim.advance(1)
				check("a lit row")
				reopen(function() end) -- the light goes with the close
				check("the light gone")
				storage:SetAttribute("LiveFlag_buildKeepProbe", nil)
			end,
		},
	},
}
