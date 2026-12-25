--!nocheck
-- PhoneMenu (issue 3834, switch phoneMenu; Derek 2026-12-21: "rework how menu appears on mobile and move 2x money
-- (and change image) and how starter pack shows"). On a short screen the quick menu's buttons stand in lined-up
-- columns and hold only menus; the 2x money button (with its new coin and "x2" picture) and the Starter Pack button
-- stand side by side at the right under the goal card, clear of the jump button. Each scene fails (a script error,
-- which the gate counts) on a short screen when an offer is missing, sits in the quick menu, has its middle left of
-- the screen's right third, comes up over the goal card or onto the jump button, or when a second line's button does
-- not stand under a first line's; on a taller screen when the Starter Pack's own ad is gone. PhoneMenuOff is the
-- same with the switch off: the old menu, for the before picture.
local h = ...

local BOOST = {
	key = "DoubleCoins",
	icon = "ShopCoins2x",
	price = 25,
	caption = "25 Robux",
	says = "2x Coins for 25 Robux: see it in the Shop",
}

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function ad()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.StarterAd")
end

local function kit()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
end

local function tracker()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.QuestTracker")
end

local function setUp(on)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterSolid",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"starterTile",
			"thumbClear",
			"coinBoostButton",
		}
	do
		h.flag(name, true)
	end
	h.flag("phoneMenu", on)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoinBoost(BOOST)
	h.UIShim.advance(0.5)
end

local function shownIn(piece)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function check(what)
	local camera = workspace.CurrentCamera
	local wide = camera.ViewportSize.X
	local _, short = kit().screenScale()
	-- (offerBeside, issue 4579) with that switch on the Starter Pack stands beside the 2x money: scene file OfferBeside
	local moved = game:GetService("UserInputService").TouchEnabled
		and h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("offerBeside")
	if not short then
		if moved then
			return
		end
		if not ad().shown() then
			error(`phoneMenu: {what}: a taller screen lost the Starter Pack's ad`)
		end
		return
	end
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local area = camera.ViewportSize - Vector2.new(0, inset)
	local card = tracker().box()
	local cardBottom = if card then card.AbsolutePosition.Y + card.AbsoluteSize.Y else 0
	for _, window in if moved then { "CoinBoost" } else { "CoinBoost", "Starter" } do
		local button = side().find(window)
		if button == nil or not shownIn(button) then
			error(`phoneMenu: {what}: no {window} offer tile`)
		end
		-- (boostBeside, issue 4298) with that switch on the 2x money button stands beside the coins, above the goal card
		local beside = window == "CoinBoost"
			and h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("boostBeside")
		if
			button.Parent == nil
			or button.Parent.Name ~= (if beside then "BoostSpot" else "Offers")
		then
			error(`phoneMenu: {what}: {window} is still in the quick menu`)
		end
		local at, size = button.AbsolutePosition, button.AbsoluteSize
		local middle = at.X + size.X / 2
		if middle < wide * 2 / 3 then
			error(
				string.format(
					"phoneMenu: %s: %s's middle is at x %.1f of %d px",
					what,
					window,
					middle,
					wide
				)
			)
		end
		if at.Y < cardBottom and not beside then
			error(
				string.format(
					"phoneMenu: %s: %s comes up %.1f px over the goal card",
					what,
					window,
					cardBottom - at.Y
				)
			)
		end
		if size.X < 44 or size.Y < 44 then
			error(
				string.format("phoneMenu: %s: %s is %.1f x %.1f px", what, window, size.X, size.Y)
			)
		end
		if game:GetService("UserInputService").TouchEnabled then
			local small = math.min(area.X, area.Y) <= 500
			local jumpLeft = area.X - (if small then 95 else 170)
			local jumpTop = area.Y - (if small then 90 else 210)
			if at.X + size.X > jumpLeft and at.Y + size.Y + 14 > jumpTop then
				error(`phoneMenu: {what}: {window} reaches the jump button`)
			end
		end
	end
	-- the quick menu's second line stands in the first line's columns
	local columns = {}
	local holder = nil
	for _, window in { "Shop", "Build" } do
		local button = side().find(window)
		if button and button.Parent then
			holder = button.Parent.Parent
		end
	end
	if holder then
		local top = holder:FindFirstChild("Top")
		local bottom = holder:FindFirstChild("Bottom")
		for _, button in top:GetChildren() do
			if button:IsA("GuiButton") and button.Visible then
				table.insert(columns, button.AbsolutePosition.X)
			end
		end
		if bottom.Visible then
			for _, button in bottom:GetChildren() do
				if button:IsA("GuiButton") and button.Visible then
					local x = button.AbsolutePosition.X
					local found = false
					for _, column in columns do
						found = found or math.abs(column - x) <= 1
					end
					if not found then
						error(
							string.format(
								"phoneMenu: %s: %s at x %.1f is in no column of the first line",
								what,
								button.Name,
								x
							)
						)
					end
				end
			end
		end
	end
end

return {
	scenes = {
		{
			"PhoneMenu",
			function()
				setUp(true)
				check("both offers")
			end,
		},
		{
			"PhoneMenuOff",
			function()
				setUp(false)
			end,
		},
	},
	close = function()
		h.flag("phoneMenu", false)
		h.UI.setCoinBoost(nil)
		side().setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side().find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
