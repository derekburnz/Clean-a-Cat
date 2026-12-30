--!nocheck
-- DailyCards (issue 4749, switch dailyCards): the Daily page as seven bright cards in two rows, day 7 two cards wide.
-- Fails when a piece leaves its card, a line of words is cut, the window ends under the screen, day 7 is not about twice as wide, a foot says the wrong
-- thing, or a tap on Claim does not turn today's card to Claimed in the same frame. DailyCardsTabs opens it as a tab
-- of the Rewards window beside Gifts, as the game does.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function on(more)
	for _, key in
		{
			"checkinCard",
			"checkinShow",
			"checkinBest",
			"checkinToday",
			"checkinBig",
			"textSizeFit",
			"bigTextMenus",
			"textFloorTrue",
			"crateTypes",
			"crateKinds",
			"cratePics",
			"trueWords",
			"oddsSoft",
			"dailyRich",
			"dailyCards",
		}
	do
		h.flag(key, true)
	end
	for _, key in more or {} do
		h.flag(key, true)
	end
end

local function left(seconds)
	local at = if seconds then workspace:GetServerTimeNow() + seconds else nil
	game:GetService("Players").LocalPlayer:SetAttribute("CheckinNextAt", at)
end

local function foot(card)
	local plate = card:FindFirstChild("ClaimPill") or card:FindFirstChild("FootPlate")
	return plate:FindFirstChild("Words").Text
end

local function inside(card, piece)
	local a, b = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	local c, d = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	return c.X >= a.X - 1 and c.Y >= a.Y - 1 and d.X <= b.X + 1 and d.Y <= b.Y + 1
end

local function check(want)
	local days = gui():FindFirstChild("Days", true)
	local cards = {}
	for day = 1, 7 do
		local card = days:FindFirstChild(`Day{day}`, true)
		assert(card, `DailyCards: day {day} is missing`)
		cards[day] = card
		for _, piece in card:GetDescendants() do
			-- the rays and the grid reach past their box and are cut by it
			local cut = piece.Name == "Ray" or piece.Name == "Row" or piece.Name == "Column"
			if piece:IsA("GuiObject") and not cut and not inside(card, piece) then
				error(`DailyCards: day {day}'s {piece.Name} leaves its card`, 0)
			end
			if piece:IsA("TextLabel") and piece.TextScaled and piece.Text ~= "" then
				if piece.TextBounds.X > piece.AbsoluteSize.X + 1 then
					error(`DailyCards: day {day}'s "{piece.Text}" is cut`, 0)
				end
				-- Roblox cut day 7's name at its full size where this gate shrinks it first: the full size must fit
				local most = piece:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize
				local wide = game:GetService("TextService")
					:GetTextSize(piece.Text, most, piece.Font, Vector2.new(10000, 1000)).X
				if wide * 1.05 > piece.AbsoluteSize.X then -- drawn a little wider than measured
					error(`DailyCards: day {day}'s "{piece.Text}" fits only once it shrinks`, 0)
				end
			end
		end
		if want[day] and not string.find(foot(card), want[day]) then
			error(`DailyCards: day {day}'s foot says "{foot(card)}", not "{want[day]}"`, 0)
		end
	end
	local share = cards[7].AbsoluteSize.X / cards[1].AbsoluteSize.X
	assert(share > 1.9 and share < 2.2, `DailyCards: day 7 is {share} cards wide`)
	assert(cards[5].AbsolutePosition.Y > cards[4].AbsolutePosition.Y, "DailyCards: one row")
	-- the window itself ends on the screen (it stood 3 px under a 720 px one, which no gate check says)
	local window = days:FindFirstAncestor("Card")
	local bar = game:GetService("GuiService"):GetGuiInset().Y -- positions start under the top bar
	local ends = window.AbsolutePosition.Y + window.AbsoluteSize.Y + bar
	local screen = workspace.CurrentCamera.ViewportSize.Y
	assert(ends <= screen, `DailyCards: the window ends at {ends} on a {screen} px screen`)
	return cards
end

local function daily(ready, taken, seconds, want)
	on()
	left(seconds)
	h.UI.setCheckin(ready, taken, true)
	h.UI.open("Checkin")
	h.UIShim.advance(0.8)
	return check(want)
end

return {
	scenes = {
		{
			"DailyCards",
			function()
				daily(
					2,
					1,
					5 * 3600 + 12 * 60,
					{ "Claimed", "Claim", "5h 12m", "Day 4", [7] = "Day 7" }
				)
			end,
		},
		{
			"DailyCardsClaimed",
			function()
				local cards = daily(3, 2, 86390, { "Claimed", "Claimed", "Claim", "24h 0m" })
				local tap = cards[3]:FindFirstChild("Claim")
				h.UIShim.fire(h.UIShim.eventOf(tap, "Activated"))
				check({ "Claimed", "Claimed", "Claimed", "24h 0m", "Day 5" })
				h.UIShim.advance(1.2)
				assert(
					not h.UI.isOpen("Checkin"),
					"DailyCards: the page stays over the prize's pop-up"
				)
				-- opened again before the server answers: still Claimed
				h.UI.open("Checkin")
				h.UIShim.advance(0.8)
				check({ "Claimed", "Claimed", "Claimed", "24h 0m", "Day 5" })
			end,
		},
		{
			"DailyCardsBoth",
			function()
				-- (dayTwoSure, issue 5297) back the next day with nothing claimed: days 1 and 2 wait, one tap takes both
				local cards = daily(2, 0, 5 * 3600, { "Claim", "Claim", "5h 0m", "Day 4" })
				assert(
					cards[1]:FindFirstChild("Claim") and cards[2]:FindFirstChild("Claim"),
					"DailyCards: a waiting day has no tap"
				)
			end,
		},
		{
			"DailyCardsBothClaimed",
			function()
				local cards = daily(2, 0, 5 * 3600, { "Claim", "Claim" })
				h.UIShim.fire(h.UIShim.eventOf(cards[1]:FindFirstChild("Claim"), "Activated"))
				check({ "Claimed", "Claimed", "5h 0m", "Day 4" })
			end,
		},
		{
			"DailyCardsLastDay",
			function()
				daily(7, 6, 600, { [6] = "Claimed", [7] = "Claim" })
			end,
		},
		{
			"DailyCardsClock",
			function()
				-- the time runs while the page is open, and a server that sends none leaves a plain word
				local cards = daily(nil, 3, 121, { [4] = "3m" })
				h.UIShim.advance(65)
				assert(
					string.find(foot(cards[4]), "1m"),
					`DailyCards: the time stands at {foot(cards[4])}`
				)
				left(nil)
				h.UIShim.advance(1.5)
				assert(not string.find(foot(cards[4]), "%d"), "DailyCards: a time with none known")
			end,
		},
		{
			"DailyCardsTabs",
			function()
				h.allButtons(true)
				on({
					"hudQuick",
					"hudPolish",
					"topIconRow",
					"hudDeclutter",
					"playGifts",
					"passes",
					"windowTabRow",
					"rewardsOne",
					"menuIcons",
					"tabFill",
				})
				side().setOffered("PlayGifts", true)
				left(5 * 3600 + 12 * 60)
				h.UI.setCheckin(5, 4, true)
				h.UI.open("PlayGifts")
				h.UIShim.advance(1.5)
				h.UI.open("Checkin")
				h.UIShim.advance(1.5)
				check({ [4] = "Claimed", [5] = "Claim", [6] = "5h 12m", [7] = "Day 7" })
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		left(nil)
		h.UI.closeAll()
		h.UIShim.advance(1.5)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
