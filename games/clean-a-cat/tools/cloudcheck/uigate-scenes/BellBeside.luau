--!nocheck
-- BellBeside (issue 3759, switch bellBeside; Derek 2026-12-21: "make the +# bells pop up slightly bigger and move it
-- to be beside the money amount up here"). The Winter Bells "+N" chip shows just left of the coin pill, a quarter
-- bigger, over the busiest top right a player has (every button, the friend chip, the goal card). Each scene fails
-- (a script error, which the gate counts) when the chip is not left of the coin pill with its middle on the pill's
-- height, or overlaps it. bellWait is on in dev's state (it pins dev switches on), so a chip shows BellWaitRules.BEAT
-- (0.6 s) after its gains: the check looks 1 s in, and the picture's two gains come 0.8 s after, so the chip is fresh
-- when the picture is taken.
-- (issue 4705) offerBeside puts the Starter Pack left of the coins on a touch screen and the chip steps past it. BellBeside
-- and BellBesideGoal check the spot right beside the pill, so offerBeside is off in them. BellBesideOffer and
-- BellBesideOfferGoal have the pack there: the chip stands just left of it on the pill's height, or, only where the quick
-- menu leaves no room for that (a Galaxy A06), just under that row and left of the goal card, and over none of them.
-- Players see no chip while bellQuiet is on (scene BellQuiet); this is what shows if that switch goes off.
local h = ...

local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")

local function find(name: string, kind: string)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA(kind) and piece.Visible then
			return piece
		end
	end
	return nil
end

local function bells(n: number)
	local pill = BellViewRules.pill(true, true, n, 350, true, false)
	h.UI.setBells(
		pill,
		{ bells = pill.text, gift = true, rows = BellViewRules.rows({}, n), presents = {} }
	)
end

-- a fresh chip for the picture
local function again()
	task.delay(0.8, function()
		bells(21350)
		bells(29999) -- the second gain: the chip shows its widest likely number
	end)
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
	return up == gui
end

-- a piece's edges with its words': left, top, right, bottom
local function box(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	local b = { at.X, at.Y, at.X + size.X, at.Y + size.Y }
	for _, label in piece:GetDescendants() do
		if label:IsA("TextLabel") and label.Text ~= "" and shownIn(label) then
			local a, s = label.AbsolutePosition, label.AbsoluteSize
			b[1], b[2] = math.min(b[1], a.X), math.min(b[2], a.Y)
			b[3], b[4] = math.max(b[3], a.X + s.X), math.max(b[4], a.Y + s.Y)
		end
	end
	return b
end

local function say(b)
	return string.format("(%.0f %.0f %.0f %.0f)", b[1], b[2], b[3], b[4])
end

-- (offerBeside) the chip against the Starter Pack, the quick menu, the coins and the goal card
local function pastOffer(chip, coins, goal: boolean)
	local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
	-- (starterStack, issue 4747) the pile in place of the pack's button
	local offer = h.UIShim.require(HUD .. "StarterStack").card()
		or h.UIShim.require(HUD .. "SideButtons").find("Starter")
	if offer == nil or not shownIn(offer) or offer.Parent.Name ~= "Offers" then
		error("BellBesideOffer: the Starter Pack is not beside the coins")
	end
	local mine, pack, pill = box(chip), box(offer), box(coins)
	local others = { ["the Starter Pack"] = pack, ["the coin pill"] = pill }
	local menuRight, under = 0, pack[4]
	for _, button in find("SideButtons", "Frame"):GetDescendants() do
		if button:IsA("GuiButton") and shownIn(button) then
			local b = box(button)
			others[button.Name] = b
			menuRight = math.max(menuRight, b[3])
			under = math.max(under, b[4])
		end
	end
	local card = h.UIShim.require(HUD .. "QuestTracker").box()
	if goal then
		if card == nil or not shownIn(card) then
			error("BellBesideOffer: no goal card")
		end
		others["the goal card"] = box(card)
	end
	for name, b in others do
		if mine[1] < b[3] and b[1] < mine[3] and mine[2] < b[4] and b[2] < mine[4] then
			error(`BellBesideOffer: the chip {say(mine)} is over {name} {say(b)}`)
		end
	end
	local middle, pillMiddle = (mine[2] + mine[4]) / 2, (pill[2] + pill[4]) / 2
	if math.abs(middle - pillMiddle) <= 3 then
		if mine[3] > pack[1] or mine[3] < pack[1] - 40 or mine[1] < 0 then
			error(`BellBesideOffer: the chip {say(mine)} is not just left of the pack {say(pack)}`)
		end
		return
	end
	local wide = mine[3] - mine[1]
	if pack[1] - wide > menuRight + 24 then
		error(`BellBesideOffer: the chip {say(mine)} left the pill's row, which has room for it`)
	end
	if mine[2] < under or mine[2] > under + 24 then
		error(
			`BellBesideOffer: the chip {say(mine)} is not just under the row that ends at {under}`
		)
	end
end

local function beside(goal: boolean, offer: boolean)
	h.allButtons(true)
	-- h.flag cannot turn off a switch dev's state pins
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_offerBeside", offer)
	-- (issue 4585) bellQuiet hides the chip this scene checks; h.flag cannot turn off a switch dev's state pins
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_bellQuiet", false)
	for _, name in { "christmasEvent", "hudDeclutter", "bellBeside" } do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	if offer then
		for _, name in
			{
				"hudQuick",
				"topIconRow",
				"boostBeside",
				"starterCard",
				"starterTile",
				"starterStay",
				"phoneMenu",
			}
		do
			h.flag(name, true)
		end
	end
	h.UI.setFriends(2)
	if goal then
		h.flag("guideQuest", true)
		h.flag("goalCardPanel", true)
		local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
		local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	end
	-- counts above the 12,345 that Scenes.close sets in dev's switch state, so the step back down is no gain
	bells(20000)
	bells(20450)
	bells(20900)
	h.UIShim.advance(1)
	local chip = find("BellPop", "Frame")
	local coins = find("Coins", "Frame")
	if chip == nil or coins == nil then
		error(`BellBeside: chip {chip ~= nil}, coin pill {coins ~= nil}`)
	end
	if not chip:GetAttribute("Beside") then
		error("BellBeside: the bells chip is not beside the coin pill")
	end
	if offer and game:GetService("UserInputService").TouchEnabled then
		pastOffer(chip, coins, goal)
		again()
		return
	end
	local right = chip.AbsolutePosition.X + chip.AbsoluteSize.X
	local middle = chip.AbsolutePosition.Y + chip.AbsoluteSize.Y / 2
	local pillMiddle = coins.AbsolutePosition.Y + coins.AbsoluteSize.Y / 2
	if right > coins.AbsolutePosition.X or right < coins.AbsolutePosition.X - 40 then
		error(`BellBeside: chip right end {right}, coin pill left {coins.AbsolutePosition.X}`)
	end
	if math.abs(middle - pillMiddle) > 3 or chip.AbsolutePosition.X < 0 then
		error(
			`BellBeside: chip middle {middle}, coin pill middle {pillMiddle}, left {chip.AbsolutePosition.X}`
		)
	end
	again()
end

return {
	scenes = {
		{
			"BellBeside",
			function()
				beside(false, false)
			end,
		},
		{
			"BellBesideGoal",
			function()
				beside(true, false)
			end,
		},
		{
			"BellBesideOffer",
			function()
				beside(false, true)
			end,
		},
		{
			"BellBesideOfferGoal",
			function()
				beside(true, true)
			end,
		},
	},
}
