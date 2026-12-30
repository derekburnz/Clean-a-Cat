--!nocheck
-- offerFits (issue 4583; Derek 2026-12-25: "The two builders pop-up UI bubble goes off the right side of the menu for
-- build on mobile"): the "2 builders" offer at the end of the Build window's tabs ends inside the window. The gate
-- draws Kit.minText words smaller than a phone does (a UIScale does not scale the 19 px floor there), so its own
-- offscreen check never saw this. Each scene works out how wide a phone draws the offer and fails when that passes
-- the tabs row's right end. Without a price the offer says "2 builders", with one the price too when it fits.
local h = ...

local FLAGS = {
	"helpersWindow",
	"workers",
	"helperTabs",
	"tubInBuild",
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"tabWidth",
	"windowRoom",
	"busyOffer",
	"busyBuy",
	"builderAd",
}

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- the screen px `text` takes at `size` screen px in the offer's font
local function across(text, size)
	return game:GetService("TextService")
		:GetTextSize(text, size, Enum.Font.FredokaOne, Vector2.new(2000, 200)).X
end

local function find(name)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item.Name == name and item:IsA("TextButton") and item.Parent.Name == "Tabs" then
			return item
		end
	end
	return nil
end

local function check(where)
	local pill = find("BusyOffer")
	if pill == nil then
		-- four tabs on a small phone: the offer is the line in the list instead
		for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
			if item.Name == "BusyOffer" then
				return
			end
		end
		error(`offerFits: {where} has no offer`)
	end
	local row = pill.Parent
	local wide = pill.AbsoluteSize.X
	if pill.AutomaticSize == Enum.AutomaticSize.X then
		local scale = pill.AbsoluteSize.Y / pill.Size.Y.Offset
		local floor = pill:FindFirstChildOfClass("UITextSizeConstraint")
		local size = math.max(pill.TextSize * scale, if floor then floor.MinTextSize else 0)
		local pad = pill:FindFirstChildOfClass("UIPadding")
		wide = across(pill.Text, size) + (pad.PaddingLeft.Offset + pad.PaddingRight.Offset) * scale
	end
	local past = pill.AbsolutePosition.X + wide - (row.AbsolutePosition.X + row.AbsoluteSize.X)
	if past > 0.5 then
		error(string.format("offerFits: %s ends %.1f px past the tabs row on a phone", where, past))
	end
	local label = pill:FindFirstChild("Words")
	if label then
		if label.Text == "" then
			error(`offerFits: {where} has no words`)
		end
		if across(label.Text, 14) > label.AbsoluteSize.X + 0.5 then
			error(`offerFits: {where} cuts "{label.Text}" off at 14 px`)
		end
	end
end

local function scene(price, tub)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("offerFits", true)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local now = os.time()
	local running = { station = { item = "ThirdTub", endsAt = now + 130 } }
	local built = { SecondTub = true }
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute("PassPrice_" .. BuildViewRules.BUSY_PASS, price)
	local rows =
		BuildViewRules.markShort(BuildViewRules.builds(running, built, now, isOn, 1), 50000)
	h.UI.setHelperTub(if tub then HelperTabRules.view(rows, built, running, {}, now, isOn) else nil)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuild(
		rows,
		BuildViewRules.markShort(
			BuildViewRules.upgrades(isOn, function(id)
				return id == "BubbleSoap"
			end, "Ribbon"),
			50000
		)
	)
	h.UI.setBuildTrack(running, 0)
	h.UI.setBuildOffer(true)
	h.UI.open("Build")
	h.UIShim.advance(1)
	check(if price then "the offer with its price" else "the offer")
end

return {
	scenes = {
		{
			"OfferFits",
			function()
				scene(nil, true)
			end,
		},
		{
			"OfferFitsPrice",
			function()
				scene(149, true)
			end,
		},
		{
			"OfferFitsNoTub",
			function()
				scene(149, false)
			end,
		},
	},
	close = function()
		game:GetService("ReplicatedStorage"):SetAttribute("PassPrice_SecondBuilder", nil)
		h.UI.setBuildOffer(false)
		h.UI.setHelperTub(nil)
	end,
}
