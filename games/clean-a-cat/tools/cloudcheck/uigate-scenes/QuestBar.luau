--!nocheck
-- QuestBar (issue 4760, switch questBar): the Main Quest card is one size at every step and its bar has a part for each
-- of the ten quests. QuestBarFirst and QuestBarClaim first walk all ten, each before and after it is done, and fail when the
-- card's box moves or changes by a pixel, a word is cut, too small or runs into the count, or the bar shows the wrong parts.
-- Then it draws:
--   QuestBarFirst   quest 1 with its own count, 1/2: no part full
--   QuestBarFifth   quest 5: four parts full
--   QuestBarLast    quest 10: nine parts full
--   QuestBarDone    quest 3 done and paying by itself: three parts full and a tick where Go stood
--   QuestBarOld     quest 5 with questBarGreen off (issue 5044): finished yellow, in progress white, as before
--   QuestBarClaim   the same as QuestBarDone with a Claim to tap (mainQuestPays off; dev's state keeps it on)
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local Kit = h.UIShim.require(CLIENT .. "UI.Kit")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"hudQuick",
	"hudPolish",
	"goalCardPanel",
	"hudCompact",
	"textFloorTrue",
	"questTracker",
	"guideQuest",
	"guideGo",
	"guideClaim",
	"goSmall",
	"goalPics",
	"gettingStarted",
	"goalTapAll",
	"goalTouch",
	"goalSnug",
	"hudDeclutter",
	"noDayDots",
	"goalCardFill",
	"questTapClaim",
	"mainQuest",
	"goalPath",
	"questTen",
	"questBar",
	"questBarGreen",
}

local function check(ok, what)
	if not ok then
		error(`questBar: {what}`, 0)
	end
end

local function tracker()
	return player.PlayerGui:FindFirstChild("QuestTracker", true)
end

local function draw(index, count, done)
	h.UI.setGuide(GuideViewRules.line(GuideRules.TEN_BASE + index, count, false, done))
	if h.UI.questPaid() then
		h.UI.payQuest() -- (mainQuestNow, dev's state) the quest before it was paid: let its coins fly, as in play
	end
	h.UIShim.advance(0.6) -- past the part's fade
end

local function boxOf(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return string.format("%.2f,%.2f %.2fx%.2f", at.X, at.Y, size.X, size.Y)
end

-- `now` is the part of the quest in progress, nil when the card's quest is done
local function partsAre(full, now, what, old)
	local bar = tracker():FindFirstChild("StepBar", true)
	check(bar and bar.Parent.Visible, `no bar on {what}`)
	for index = 1, 10 do
		local part = bar:FindFirstChild(`Step{index}`, true)
		check(part, `the bar has no part {index} on {what}`)
		local color = if index <= full
			then (if old then Kit.GOLD else Kit.tick())
			elseif index == now then (if old then Kit.WHITE else Kit.GOLD)
			else Kit.LINE
		check(
			part.BackgroundColor3 == color,
			`part {index} is the wrong color on {what}, {full} are done`
		)
	end
	check(bar:FindFirstChild("Step11", true) == nil, "the bar has more than ten parts")
end

local function walk()
	local boxes = nil
	draw(1, 0, false) -- the first draw lays the card out
	local card = tracker():FindFirstChild("Card")
	local fill = card:FindFirstChild("GoalFill")
	local words = fill:FindFirstChild("Words", true)
	local count = words:FindFirstChild("Count")
	for index, step in GuideRules.TEN do
		for _, done in { false, true } do
			local what = `quest {index}{if done then " done" else ""}`
			draw(index, if done then step.goal else 0, done)
			local now = {
				card = boxOf(card),
				picture = boxOf(fill:FindFirstChild("Tile", true)),
				bar = boxOf(fill:FindFirstChild("StepBar", true)),
			}
			boxes = boxes or now
			for name, box in now do
				check(box == boxes[name], `the {name} moved on {what}: {boxes[name]}, now {box}`)
			end
			partsAre(if done then index else index - 1, if done then nil else index, what)
			local room, drawn = words.AbsoluteSize, words.TextBounds
			check(
				drawn.X <= room.X + 0.5 and drawn.Y <= room.Y + 0.5,
				`"{words.Text}" is cut: {drawn} in {room}`
			)
			-- Studio draws words about 15% wider than the gate: the longest single word still has room
			for word in string.gmatch(words.Text, "%S+") do
				local wide =
					game:GetService("TextService")
						:GetTextSize(word, words.TextSize, words.Font, Vector2.new(10000, 1000)).X
				check(wide * 1.2 <= words.Size.X.Offset + 176, `"{word}" is wider than its row`)
			end
			if count.Visible then
				check(
					count.AbsolutePosition.X + count.TextBounds.X
						<= card.AbsolutePosition.X + card.AbsoluteSize.X - 4,
					`the count of {what} runs off the card`
				)
			end
		end
	end
end

local function open(pays, all)
	h.allButtons(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("mainQuestPays", pays)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setCoins(120)
	h.UI.setGuide(nil)
	if all then
		walk()
	end
end

return {
	scenes = {
		{
			"QuestBarFirst",
			function()
				open(true, true)
				draw(1, 1, false)
				local count =
					tracker():FindFirstChild("GoalFill", true):FindFirstChild("Count", true)
				check(count.Visible and count.Text == "1/2", `quest 1 counts {count.Text}`)
			end,
		},
		{
			"QuestBarFifth",
			function()
				open(true)
				draw(5, 0, false)
			end,
		},
		{
			"QuestBarOld",
			function()
				open(true)
				h.flag("questBarGreen", false)
				draw(5, 0, false)
				-- dev's switch state keeps the switch on, so there the bar stays green
				local pinned = game:GetService("ReplicatedStorage")
					:GetAttribute("UIGatePin_questBarGreen")
				partsAre(4, 5, "quest 5 with questBarGreen off", not pinned)
			end,
		},
		{
			"QuestBarLast",
			function()
				open(true)
				draw(10, 0, false)
			end,
		},
		{
			"QuestBarDone",
			function()
				open(true)
				draw(3, 1, true)
				local fill = tracker():FindFirstChild("GoalFill", true)
				check(fill:FindFirstChild("StepTick", true).Visible, "a done quest has no tick")
				check(
					not fill:FindFirstChild("GoalButton", true).Visible,
					"a done quest has a button"
				)
			end,
		},
		{
			"QuestBarClaim",
			function()
				open(false, true)
				draw(3, 1, true)
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
