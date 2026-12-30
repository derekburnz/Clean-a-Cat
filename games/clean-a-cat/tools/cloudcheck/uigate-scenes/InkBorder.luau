--!nocheck
-- InkBorder (issue 4876): a label with outlined words and a border of its own, the 2x coins button's price tag. The
-- border's turn took away the letter fillers (TextInkPlugs) the words' outline had put in, so every redraw of the HUD
-- built them again: 56 to 84 pieces each time a menu opened or closed. The scene fails (a script error, which the gate
-- counts) when the price has no fillers, when its rim is gone, or when a menu opened and closed built any of them again.
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."

local function side()
	return h.UIShim.require(HUD .. "SideButtons")
end

local function fillers(words)
	local plugs, face = 0, false
	for _, kid in words:GetChildren() do
		if kid.Name == "TextInkPlug" then
			plugs += 1
		elseif kid.Name == "TextInkFace" then
			face = true
		end
	end
	return plugs, face
end

-- `rainbow` (starterStack, issue 4747): the price in rainbow colours with no tag behind it keeps its fillers too
local function check(asked: boolean)
	h.allButtons(true)
	for _, name in
		{
			"textInk",
			"inkPlugs",
			"hudQuick",
			"hudPolish",
			"coinBoostButton",
			"boostPrice",
		}
	do
		h.flag(name, true)
	end
	h.flag("starterStack", asked)
	local rainbow = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("starterStack") -- dev's sizes keep it on
	h.UI.setCoinBoost({
		key = "DoubleCoins",
		icon = "ShopCoins2x",
		price = 5,
		caption = "5 Robux",
		says = "2x Coins for 5 Robux",
	})
	h.UIShim.advance(1)
	local words = side().find("CoinBoost"):FindFirstChild("Caption")
	local rim = words:FindFirstChild("TagRim")
	if not rainbow and (rim == nil or not rim.Enabled) then
		error("inkBorder: the price has no rim, so the scene checks nothing")
	elseif rainbow and rim and rim.Enabled then
		error("inkBorder: the rainbow price still has the tag's rim")
	end
	local function whole(when)
		local plugs, face = fillers(words)
		if plugs < 2 or not face then
			error(
				`inkBorder: {when}, the price has {plugs} letter fillers, its face: {face}`
			)
		end
	end
	whole("drawn")
	local before = words:GetChildren()
	h.UI.open("Supplies")
	h.UIShim.advance(1)
	h.UI.closeAll()
	h.UIShim.advance(0.6)
	whole("after a menu")
	for _, kid in before do
		if kid.Parent ~= words then
			error(
				`inkBorder: a menu opened and closed built the price's {kid.Name} again`
			)
		end
	end
end

return {
	scenes = {
		{
			"InkBorder",
			function()
				check(false)
			end,
		},
		{
			"InkBorderRainbow",
			function()
				check(true)
			end,
		},
	},
	close = function()
		h.UI.setCoinBoost(nil)
		side().setLook("CoinBoost", "ShopCoins2x", "", "")
	end,
}
