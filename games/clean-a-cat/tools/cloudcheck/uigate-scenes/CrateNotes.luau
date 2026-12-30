--!nocheck
-- CrateNotes (issue 5137, switch crateNotes): a crate that comes is a small side note and never a big pop up. The real
-- CrateNoteController runs; crates come in as the server sends them, as the player's own counts, with the server's words.
-- Each scene fails on a miss, and when a note can be pressed or selected, or lies on a button, the goal card or an offer.
--   CrateNotesOne     a Daily gift's Royal Crate beside the goal card and the Starter Pack
--   CrateNotesStack   three kinds, then one more of the first: each kind is told once, the first counts up
--   CrateNotesMore    coins with the crate: the small card has the words, no pop up
--   CrateNotesPet     a pet and a crate in one claim: the pet's pop up stays big, the crate gets its note
--   CrateNotesWash    a crate during a wash waits, and comes once it is over
--   CrateNotesWindow  a crate claimed in the open Shop is told at once
--   CrateNotesGone    a note goes by itself
--   CrateNotesOff     the switch off: the pop up as before
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Controller = h.UIShim.require(CLIENT .. "Controllers.CrateNoteController")
local CrateNote = h.UIShim.require(CLIENT .. "UI.CrateNote")
local CrateRules = h.UIShim.require(SHARED .. "CrateRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local QuestTracker = h.UIShim.require(CLIENT .. "UI.HUD.QuestTracker")
local StarterAd = h.UIShim.require(CLIENT .. "UI.HUD.StarterAd")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"cosmeticCrates",
	"toastCards",
	"toastMiddle",
	"toastTop",
	"toastNear",
	"rewardPop",
	"rewardBurst",
	"popsWait",
	"hudTidy",
	"questTracker",
	"guideQuest",
	"goalCardPanel",
}

local links = nil

local function check(ok, what)
	if not ok then
		error(`crateNotes: {what}`, 0)
	end
end

local function count(kind, n)
	player:SetAttribute(
		if kind == "cosmetic" then "CosmeticCrates" else CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind,
		n
	)
end

