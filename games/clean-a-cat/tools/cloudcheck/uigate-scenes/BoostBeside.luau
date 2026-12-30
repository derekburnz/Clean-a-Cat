--!nocheck
-- BoostBeside (issues 4298 and 4304, switch boostBeside; Derek 2026-12-24: "honestly move this pass on screen to be next
-- to the money up here" and "if someone buys 2x replace this same area with 3x"). The coin boost button stands just left
-- of the coin pill at every size. Each scene fails (a script error, which the gate counts) when it is not there, is
-- under 44 px, comes closer than 6 px to the pill, or touches the top row's icons, the goal card or the quick menu.
--   BoostBeside        with the goal card, the Starter Pack and the widest count of coins
--   BoostBesideThree   the purchase, through the real CoinBoostController: x2, then x3 at once, x4, then nothing;
--                      left on x3 for the picture
--   BoostBesideBells   the "+N" bells pop beside it, touching neither it nor the quick menu
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
local Passes = h.UIShim.require("ReplicatedStorage.Shared.Passes")
local Replicated = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local PRICES = { DoubleCoins = 5, TripleCoins = 39, QuadCoins = 79 }
local RIM = 2 -- the price tag's

local function side()
	return h.UIShim.require(CLIENT .. "UI.HUD.SideButtons")
end

local function shownIn(piece)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return up == gui
end

local function find(name)
	for _, piece in player:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece) then
			return piece
		end
	end
	return nil
end

-- A piece's box, with its words' where `words` is set: x0, y0, x1, y1
local function box(piece, words)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	local b = { at.X, at.Y, at.X + size.X, at.Y + size.Y }
	if words then
		for _, label in piece:GetDescendants() do
			if label:IsA("TextLabel") and label.Text ~= "" and shownIn(label) then
				local a, s = label.AbsolutePosition, label.AbsoluteSize
				b[1], b[2] = math.min(b[1], a.X - RIM), math.min(b[2], a.Y - RIM)
				b[3], b[4] = math.max(b[3], a.X + s.X + RIM), math.max(b[4], a.Y + s.Y + RIM)
			end
		end
	end
	return b
end

local function apart(what, a, name, b)
	if a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then
		error(
			string.format(
				"boostBeside: %s (%.0f %.0f %.0f %.0f) is over %s (%.0f %.0f %.0f %.0f)",
				what,
				a[1],
				a[2],
				a[3],
				a[4],
				name,
				b[1],
				b[2],
				b[3],
				b[4]
			)
		)
	end
end

local function setUp()
	h.allButtons(true)
	for _, name in
		{
			"hudTidy",
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"topRightClear",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterTile",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"goalEdge",
			"thumbClear",
			"phoneMenu",
			"petsLeft",
			"inviteTop",
			"inviteChip",
			"oneInvite",
			"passes",
			"coinBoostButton",
			"boostPrice",
			"boostBuyNow",
			"boostBack",
			"coinLadder",
			"quadCoins",
			"boostBeside",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(999999)
end

local function boost(key)
	h.UI.setCoinBoost({
		key = key,
		icon = "ShopCoins2x",
		price = PRICES[key],
		caption = `{PRICES[key]} Robux`,
		says = `2x Coins for {PRICES[key]} Robux`,
	})
end

local function check(what)
	h.UIShim.advance(0.5)
	local button = side().find("CoinBoost")
	if button == nil or not shownIn(button) or button.Parent.Name ~= "BoostSpot" then
		error(`boostBeside: {what}: the offer is not beside the coin pill`)
	end
	local size = button.AbsoluteSize
	if size.X < 44 or size.Y < 44 then
		error(
			string.format("boostBeside: %s: the tap area is %.1f x %.1f px", what, size.X, size.Y)
		)
	end
	local pill = find("Coins")
	local mine, coins = box(button, true), box(pill)
	local gap = coins[1] - mine[3]
	if gap < 6 or gap > 36 then
		error(string.format("boostBeside: %s: %.1f px from the coin pill", what, gap))
	end
	if math.abs(mine[2] - coins[2]) > 12 then
		error(string.format("boostBeside: %s: its top is %.1f px off", what, mine[2] - coins[2]))
	end
	local card = h.UIShim.require(CLIENT .. "UI.HUD.QuestTracker").box()
	if card and shownIn(card) then
		apart(what, mine, "the goal card", box(card))
	end
	local menu = find("SideButtons")
	for _, other in menu and menu:GetDescendants() or {} do
		if other:IsA("GuiButton") and shownIn(other) then
			apart(what, mine, other.Name, box(other, true))
		end
	end
	-- AbsolutePosition counts from under the top inset in both guis
	local pills = find("Pills")
	for _, other in pills and pills:GetChildren() or {} do
		if other:IsA("GuiButton") and shownIn(other) then
			apart(what, mine, other.Name, box(other))
		end
	end
	return button, mine
end

local function bells(n)
	local pill = BellViewRules.pill(true, true, n, 350, true, false)
	h.UI.setBells(
		pill,
		{ bells = pill.text, gift = true, rows = BellViewRules.rows({}, n), presents = {} }
	)
end

local function own(key, value)
	player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. key, value)
	h.UIShim.advance(0.2)
