--!nocheck
-- buildBright (issue 5181; Derek 2026-12-29: "change the build menu coloring also"): the Build window in strong
-- colours. Fails when a row that is not locked has no strong face, when a word straight on it is not white with a
-- dark outline, when no row is of the state the scene is about, or when a switched off window has a strong face.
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
	"buildNow",
	"buildOne",
	"spaSide",
}
local storage = game:GetService("ReplicatedStorage")

local function isOn(name: string): boolean
	return storage:GetAttribute("LiveFlag_" .. name) == true
end

-- the timed build shows only with buildInstant off: held off here and put back
local function timed(hold: boolean)
	storage:SetAttribute(
		"LiveFlag_buildInstant",
		not hold and storage:GetAttribute("UIGatePin_buildInstant") == true
	)
end

local function open(on: boolean, tab: string, coins: number, running)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("buildBright", on)
	h.hud(true)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local now = os.time()
	local built = { Counter1 = true }
	local rows = Rules.markShort(Rules.builds(running, built, now, isOn, 1, {}), coins)
	Rules.numberPieces(rows, built, 1)
	local upgrades = Rules.markShort(
		Rules.upgrades(isOn, function(id: string): boolean
			return id == "BubbleSoap"
		end, "Ribbon"),
		coins
	)
	h.UI.setHelperTub(HelperTabRules.view(rows, built, running, {}, now, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(tab)
	h.UI.setBuildOld(nil)
	h.UI.setBuild(rows, upgrades)
	h.UI.setBuildTrack(running, 0, {})
	h.UI.open("Build")
	task.wait()
	local state = {}
	for _, list in { rows, upgrades } do
		for _, row in list do
			state[`{row.kind}_{row.id}`] = if row.short then "short" else row.state
		end
	end
	return state
end

-- Every drawn row, checked; how many of each state there are.
local function check(state): { [string]: number }
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	local seen = {}
	for _, item in gui:GetDescendants() do
		local is = state[item.Name]
		if is == nil or not item:IsA("Frame") or item.Parent.Name ~= "Rows" then
			continue
		end
		seen[is] = (seen[is] or 0) + 1
		if is == "locked" then
			continue
		end
		if item:FindFirstChild("BrightFace") == nil then
			error(`buildBright: {item.Name} ({is}) has no strong face`)
		end
		for _, label in item.Text:GetDescendants() do
			if
				not label:IsA("TextLabel")
				or label.Text == ""
				or string.sub(label.Name, 1, 7) == "TextInk"
			then
				continue
			end
			if
				math.min(label.TextColor3.R, label.TextColor3.G, label.TextColor3.B) < 0.9
				or label:FindFirstChildOfClass("UIStroke") == nil
			then
				error(`buildBright: "{label.Text}" on {item.Name} is not white with an outline`)
			end
		end
	end
	return seen
end

local function has(seen, states: { string })
	for _, name in states do
		if not seen[name] then
			error(`buildBright: no {name} row`)
		end
	end
end

return {
	scenes = {
		{
			"BuildBrightBuy",
			function()
				has(check(open(true, "Build", 3000, {})), { "buy" })
			end,
		},
		{
			-- too dear: blue beside the red button
			"BuildBrightShort",
			function()
				has(check(open(true, "Build", 0, {})), { "short" })
			end,
		},
		{
			"BuildBrightRunning",
			function()
				timed(true)
				local running = { station = { item = "SecondTub", endsAt = os.time() + 130 } }
				has(check(open(true, "Build", 3000, running)), { "running" })
				timed(false)
			end,
		},
		{
			"BuildBrightUpgrades",
			function()
				check(open(true, "Upgrades", 3000, {}))
			end,
		},
		{
			"BuildBrightTub",
			function()
				h.flag("tubInBuild", true)
				open(true, "Tub", 3000, {})
			end,
		},
		{
			"BuildBrightOff",
			function()
				open(false, "Build", 3000, {})
				for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
					if
						item.Name == "BrightFace"
						and item.Parent.Parent.Name == "Rows"
						and not isOn("buildBright")
					then
						error(`buildBright: {item.Parent.Name} is strong with the switch off`)
					end
				end
			end,
		},
	},
}
