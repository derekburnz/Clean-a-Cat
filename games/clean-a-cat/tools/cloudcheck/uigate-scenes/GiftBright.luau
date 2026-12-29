--!nocheck
-- GiftBright (issue 5166, switch giftBright): the Gifts page in the Daily page's look, as a tab beside Daily. Fails when
-- a piece leaves its card, words are cut, a foot says the wrong thing, a second that changes no state builds new pieces,
-- or a tap on Claim does not show Claimed in the same frame.
local h = ...

local KEYS = {
	"windowFit",
	"giftBoard",
	"giftsTomorrow",
	"giftTop",
	"giftBright",
	"claimAll",
	"checkinCard",
	"dailyCards",
	"hudQuick",
	"hudPolish",
	"topIconRow",
	"hudDeclutter",
	"playGifts",
	"windowTabRow",
	"rewardsOne",
	"tabFill",
	"textSizeFit",
	"textFloorTrue",
}

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function ladder()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
end

local function board()
	return game:GetService("Players").LocalPlayer
		:WaitForChild("PlayerGui")
		:FindFirstChild("GiftBoard", true)
end

local function inside(card, piece)
	local a, b = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	local c, d = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	return c.X >= a.X - 1 and c.Y >= a.Y - 1 and d.X <= b.X + 1 and d.Y <= b.Y + 1
end

local function whole(card)
	for _, piece in card:GetDescendants() do
		-- the rays and the grid reach past their box and are cut by it
		local cut = piece.Name == "Ray" or piece.Name == "Row" or piece.Name == "Column"
		if piece:IsA("GuiObject") and piece.Visible and not cut and not inside(card, piece) then
			error(`GiftBright: {card.Name}'s {piece.Name} leaves its card`, 0)
		end
		if piece:IsA("TextLabel") and piece.TextScaled and piece.Text ~= "" then
			if piece.TextBounds.X > piece.AbsoluteSize.X + 1 then
				error(`GiftBright: {card.Name}'s "{piece.Text}" is cut`, 0)
			end
		end
	end
end

local function foot(card)
	local plate = card:FindFirstChild("ClaimPill") or card:FindFirstChild("FootPlate")
	local text = plate:FindFirstChild("Words").Text
	-- the smallest phone's plate has a tick alone
	return if text == "" and card:FindFirstChild("Tick") then "Claimed" else text
end

local function check(want)
	for index, text in want do
		local card = board():FindFirstChild(`Gift{index}`, true)
		assert(card, `GiftBright: gift {index} is missing`)
		whole(card)
		assert(foot(card) == text, `GiftBright: gift {index} says "{foot(card)}", not "{text}"`)
	end
end

local function open(seconds, got, ten)
	h.allButtons(true)
	for _, key in KEYS do
		h.flag(key, true)
	end
	h.flag("playGiftSteps", ten)
	side().setOffered("PlayGifts", true)
	ladder().setShown(true)
	ladder().set(seconds, got)
	h.UI.open("PlayGifts")
	h.UIShim.advance(1.5)
end

local STAYS = {
	"1 min",
	"5 min",
	"10 min",
	"15 min",
	"20 min",
	"25 min",
	"30 min",
	"40 min",
	"50 min",
	"60 min",
}

local function feet(first)
	local out = table.clone(STAYS)
	for index, text in first do
		out[index] = text
	end
	return out
end

return {
	scenes = {
		{
			"GiftBrightWait",
			function()
				open(2000, 7, true)
				local want = {
					"Claimed",
					"Claimed",
					"Claimed",
					"Claimed",
					"Claimed",
					"Claimed",
					"Claimed",
					"6:40",
				}
				check(feet(want))
				local before = #board():GetDescendants()
				local kept = board():FindFirstChild("Gift1", true):FindFirstChild("Pic")
				ladder().set(2001, 7)
				want[8] = "6:39"
				check(feet(want))
				assert(
					kept.Parent ~= nil and #board():GetDescendants() == before,
					"GiftBright: a second that changes no gift builds the cards again"
				)
			end,
		},
		{
			"GiftBrightReady",
			function()
				open(310, 1, true)
				check(feet({ "Claimed", "Claim", "4:50" }))
			end,
		},
		{
			"GiftBrightAll",
			function()
				open(650, 0, true)
				check(feet({ "Claim", "Ready", "Ready", "4:10" }))
			end,
		},
		{
			"GiftBrightTap",
			function()
				open(650, 0, true)
				local card = board():FindFirstChild("Gift1", true)
				h.UIShim.fire(h.UIShim.eventOf(card, "Activated"))
				check(feet({ "Claimed", "Ready", "Ready", "4:10" }))
				-- the server never answered: the gift can be taken again
				h.UIShim.advance(2)
				check(feet({ "Claim", "Ready", "Ready", "4:10" }))
			end,
		},
		{
			"GiftBrightDone",
			function()
				open(3700, 10, true)
				local want = {}
				for index = 1, 10 do
					want[index] = "Claimed"
				end
				check(want)
			end,
		},
		{
			"GiftBrightLast",
			function()
				open(3100, 9, true)
				check({ [9] = "Claimed", [10] = "8:20" })
			end,
		},
		{
			"GiftBrightFive",
			function()
				open(400, 2, false)
				if board():FindFirstChild("Gift6", true) then
					return -- dev's switches hold the ten gift ladder
				end
				check({ "Claimed", "Claimed", "3:20", "20 min", "30 min" })
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		h.UI.closeAll()
		h.UIShim.advance(1.5)
		-- no switch is put back here: the gate does that, and this close runs after other files' scenes too, where turning
		-- textFloorTrue off left the next scene's menu past the screen's edge at the largest text (issue 5194)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