end

local function caption(button)
	for _, label in button:GetDescendants() do
		-- (starterStack, issue 4747) the price is a number and Roblox's Robux sign there
		local text = if label:IsA("TextLabel")
			then string.gsub(label.Text, "\u{E002}", "Robux")
			else ""
		if string.find(text, "Robux") and shownIn(label) then
			return text
		end
	end
	return "no price"
end

local function word(button)
	for _, label in button:GetDescendants() do
		if label:IsA("TextLabel") and string.match(label.Text, "^x%d$") and shownIn(label) then
			return label.Text
		end
	end
	return "no word"
end

local started = false

return {
	scenes = {
		{
			"BoostBeside",
			function()
				setUp()
				boost("DoubleCoins")
				check("x2")
			end,
		},
		{
			"BoostBesideThree",
			function()
				setUp()
				for key, price in PRICES do
					Replicated:SetAttribute(Passes.PRICE_PREFIX .. key, price)
					player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. key, nil)
				end
				player:SetAttribute("TutorialDone", true)
				if not started then
					started = true
					local controller = h.UIShim.require(CLIENT .. "Controllers.CoinBoostController")
					controller.Init({})
					-- the gate has no server: a wait for its remote (PhotoPaid, boostSooner) would stop the scene unseen
					local Remotes = h.UIShim.require("ReplicatedStorage.Shared.Remotes")
					local event = Remotes.event
					rawset(Remotes, "event", function()
						return { OnClientEvent = { Connect = function() end } }
					end)
					local ok, why = pcall(controller.Start)
					rawset(Remotes, "event", event)
					if not ok then
						error(why, 0)
					end
				end
				h.UIShim.advance(0.5) -- boostBack: a player back with the tutorial done has no three minutes to wait
				local function expect(x, robux)
					local button = check(x)
					if word(button) ~= x or caption(button) ~= robux then
						error(`boostBeside: {word(button)} {caption(button)}, not {x} {robux}`)
					end
				end
				expect("x2", "5 Robux")
				own("DoubleCoins", true)
				expect("x3", "39 Robux")
				own("TripleCoins", true)
				expect("x4", "79 Robux")
				own("QuadCoins", true)
				if find("BoostSpot") then
					error("boostBeside: every coin pass is owned and the spot still shows")
				end
				own("QuadCoins", nil)
				own("TripleCoins", nil)
				expect("x3", "39 Robux")
			end,
		},
		{
			"BoostBesideBells",
			function()
				setUp()
				-- (issue 4585) bellQuiet hides the chip this scene checks; h.flag cannot turn off a switch dev's state pins
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_bellQuiet", false)
				for _, name in { "christmasEvent", "bellBeside" } do
					h.flag(name, true)
				end
				workspace:SetAttribute("ChristmasOn", true)
				boost("DoubleCoins")
				bells(20000)
				bells(20450)
				bells(20900)
				h.UIShim.advance(0.5)
				local _, mine = check("with bells")
				local chip = find("BellPop")
				if chip == nil then
					error("boostBeside: no bells pop")
				end
				local pop = box(chip)
				apart("the bells pop", pop, "the offer", mine)
				local menu = find("SideButtons")
				for _, other in menu and menu:GetDescendants() or {} do
					if other:IsA("GuiButton") and shownIn(other) then
						apart("the bells pop", pop, other.Name, box(other, true))
					end
				end
				task.delay(0.8, function()
					bells(21350)
					bells(29999)
				end)
			end,
		},
	},
	close = function()
		for key in PRICES do
			Replicated:SetAttribute(Passes.PRICE_PREFIX .. key, nil)
			player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. key, nil)
		end
		player:SetAttribute("TutorialDone", nil)
		h.flag("boostBeside", false)
		h.UI.setCoinBoost(nil)
		side().setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side().find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