local function start(on)
	h.allButtons(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("crateNotes", on ~= false)
	local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
	local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(1250)
	for _, kind in CrateRules.KINDS do
		count(kind, 0)
	end
	count("cosmetic", 0)
	-- the controller's connections, kept so close can cut them; its remote is not needed here
	local signals = getmetatable(player:GetAttributeChangedSignal("CrateNotes"))
	local connect, event = signals.Connect, Remotes.event
	links = links or {}
	signals.Connect = function(self, handler)
		local link = connect(self, handler)
		table.insert(links, link)
		return link
	end
	rawset(Remotes, "event", function()
		return { OnClientEvent = { Connect = function() end } }
	end)
	local ok, problem = pcall(Controller.Start)
	signals.Connect = connect
	rawset(Remotes, "event", event)
	check(ok, problem)
	h.UIShim.advance(1)
end

local function pop()
	local layer = player.PlayerGui:FindFirstChild("RewardPopLayer")
	return layer and layer:FindFirstChild("RewardPop")
end

local function notes()
	local out = {}
	local layer = player.PlayerGui:FindFirstChild(CrateNote.LAYER)
	for _, piece in if layer then layer:GetDescendants() else {} do
		if piece:IsA("TextLabel") and piece.Name == "Words" and piece.Text ~= "" then
			out[string.gsub(piece.Text, "\n", " ")] = piece
		end
	end
	return out, layer
end

local function shownIn(piece)
	local up = piece
	while up and up ~= player.PlayerGui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function apart(a, b, name)
	local p, s, q, t = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
	local over = p.X < q.X + t.X and q.X < p.X + s.X and p.Y < q.Y + t.Y and q.Y < p.Y + s.Y
	check(not over, `a note is over {name}`)
end

-- No note takes a press or lies on what does.
local function clear(window)
	local _, layer = notes()
	local column = layer.CrateNotes
	for _, piece in layer:GetDescendants() do
		check(not piece:IsA("GuiButton"), "a note can be pressed")
		if piece:IsA("GuiObject") then
			check(not piece.Active and not piece.Selectable, "a note takes a press or the ring")
		end
	end
	local at, size = column.AbsolutePosition, column.AbsoluteSize
	local room, from = layer.AbsoluteSize, layer.AbsolutePosition
	check(
		at.X >= from.X and at.X + size.X <= from.X + room.X and at.Y + size.Y <= from.Y + room.Y,
		"a note leaves the screen"
	)
	if window then
		return
	end
	local card = QuestTracker.box()
	if card then
		apart(column, card, "the goal card")
	end
	for _, piece in StarterAd.boxes() do
		apart(column, piece, "the offer")
	end
	for _, piece in player.PlayerGui:GetDescendants() do
		if piece:IsA("GuiButton") and shownIn(piece) and piece.AbsoluteSize.X < room.X / 2 then
			apart(column, piece, piece.Name)
		end
	end
end

return {
	scenes = {
		{
			"CrateNotesOne",
			function()
				start()
				count("good", 1)
				h.UI.toast("Day 1: Royal Crate!", "info")
				h.UIShim.advance(1.2)
				check(pop() == nil, "a pop up came for a crate")
				check(notes()["+1 Royal Crate"], "no note for the Royal Crate")
				clear()
				count("good", 2) -- up again for the picture
				h.UIShim.advance(0.5)
			end,
		},
		{
			"CrateNotesStack",
			function()
				start()
				count("normal", 2)
				count("good", 1)
				h.UI.toast("Main Quest: +1 Cosmetic Crate!", "info", "CrateCosmetic")
				count("cosmetic", 1)
				h.UIShim.advance(1.2)
				check(pop() == nil, "a pop up came for a crate")
				check(notes()["+2 Bubble Crates"], "no note for the Bubble Crates")
				clear()
				count("normal", 3)
				h.UIShim.advance(0.3)
				check(notes()["+3 Bubble Crates"], "the note did not count up")
				local seen = {}
				for _ = 1, 50 do
					for text in (notes()) do
						seen[text] = true
					end
					h.UIShim.advance(0.2)
				end
				check(seen["+1 Royal Crate"], "the Royal Crate was never told")
				check(seen["+1 Cosmetic Crate"], "the Cosmetic Crate was never told")
				check(next((notes())) == nil, "a note stayed")
				count("normal", 5) -- for the picture
				count("good", 2)
				h.UIShim.advance(0.5)
			end,
		},
		{
			"CrateNotesMore",
			function()
				start()
				count("cosmetic", 1)
				h.UI.toast("Day 6: 500 coins + Cosmetic Crate!", "info")
				h.UIShim.advance(1.2)
				check(pop() == nil, "a pop up came for coins with a crate")
				check(notes()["+1 Cosmetic Crate"], "no note for the Cosmetic Crate")
				local label = player.PlayerGui:FindFirstChild("Toast", true)
				check(label and label.Visible, "the coins are told nowhere")
				clear()
				count("cosmetic", 2) -- up again for the picture
				h.UIShim.advance(0.5)
			end,
		},
		{
			"CrateNotesPet",
			function()
				-- (dayTwoSure, issue 5297) day 1's crate and day 2's Epic pet in one claim: the pet big, the crate's note after
				start()
				h.flag("petCard", true)
				count("good", 1)
				h.UI.toast("Day 2: Epic Dragon pet!", "info", "Dragon")
				h.UIShim.advance(1.2)
				check(pop(), "no big pop up for the pet")
				h.UI.closePop()
				local told = false
				for _ = 1, 40 do
					h.UIShim.advance(0.2)
					told = told or notes()["+1 Royal Crate"] ~= nil
				end
				check(told, "no note for the crate")
				h.UI.toast("Day 2: Epic Dragon pet!", "info", "Dragon") -- up again for the picture
				h.UIShim.advance(1.2)
			end,
		},
		{
			"CrateNotesWash",
			function()
				start()
				h.UI.setWashFocus(true)
				count("gift", 1)
				h.UI.toast("Sherbet left you a crate!", "info", "Sherbet")
				h.UIShim.advance(4)
				check(next((notes())) == nil, "a note came over the wash")
				h.UI.setWashFocus(false)
				h.UIShim.advance(5.2)
				check(next((notes())), "no note after the wash")
				check(pop() == nil, "a pop up came after the wash")
				clear()
				count("gift", 2) -- up again for the picture: the first note may be on its way out by now
				h.UIShim.advance(0.5)
			end,
		},
		{
			"CrateNotesWindow",
			function()
				start()
				h.UI.open("Shop")
				h.UIShim.advance(0.5)
				count("normal", 3)
				h.UI.toast("3 crates are yours! Tap one to open", "info")
				h.UIShim.advance(1.2)
				check(pop() == nil, "a pop up came over the Shop")
				check(notes()["+3 Bubble Crates"], "no note over the Shop")
				clear(true)
				count("normal", 4) -- up again for the picture
				h.UIShim.advance(0.5)
			end,
		},
		{
			"CrateNotesGone",
			function()
				start()
				count("good", 1)
				h.UIShim.advance(5)
				check(next((notes())) == nil, "the note did not go by itself")
			end,
		},
		{
			"CrateNotesOff",
			function()
				start(false)
				if LiveFlags.isOn("crateNotes") then
					return -- dev's sizes hold every switch on
				end
				count("good", 1)
				h.UI.toast("Day 1: Royal Crate!", "info")
				h.UIShim.advance(1.2)
				check(pop(), "the pop up is gone with the switch off")
				check(next((notes())) == nil, "a note came with the switch off")
			end,
		},
	},
	close = function()
		if links == nil then
			return
		end
		for _, link in links do
			link:Disconnect()
		end
		links = nil
		h.UI.setWashFocus(false)
		h.UI.closePop()
		CrateNote.clear()
		for _, kind in CrateRules.KINDS do
			count(kind, nil)
		end
		count("cosmetic", nil)
	end,
}
