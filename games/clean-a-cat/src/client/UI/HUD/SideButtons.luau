--!strict
-- SideButtons: the HUD's row of round buttons that open the game's windows (#232), from Design-Agent's hud.html:
-- top left, just under Roblox's menu buttons, each a 76 px button with a 52 px icon and a caption under it (66 px
-- on a phone held sideways). Settings sits last as a lilac button with the gear.
--
--   SideButtons.build(root, open)   makes the row once; open(windowName) runs when a button is pressed
--   SideButtons.any()               true while the HUD is on and at least one button shows
--   SideButtons.onChanged(fn)       fn() when a switch that shows or hides a button flips
--   SideButtons.find(window)        the button that opens `window`, or nil
--   SideButtons.setNote(window, t)  a small chip under that button's caption (nil hides it)
--   SideButtons.setAside(on)        hides the row while the wash's tick list has its place (HUD/StepList); the
--                                   windows are for between washes. SideButtons.isAside()
--
-- A button shows only while the game HUD (gameHud) and its own window's switch are on, so a switched-off window
-- never has a way in. While any button shows, the starter Menu hides (UI/init). With a gamepad the row is reached
-- with Roblox's UI navigation (the Select button); the buttons are linked left and right in order.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BoostBesideRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoostBesideRules"))
local CoinBoostViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CoinBoostViewRules"))
local HudStagedRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HudStagedRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local OfferBesideRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OfferBesideRules"))
local PawLess = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PawLess"))
local PhoneMenuRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PhoneMenuRules"))
local QuickFitViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("QuickFitViewRules"))
local RewardsOneRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RewardsOneRules"))
local SettingsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SettingsRules"))
local SettledRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SettledRules"))
local StarterViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StarterViewRules"))

local Arrive = require(script.Parent.Parent.Parent:WaitForChild("Effects"):WaitForChild("Arrive"))
local BoostSpot = require(script.Parent:WaitForChild("BoostSpot"))
local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local HudSize = require(script.Parent.Parent:WaitForChild("HudSize"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local MenuIcons = require(script.Parent.Parent:WaitForChild("MenuIcons"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local OfferStack = require(script.Parent:WaitForChild("OfferStack"))
local PictureReady = require(script.Parent:WaitForChild("PictureReady"))
local Rainbow = require(script.Parent.Parent:WaitForChild("Rainbow"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))
local TipLine = require(script.Parent:WaitForChild("TipLine"))

local SideButtons = {}

local HUD_FLAG = "gameHud"
local ARRIVE_FLAG = "buttonArrive"
local TIDY_FLAG = "hudTidy" -- issue 738: a 2 by 2 grid with a More tray, and the starter pack as a side ad
-- Switch hudQuick (issue 2193, Derek 2026-12-08: "just like a quick menu on the left ... smaller buttons on the top of
-- the screen just for claiming things that don't really need to be done often"; plan docs/design/clean-a-cat/features/
-- hud-layout.md, mock assets/clean-a-cat/ui/screens/hud-layout.html): a quick menu of five pictures on the left with
-- no boxes and the word on the picture (Shop, Build, Cats, Helpers, Claim; 2 across, 3 across on a short screen so it
-- stays above the thumbstick), and Quests, Daily and the gear as small dark pills in Roblox's own top bar row at the
-- right (GuiService.TopbarInset). Everything else is reached from a window's picture tabs (UI/WindowTabs): Pets from
-- Cats, Supplies from Shop, CatPass from Quests. No More arrow, no tray, no Map. Off by default; with it off nothing
-- here changes.
local QUICK_FLAG = "hudQuick"
local QUICK_FULL, QUICK_SHORT = 84, 60 -- design px: 60 is 45 real px at the small phone's 0.75, over the 44 px tap
local QUICK_GAP = 8 -- design px between pictures
local QUICK_ROW_GAP = 6 -- design px between rows: the word sits on the picture, so no caption room
local QUICK_ICON = 0.9 -- of the picture's square
local QUICK_CAPTION = 19 -- design px
local QUICK_CAPTION_CLEAR = 8 -- design px between two of the quick menu's words side by side (issue 2485)
-- (switch hudSize, issue 2216) the player's HUD size scales the quick menu's pictures, words and gaps; set in redrawQuick
local hudFactor = 1
local PILL_H = 44 -- real px, as tall as Roblox's own top bar buttons
local PILL_ICON = 32 -- real px
local PILL_TEXT = 17 -- real px
local PILL_PAD = 6 -- real px inside the pill, left of the picture
local PILL_GAP = 8 -- real px between pills, and from the top bar's right end
local PILL_FILL = Color3.fromRGB(18, 18, 21) -- Roblox's own top bar buttons
local PILL_SEE = 0.38
-- Switch hudPolish (issue 2310, Derek's phone test 2026-12-08: "Daily and quests can just be quick symbols. Doesn't
-- have to have text in this annoying black bubble"; "Lots of those little bubbles in the top are sticking out"). With
-- hudQuick on: the top bar pills are bare pictures with no dark fill and no word; every red dot, "!" and picture badge
-- sits inside its button's box; the quick menu's words are as small as the 14 real px floor allows.
local POLISH = table.freeze({
	flag = "hudPolish",
	icon = 40, -- real px: the top bar picture in its 44 px box
	alert = 18, -- real px: the top bar's "!" (dot 12)
	bareAlert = 22, -- design px: the quick menu's "!" (dot 14)
	caption = 15, -- design px: the quick menu's words, raised to 14 real px on small screens
	badge = 22, -- design px: a picture badge inside the button's top left corner
})

-- Switch topIconRow (issue 2532, Derek 2026-12-09: "I also like this small ui style row for things that are not
-- needed often"). With hudQuick on, the top bar buttons are small dark circles with the picture alone, the size and
-- look of Roblox's own top bar buttons, in one even row; Looks and Trophies join Quests, Daily and the gear there, and
-- the Plus "+" (plusPerks) goes last. Each spec's `row` is its place in that row. Off: nothing here changes.
local ROW = table.freeze({
	flag = "topIconRow",
	see = 0.3, -- the circle's see-through, as Roblox's own top bar buttons
	icon = 30, -- real px: the picture in the 44 px circle; its "!" and dot are hudPolish's, inside the circle
})

-- Switch hudDeclutter (issue 2713, Derek on dev 2026-12-10: "ui is very cluttered still and stuff overlapping in top
-- right"): with hudQuick on, a spec marked `declutter` has no button of its own, so each screen has one way in. Looks
-- is a tab of Pets (UI/init) and the Plus "+" goes. Off: nothing here changes.
local DECLUTTER_FLAG = "hudDeclutter"
local DECLUTTER = table.freeze({
	wider = 1.45, -- the quick menu's words against TextService's width (CAPTION_WIDER is 1.2)
	clear = 16, -- design px between two of its words side by side (QUICK_CAPTION_CLEAR is 8)
	gearLast = 100, -- the gear's place in the round row: last, at the top right corner
})

-- Switch boostPrice (issue 4212, Derek 2026-12-23: "make the 5 robux for 2x easier to see the text for and notice
-- not same as all the other menu text"; CoinBoostViewRules.tagged): the coin boost button's price is a price tag,
-- white words on a green pill with an ink rim, where the other menu words are bare outlined text. Still, no motion.
local PRICE = table.freeze({
	fill = Color3.fromHex("1E7A45"), -- Kit.GAIN_STRONG: the deep green of Buy, 5 to 1 under white words
	padX = 7, -- design px each side of the words inside the pill
	padY = 1, -- above and below
	rim = 2, -- the pill's ink rim
	outline = 2, -- the words' own outline on the pill (3 off it)
})

-- (boostPrice) The pill's own pieces on `caption`, built the first time it is dressed.
local function tagPieces(caption: TextLabel): (UIStroke, UIPadding)
	local rim = caption:FindFirstChild("TagRim") :: UIStroke?
	local pad = caption:FindFirstChild("TagPad") :: UIPadding?
	if rim ~= nil and pad ~= nil then
		return rim, pad
	end
	local round = Instance.new("UICorner")
	round.Name = "TagRound"
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = caption
	local newPad = Instance.new("UIPadding")
	newPad.Name = "TagPad"
	newPad.Parent = caption
	local newRim = Instance.new("UIStroke")
	newRim.Name = "TagRim"
	newRim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	newRim.Color = Kit.INK
	newRim.Thickness = PRICE.rim
	newRim.Parent = caption
	return newRim, newPad
end

-- (boostPrice) Dresses `caption` as a price tag, or back as a bare word.
local function priceTag(caption: TextLabel, on: boolean)
	if not on and caption:FindFirstChild("TagRim") == nil then
		return -- never dressed: nothing to undo, and nothing built with the switch off
	end
	local rim, pad = tagPieces(caption)
	local side = UDim.new(0, if on then PRICE.padX else 0)
	local ends = UDim.new(0, if on then PRICE.padY else 0)
	pad.PaddingLeft, pad.PaddingRight = side, side
	pad.PaddingTop, pad.PaddingBottom = ends, ends
	rim.Enabled = on
	caption.BackgroundColor3 = PRICE.fill
	caption.BackgroundTransparency = if on then 0 else 1
	for _, child in caption:GetChildren() do
		if child:IsA("UIStroke") and child.Name ~= "TagRim" then
			(child :: UIStroke).Thickness = if on then PRICE.outline else 3 -- Kit.outlined's own
		end
	end
end

type Spec = {
	window: string,
	flag: string,
	icon: string,
	caption: string,
	top: Color3,
	bottom: Color3,
	attribute: string?, -- also waits for this Player attribute to be set and not false (QuestsOpen, StarterEndsAt)
	also: string?, -- a second switch it needs (the starter pack gives passes, so it needs passes too)
	anyOf: { string }?, -- also waits for at least one of these Player attributes to be set (a helper hired)
	anyFlag: { string }?, -- also needs at least one of these switches on (what the window lists), else it opens empty
	noneFlag: string?, -- hidden while this switch is on (its window moved elsewhere)
	tidy: string?, -- with hudTidy on: "main" (the 2 by 2 grid), "more" (the More tray) or "ad" (HUD/StarterAd)
	tidyOrder: number?, -- its place in the grid or the tray
	quick: string?, -- with hudQuick on: "left" (the quick menu), "top" (a top bar pill) or "ad"; nil: from a window's tabs
	quickOrder: number?, -- its place in the quick menu or the pills
	quickFlag: string?, -- (passButton) with hudQuick on, it shows in its quick place only while this switch is on
	quickCaption: string?, -- its word there ("" for none), when not caption
	quickWord: { flag: string, caption: string }?, -- (petsLeft) with that switch on, its word there instead
	quickIcon: string?, -- its picture there, when not icon
	quickSwap: { flag: string, icon: string }?, -- with that switch on, its picture there instead (catsBook)
	quickOnly: boolean?, -- shows only with hudQuick on (Claim)
	offered: boolean?, -- also waits for SideButtons.setOffered(window, true) (Claim: the play gifts' clock has come)
	row: number?, -- (topIconRow) its place in the top bar's round icon row; with that switch on it goes there
	rowFlag: string?, -- (petsIcon) a further switch the row place needs
	leftFlag: string?, -- (petsLeft) with that switch on it stands in the quick menu at quickOrder, not in the row
	declutter: boolean?, -- (hudDeclutter) no button of its own with that switch on: a tab of another window, or gone
	-- (rewardsOne, issue 3529) further places a switch moves a button to, with hudQuick on:
	leftOrder: number?, -- its place in the quick menu with leftFlag on, when not quickOrder (Quests at Claim's place)
	rowAt: { flag: string, row: number }?, -- with that switch on, this place in the round row (Rewards at Quests')
	iconAt: { flag: string, icon: string }?, -- with that switch on, this picture, over menuIcons' (the present)
	tabOf: { flag: string, window: string }?, -- with that switch on, no button: a tab of that window, whose button
	-- find() gives for it (Claim's play gifts in the Rewards window)
}

-- In order, left to right. Tools and Build join when their windows exist.
SideButtons.BUTTONS = {
	{
		window = "CatIndex",
		quick = "left",
		quickOrder = 3,
		quickCaption = "Cats",
		-- (petsLeft, issue 3290; Derek 2026-12-16: "switch cats to be index for that section") with Pets a button of
		-- its own beside it, this button is the cats' index alone, and says so
		quickWord = { flag = "petsLeft", caption = "Index" },
		quickIcon = "Pets",
		-- (catsBook, issue 2349; Derek 2026-12-08: the Cats button gets a symbol) the index book, so the button reads
		-- as the cats' book from the picture alone
		quickSwap = { flag = "catsBook", icon = "Index" },
		tidy = "more",
		tidyOrder = 4,
		flag = "catIndexWindow",
		icon = "Index",
		caption = "Index",
		top = Color3.fromHex("C9F5E5"),
		bottom = Color3.fromHex("A8E6CF"),
	},
	{
		window = "Pets",
		-- (petsIcon, issue 2577; Derek 2026-12-09: "have pets / decoration be there own ui icon") a round icon of its
		-- own in the top row, before Looks, instead of a tab of the Cats window
		row = 3.5,
		rowFlag = "petsIcon",
		-- (petsLeft, issue 3290; Derek 2026-12-16: "move the pets menu to be one of the 5 buttons making it 6 on the
		-- left side") a button of the quick menu after Helpers, before Claim, in place of its round icon
		leftFlag = "petsLeft",
		quickOrder = 4.5,
		tidy = "more",
		tidyOrder = 3,
		flag = "petsWindow",
		icon = "Pets",
		caption = "Pets",
		top = Color3.fromHex("FFE3EE"),
		bottom = Color3.fromHex("FFC4D8"),
	},
	{
		-- once a helper is hired: their levels, modes and names (issue 526 item 3)
		window = "Helpers",
		quick = "left",
		quickOrder = 4,
		tidy = "main",
		tidyOrder = 3,
		flag = "helpersWindow",
		also = "workers",
		-- HelperViewRules.LEVEL_PREFIX .. id, or with menuOnly MenuRules.OPEN_ATTRIBUTE: the coins for the first hire
		anyOf = { "WorkerLevel_Jo", "WorkerLevel_Sam", "WorkerLevel_Lou", "HelpersOpen" },
		icon = "Helpers",
		caption = "Helpers",
		top = Color3.fromHex("FFE4CC"),
		bottom = Color3.fromHex("FFC79E"),
	},
	{
		-- builds and upgrades in one window (issue 751): in the tidy grid only, so the old row never grows
		window = "Build",
		quick = "left",
		quickOrder = 2,
		flag = "buildWindow",
		also = TIDY_FLAG,
		-- issue 1235: with the Builds and Tools boards both off the window has no rows, so no button
		anyFlag = { "builds", "toolsBoard" },
		tidy = "main",
		tidyOrder = 2,
		icon = "Build",
		caption = "Build",
		top = Color3.fromHex("D7F0FF"),
		bottom = Color3.fromHex("A9DDFF"),
	},
	{
		window = "Checkin",
		quick = "top",
		quickOrder = 2,
		row = 3,
		quickCaption = "Daily",
		quickIcon = "Calendar",
		-- (rewardsOne, issue 3529) the Rewards button: a present at Quests' old place, leading Play gifts
		rowAt = { flag = RewardsOneRules.FLAG, row = RewardsOneRules.ROW },
		iconAt = { flag = RewardsOneRules.FLAG, icon = RewardsOneRules.ICON },
		tidy = "more",
		tidyOrder = 2,
		flag = "checkinCard",
		icon = "Gift",
		caption = "Gifts",
		top = Color3.fromHex("FFF1C2"),
		bottom = Color3.fromHex("FFD97A"),
	},
	{
		window = "Quests",
		quick = "top",
		quickOrder = 1,
		row = 2,
		tidy = "more",
		tidyOrder = 1,
		flag = "quests",
		attribute = "QuestsOpen", -- QuestViewRules.OPEN_ATTRIBUTE: QuestService sets it at 6:00 of play
		-- (rewardsOne, issue 3529; Derek 2026-12-17: "the quests should be in the time reward slot") the quick menu at
		-- Claim's old place, out of the round row
		leftFlag = RewardsOneRules.FLAG,
		leftOrder = RewardsOneRules.QUESTS_ORDER,
		icon = "Quests",
		caption = "Quests",
		top = Color3.fromHex("D6F0FF"),
		bottom = Color3.fromHex("A9DCFB"),
	},
	{
		-- (cosmeticsMenu, issue 2195) the Looks window: every pet outfit and spa look, owned or locked. A slot of its
		-- own in the HUD layout of issue 2193 replaces the tray place.
		window = "Cosmetics",
		row = 4,
		declutter = true, -- (hudDeclutter) a tab of Pets instead (UI/init)
		tidy = "more",
		tidyOrder = 8,
		flag = "cosmeticsMenu",
		also = TIDY_FLAG, -- in the tidy tray only, so the old row never grows
		anyFlag = { "passWear" }, -- the outfits and looks owned come from the wear path
		icon = "Bow",
		caption = "Looks",
		top = Color3.fromHex("FFE3EE"),
		bottom = Color3.fromHex("FFC4D8"),
	},
	{
		-- (catPass, issue 1883) the CatPass: its "!" shows while a level's reward waits (CatPassController)
		window = "CatPass",
		tidy = "more",
		tidyOrder = 7,
		flag = "catPass",
		attribute = "CatPassSeason", -- CatPassController sets it while a season runs
		-- (passButton, issue 2565; Derek 2026-12-09: "Make the pass its own little bubble and symbol. Don't put it
		-- inside the quest menu") with hudQuick on, a top bar button of its own with the ticket picture
		quick = "top",
		quickOrder = 2.5, -- after Quests: quick pills Quests 1, Daily 2; topIconRow row Quests 2, Daily 3
		quickFlag = "passButton",
		quickIcon = "CatPassTicket",
		quickCaption = "Pass",
		icon = "Paw",
		caption = "CatPass",
		top = Color3.fromHex("E4F7D8"),
		bottom = Color3.fromHex("BDE8A2"),
	},
	{
		-- (achievements, issue 2184) the Trophies card: tiered achievements, from an hour of play; its "!" shows while a
		-- tier waits (AchievementController)
		window = "Achievements",
		row = 5,
		tidy = "more",
		tidyOrder = 8,
		flag = "achievements",
		attribute = "AchievementsOpen", -- AchievementRules.OPEN_ATTRIBUTE: AchievementService sets it at 1:00:00 of play
		noneFlag = "questPassAwards", -- (issue 2215) the trophies live in Quests > Awards instead
		icon = "Crown",
		caption = "Trophies",
		top = Color3.fromHex("FFF1C2"),
		bottom = Color3.fromHex("FFD97A"),
	},
	{
		-- (townMap, issue 2047) the town map card: one tap travel round the ring; first in the More tray, and only once
		-- the first session's tutorial has ended (OutdoorWalkRules.ATTRIBUTE), so the first minute is unchanged
		window = "TownMap",
		tidy = "more",
		tidyOrder = 0,
		flag = "townMap",
		also = "townRing",
		attribute = "TutorialDone",
		icon = "TownMap",
		caption = "Map",
		top = Color3.fromHex("D7F5E4"),
		bottom = Color3.fromHex("A8E6C4"),
	},
	{
		-- (profile, issue 2192) the Profile card: the player's own face, All time and This week stats as picture tiles.
		-- Last in the More tray; a HUD layout rework moves it by tidy and tidyOrder alone.
		window = "Profile",
		tidy = "more",
		tidyOrder = 8,
		flag = "profile",
		icon = "Profile",
		caption = "Profile",
		top = Color3.fromHex("FFF1C2"),
		bottom = Color3.fromHex("FFD97A"),
	},
	{
		window = "Shop",
		quick = "left",
		quickOrder = 1,
		tidy = "main",
		tidyOrder = 1,
		flag = "passes",
		icon = "Shop",
		caption = "Shop",
		top = Color3.fromHex("FFE9A8"),
		bottom = Color3.fromHex("FFC94D"),
	},
	{
		-- (spaSupplies, issue 1616) the spa supplies: the uses held, Use and Buy
		window = "Supplies",
		tidy = "more",
		tidyOrder = 6,
		flag = "spaSupplies",
		icon = "SupplyShampoo",
		caption = "Supplies",
		top = Color3.fromHex("FFE3EE"),
		bottom = Color3.fromHex("FFC4D8"),
	},
	{
		window = "Settings",
		quick = "top",
		quickOrder = 3,
		row = 1,
		quickCaption = "",
		tidy = "more",
		tidyOrder = 5,
		flag = "settingsCard",
		icon = "Settings",
		caption = "Settings",
		top = Color3.fromHex("ECE2FB"),
		bottom = Color3.fromHex("D9C7F5"),
	},
	{
		-- (hudQuick) Claim: the play gifts card, with the free cat as its second tab (UI/WindowTabs); in its place in
		-- the quick menu the round present under the buttons does not show (UI/PlayGiftLadder)
		window = "PlayGifts",
		quickOnly = true,
		offered = true,
		tabOf = { flag = RewardsOneRules.FLAG, window = RewardsOneRules.LEAD }, -- (rewardsOne) a Rewards tab
		quick = "left",
		quickOrder = 5,
		flag = "playGifts",
		icon = "Gift",
		caption = "Claim",
		top = Color3.fromHex("FFF1C2"),
		bottom = Color3.fromHex("FFD97A"),
	},
	{
		-- (plusPerks, issue 2531) the small round "+" that opens the Roblox Plus perks card (UI/PlusCard), last in the
		-- top bar; never opens anything by itself
		window = "Plus",
		quickOnly = true,
		declutter = true, -- (hudDeclutter) Derek 2026-12-10: "the plus honestly is not needed so remove that"
		quick = "top",
		quickOrder = 9,
		row = 9,
		quickCaption = "",
		flag = "plusPerks",
		icon = "PlusMark",
		caption = "",
		top = Color3.fromHex("FFF1C2"),
		bottom = Color3.fromHex("FFD97A"),
	},
	{
		-- (inviteTop, issue 3290; Derek 2026-12-16: "move invite friends into the top bar") the invite as a round icon
		-- of its own in the top row, first in it so the gear keeps the corner: a two person outline (Icons "Invite").
		-- HUD/InviteTop offers it under the invite chip's own rules (FriendViewRules.invites) and its tap opens
		-- Roblox's invite window (onTap), never a window of ours. No place outside the round row: there the chip
		-- beside the coins stays the invite.
		window = "Invite", -- FriendViewRules.TOP_WINDOW
		quickOnly = true,
		offered = true,
		row = 0.9,
		quickCaption = "",
		flag = "inviteTop", -- FriendViewRules.TOP_FLAG
		also = "inviteChip", -- FriendViewRules.INVITE_FLAG
		icon = "Invite", -- FriendViewRules.TOP_ICON
		caption = "Invite",
		top = Color3.fromHex("D6F0FF"),
		bottom = Color3.fromHex("A9DCFB"),
	},
	{
		-- (coinBoostButton, issue 2358) the next coin pass not owned, its picture with the price under it, last in the
		-- quick menu; CoinBoostController offers it (setOffered) once the tutorial and the first 3 minutes are over and
		-- sets its picture and price (setLook). A tap opens the Shop on that pass (onTap), never a prompt.
		window = "CoinBoost",
		quickOnly = true,
		offered = true,
		quick = "left",
		quickOrder = 6,
		flag = "coinBoostButton",
		also = "passes",
		icon = "ShopCoins2x",
		caption = "",
		top = Color3.fromHex("FFE9A8"),
		bottom = Color3.fromHex("FFC94D"),
	},
	{
		-- last in the row, so it never crowds the first minutes (starterpack.html "hud")
		window = "Starter",
		quick = "ad",
		tidy = "ad",
		flag = "starterPack",
		also = "passes",
		attribute = "StarterEndsAt", -- StarterRules.ENDS_ATTRIBUTE: set only while the pack is offered
		icon = "Gift",
		caption = "Starter",
		top = Color3.fromHex("FFE98F"),
		bottom = Color3.fromHex("FFC94D"),
	},
} :: { Spec }

local SIZE_FULL, SIZE_SHORT = 76, 66 -- design px
local ICON = 52 -- design px: model icons are never drawn under 48
local GAP = 16
local CAPTION_ROOM = 22 -- design px under the buttons for their captions
-- design px between the More tray's short tiles: at 16 "Settings" and "Supplies", each wider than its 66 px tile,
-- stood 1 px apart with their outlines, and on a phone one caption cut into the other (Sync-Agent, dev 3bdf1688)
local TRAY_GAP_SHORT = 26
-- The tray's tiles also stand far enough apart for their captions, measured: at 26 "Settings" and "Supplies" were
-- about 4 px apart on a phone and read as one word (Sync-Agent, dev 1854bf1f at 667 x 375). The widest caption
-- showing, with the room a phone's font takes over TextService's width, plus CAPTION_CLEAR between two of them.
local CAPTION_TEXT = 19 -- design px
local HOLES_FLAG = "inkHoles"
local HOLE_EDGE = 5 -- design px: the backing word's outline, thick enough to close every letter's hole
local CAPTION_WIDER = 1.2
local CAPTION_CLEAR = 16 -- design px between two captions side by side
local NOTE_ROOM = 46 -- and with a note chip under a caption
local EDGE = Vector2.new(16, 14) -- real px from the root's top left (the root starts under Roblox's top bar)
local TRAY_PAD = 10 -- design px inside the More tray's panel
local MORE_TOP, MORE_BOTTOM = Color3.fromHex("ECE2FB"), Color3.fromHex("D9C7F5")
-- Switch moreArrow (issue 1593, Derek 2026-12-03: "make it an arrow or something obvious to expand menu and add an red
-- exclamation mark until the first time they open it"): More becomes a smaller round button with a big arrow at the
-- top right corner of the grid, pointing out while the tray is closed and back while open. A red "!" sits on it until
-- the player opens the tray once (saved: BubbleRules' "moreTray" mark), and again whenever a tray button has
-- something waiting (its own red "!" or note).
local ARROW_FLAG = "moreArrow"
-- Switch settingsMain (issue 1754, Derek 2026-12-04: "maybe move settings to be in the bottom right in the blank area as
-- one of the 4 icons"): Settings leaves the More tray for the grid's fourth place, under Build.
local SETTINGS_MAIN_FLAG = "settingsMain"
local SETTINGS_MAIN_ORDER = 4
local ARROW_SCALE = 0.62 -- of a grid button's side: 47 design px on a phone, 33 real px at 0.7, in a 44 px tap
-- plain ">" and "<" in the game's font: every phone draws them, where "▶" can come out as a box or a coloured emoji
-- (Review-QA on 1630)
local ARROW_OUT, ARROW_BACK = ">", "<"
local firstMore = false -- the first-time "!" (SideButtons.setMoreFirst)
local openedListeners: { () -> () } = {}

-- The More button (switch hudTidy): it opens the tray with the "more" buttons.
local MORE_SPEC: Spec = {
	window = "More",
	flag = HUD_FLAG,
	icon = "",
	caption = "More",
	top = MORE_TOP,
	bottom = MORE_BOTTOM,
}

type Button = {
	spec: Spec,
	button: TextButton,
	iconBox: Frame,
	note: TextLabel,
	alert: TextLabel,
	caption: TextLabel,
	fill: TextLabel,
	dot: Frame, -- (hudQuick) a small red dot standing in for the note chip on a picture or a pill
	drawn: string, -- the picture drawn in iconBox's Pic now
}

local row: Frame? = nil
local rowScale: UIScale? = nil
local captionRoom: UIPadding? = nil
local lines: { Frame } = {} -- the row's two lines: with hudTidy the grid's top and bottom, else all in the first
local tray: Frame? = nil -- the More tray's panel
local trayGrid: UIGridLayout? = nil -- its grid: as many to a line as fit left of the coins
local COIN_ROOM = 240 -- design px kept clear at the right for the coin pill and the friends chip
local COIN_TILE = { window = "CoinBoost", order = 1.5 } -- (coinOfferTile) after Shop (1), before Upgrade (2)
local THUMB_COIN_GAP = 24 -- (thumbClear) design px more between a one line quick menu and the coin pill's picture
local trayScale: UIScale? = nil
local more: Button? = nil
local moreDot: Frame? = nil
local ALERT_RED = Color3.fromHex("E83A3A") -- the "!" badge (crateMenu), the launch sale's red
local trayOpen = false
local buttons: { Button } = {}
local pills: Frame? = nil -- (hudQuick) the top bar pills' holder, in its own ScreenGui over the top bar
local aside = false
local calm = false -- (firstCalm, issue 2005) before the first wash only SettledRules.CALM_KEEPS show
-- Motion-FX's arrive motion (issue 528) for a button that unlocks while the player is here: buttons already there
-- when the row first shows arrive quietly; a later one plays once, as soon as the row is on screen.
local seen: { [string]: boolean } = {}
local settled = false
local pending: { [string]: TextButton } = {}
local starterAd: any = nil -- HUD/StarterAd, set by SideButtons.useAd
local changedListeners: { () -> () } = {} -- SideButtons.onChanged's listeners (starterTile calls them too)

local covers: { [Frame]: () -> () } = {} -- (hudReady) what draws each button's stand-in again

-- The button's picture, in its own frame inside the icon box so a mode can swap it (hudQuick's Cats and Daily).
local function drawIcon(box: Frame, icon: string)
	local old = box:FindFirstChild("Pic")
	if old then
		old:Destroy()
	end
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(1, 1)
	pic.Parent = box
	-- (hudReady) never an empty button, however late the picture
	covers[box] = Icons.drawCovered(icon, pic, PictureReady.late)
end

-- (hudReady, issue 3872; Derek 2026-12-22: "my ui buttons was empty and is slowly loading in... this should never
-- happen") the menu, the top row and the offers all wait until the HUD's pictures are in, then show together.
local function picturesHeld(): boolean
	return PictureReady.held()
end

local function tidy(): boolean
	return LiveFlags.isOn(TIDY_FLAG)
end

local function quickOn(): boolean
	return LiveFlags.isOn(QUICK_FLAG)
end

local offered: { [string]: boolean } = {}
-- (rewardsOne) the red "!" each window was last given (SideButtons.setAlert), buttons or not
local ownAlert: { [string]: boolean } = {}

local function rewardsOn(): boolean
	return quickOn() and LiveFlags.isOn(RewardsOneRules.FLAG)
end

local function anyTab(_window: string): boolean
	return true -- a tab's own "!" is only set while it may show (UI/init)
end

-- The red "!" button `window` shows: its own, and for the Rewards button with rewardsOne on, any of its tabs'.
local function alertLit(window: string): boolean
	if ownAlert[window] == true then
		return true
	end
	return window == RewardsOneRules.LEAD and rewardsOn() and RewardsOneRules.lit(ownAlert, anyTab)
end
-- (coinBoostButton) window -> what a tap does in place of opening that window (SideButtons.onTap)
local tapped: { [string]: () -> () } = {}

-- (starterTile, issue 3207) on a short screen the Starter Pack offer is the last button of the quick menu, in place
-- of the floating ad near the top middle (HUD/StarterAd.tiled).
local function starterTiled(): boolean
	return starterAd ~= nil and starterAd.tiled() == true
end

-- (phoneMenu, issue 3834) on a phone the 2x money and Starter Pack buttons are offer tiles (HUD/OfferStack), and
-- the quick menu's lines share one gap (PhoneMenuRules)
local function phoneMenuOn(): boolean
	local _, short = Kit.screenScale()
	return short and LiveFlags.isOn(PhoneMenuRules.FLAG)
end

-- (offerBeside) sets the quick menu's gaps again, as redrawQuick last drew it; `rested` once the words have their last size
local refit: ((rested: boolean) -> ())? = nil
local restedWide: { [TextLabel]: number } = {} -- real px: each name's drawn width then

-- (offerBeside, issue 4579) the Starter Pack button stands left of the 2x money button, on a tablet too
local function besideOffers(): boolean
	local _, short = Kit.screenScale()
	return OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled)
end

local function phoneOffer(window: string): boolean
	if window == "Starter" and besideOffers() then
		return starterTiled()
	end
	return PhoneMenuRules.offer(phoneMenuOn(), true, window, starterTiled())
end

-- (hudStaged, issue 3838) the first session's staged arrival of the buttons, after firstCalm lets the HUD go
local stage = HudStagedRules.new()
-- (joinFast, issue 3997) whether the first-wash mark read false at any time in this session: only then is the HUD
-- let go by play. A returning player's mark goes from not set (the save still loading) straight to true.
local unwashedSeen = false

-- (hudStaged) the Starter Pack's ad waits with the offers
local function offersHeld(): boolean
	return HudStagedRules.held(stage, "Starter")
end

-- With `unstaged` true, whether the button would show without hudStaged's hold (the reveal's order).
local function shown(spec: Spec, unstaged: boolean?): boolean
	if calm and not SettledRules.calmKeeps(spec.window) then
		return false -- (firstCalm) held back until the first cat is washed
	end
	if
		not unstaged
		and not SettledRules.calmKeeps(spec.window)
		and HudStagedRules.held(stage, spec.window)
	then
		return false -- (hudStaged) not arrived yet
	end
	local attribute = spec.attribute
	if attribute then
		local value = Players.LocalPlayer:GetAttribute(attribute)
		if value == nil or value == false then
			return false
		end
	end
	local also = spec.also
	if also and not LiveFlags.isOn(also) then
		return false
	end
	if spec.offered and not offered[spec.window] then
		return false
	end
	local anyFlag = spec.anyFlag
	if anyFlag then
		local found = false
		for _, name in anyFlag do
			found = found or LiveFlags.isOn(name)
		end
		if not found then
			return false
		end
	end
	local anyOf = spec.anyOf
	if anyOf then
		local found = false
		for _, name in anyOf do
			found = found or Players.LocalPlayer:GetAttribute(name) ~= nil
		end
		if not found then
			return false
		end
	end
	local noneFlag = spec.noneFlag
	if noneFlag and LiveFlags.isOn(noneFlag) then
		return false
	end
	return LiveFlags.isOn(HUD_FLAG) and LiveFlags.isOn(spec.flag)
end

-- Where a button goes now: "row" (the old single row), "main", "more" or "ad".
local function place(spec: Spec): string
	if quickOn() then
		if spec.declutter and LiveFlags.isOn(DECLUTTER_FLAG) then
			return "none" -- (hudDeclutter) reached from another window's tab, or gone
		end
		local tabOf = spec.tabOf
		if tabOf and LiveFlags.isOn(tabOf.flag) then
			return "none" -- (rewardsOne) a tab of another window
		end
		local leftFlag = spec.leftFlag
		if leftFlag and LiveFlags.isOn(leftFlag) then
			return "left" -- (petsLeft) the quick menu, not the round row
		end
		local rowFlag = spec.rowFlag
		if
			spec.row ~= nil
			and LiveFlags.isOn(ROW.flag)
			and (rowFlag == nil or LiveFlags.isOn(rowFlag))
		then
			return "top" -- (topIconRow) the round icon row
		end
		if BoostBesideRules.moves(LiveFlags.isOn(BoostBesideRules.FLAG), spec.window) then
			return "coins" -- (boostBeside) just left of the coin pill (HUD/BoostSpot)
		end
		if phoneOffer(spec.window) then
			return "offer" -- (phoneMenu) an offer tile on the right under the goal card (HUD/OfferStack)
		end
		if spec.window == "Starter" and starterTiled() then
			return "left" -- (starterTile) the quick menu's last button
		end
		return spec.quick or "none"
	end
	if spec.quickOnly then
		return "none"
	end
	if not tidy() then
		return "row"
	end
	if spec.window == "Settings" and LiveFlags.isOn(SETTINGS_MAIN_FLAG) then
		return "main"
	end
	if calm and SettledRules.calmKeeps(spec.window) then
		return "main" -- (firstCalm) the one button left stands by itself: no More button for it
	end
	return spec.tidy or "main"
end

local function anyMore(): boolean
	for _, spec in SideButtons.BUTTONS do
		if place(spec) == "more" and shown(spec) then
			return true
		end
	end
	return false
end

function SideButtons.any(): boolean
	for _, spec in SideButtons.BUTTONS do
		local at = place(spec)
		if (at == "row" or at == "main" or at == "left" or at == "top") and shown(spec) then
			return true
		end
	end
	return tidy() and anyMore()
end

function SideButtons.find(window: string): TextButton?
	if window == "Starter" and starterAd and starterAd.isOn() and not starterTiled() then
		return starterAd.button()
	end
	for _, entry in buttons do
		local spec = entry.spec
		if spec.window == window then
			local tabOf = spec.tabOf
			if tabOf and quickOn() and LiveFlags.isOn(tabOf.flag) then
				return SideButtons.find(tabOf.window) -- (rewardsOne) the button of the window it is a tab of
			end
			return entry.button
		end
	end
	return nil
end

function SideButtons.onChanged(fn: () -> ())
	table.insert(changedListeners, fn)
	local names = {
		StarterViewRules.TILE_FLAG, -- (starterTile) a flip moves the offer between the ad and the quick menu
		BoostBesideRules.FLAG, -- (boostBeside) a flip moves the coin boost button to or from the coin pill
		OfferBesideRules.FLAG, -- (offerBeside) a flip moves the Starter Pack to or from the 2x money's left
		PhoneMenuRules.FLAG, -- (phoneMenu) a flip moves the offers between the quick menu and the right side
		HUD_FLAG,
		TIDY_FLAG,
		ARROW_FLAG,
		SETTINGS_MAIN_FLAG,
		QUICK_FLAG,
		POLISH.flag,
		ROW.flag,
		CoinBoostViewRules.PRICE_FLAG, -- (boostPrice) a flip dresses the coin boost button's price
		CoinBoostViewRules.BELOW_FLAG, -- (boostPriceBelow) and moves it under the picture
		CoinBoostViewRules.CLOSE_FLAG, -- (offerSmall) and up close under the "x2"
		CoinBoostViewRules.RAINBOW_FLAG, -- (starterStack) its word and price in rainbow colours, with no pill
		MenuIcons.FLAG,
		MenuIcons.NAME_FLAG,
		DECLUTTER_FLAG,
		"padOrder",
	}
	for _, spec in SideButtons.BUTTONS do
		table.insert(names, spec.flag)
		local swap = spec.quickSwap
		if swap and not table.find(names, swap.flag) then
			table.insert(names, swap.flag)
		end
		local also = spec.also
		if also and not table.find(names, also) then
			table.insert(names, also)
		end
		local noneFlag = spec.noneFlag
		if noneFlag and not table.find(names, noneFlag) then
			table.insert(names, noneFlag)
		end
		local anyFlag: { string } = spec.anyFlag or {}
		for _, name in anyFlag do
			if not table.find(names, name) then
				table.insert(names, name)
			end
		end
		local quickFlag = spec.quickFlag
		if quickFlag and not table.find(names, quickFlag) then
			table.insert(names, quickFlag)
		end
		local rowFlag = spec.rowFlag
		if rowFlag and not table.find(names, rowFlag) then
			table.insert(names, rowFlag)
		end
		local leftFlag = spec.leftFlag
		if leftFlag and not table.find(names, leftFlag) then
			table.insert(names, leftFlag)
		end
		local reword = spec.quickWord
		if reword and not table.find(names, reword.flag) then
			table.insert(names, reword.flag)
		end
		for _, moved in { spec.rowAt, spec.iconAt, spec.tabOf } :: { { flag: string }? } do
			if moved and not table.find(names, moved.flag) then
				table.insert(names, moved.flag)
			end
		end
	end
	for _, name in names do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name):Connect(fn)
	end
	for _, spec in SideButtons.BUTTONS do
		local attribute = spec.attribute
		if attribute then
			Players.LocalPlayer:GetAttributeChangedSignal(attribute):Connect(fn)
		end
		local anyOf: { string } = spec.anyOf or {}
		for _, name in anyOf do
			Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(fn)
		end
	end
end

local function order(entry: Button): number
	if entry.spec.window == "Settings" and LiveFlags.isOn(SETTINGS_MAIN_FLAG) then
		return SETTINGS_MAIN_ORDER
	end
	return entry.spec.tidyOrder or 0
end

-- (starterTwenty) Whether this is the Starter Pack's button with its 20 minutes running.
local function clockOf(entry: Button): boolean
	return entry.spec.window == StarterViewRules.WINDOW
		and entry.note.Visible
		and LiveFlags.isOn(StarterViewRules.TWENTY_FLAG)
end

-- A button's look for where it stands: "tile" (the grid, the tray, the old row: a coloured box with the word under
-- it), "bare" (hudQuick's quick menu: the picture alone, the word on its bottom edge) or "pill" (hudQuick's top bar:
-- a dark pill with the picture and a short word). `size` is the side of a tile or bare picture in design px.
local function dress(entry: Button, look: string, size: number)
	local button = entry.button
	local spec = entry.spec
	local quick = look ~= "tile"
	local polish = quick and LiveFlags.isOn(POLISH.flag)
	local reword = spec.quickWord
	local word = if quick
			and reword ~= nil
			and LiveFlags.isOn(reword.flag)
		then reword.caption
		elseif quick and spec.quickCaption ~= nil then spec.quickCaption :: string
		else spec.caption
	local roundRow = look == "pill" and LiveFlags.isOn(ROW.flag)
	if (polish or roundRow) and look == "pill" then
		word = "" -- (hudPolish, topIconRow) the picture alone
	end
	local icon = if quick and spec.quickIcon ~= nil
		then spec.quickIcon :: string
		else PawLess.swap(spec.icon, "pass")
	local swap = spec.quickSwap
	if quick and swap and LiveFlags.isOn(swap.flag) then
		icon = swap.icon
	end
	if quick and spec.window == "Starter" and starterAd then
		icon = starterAd.heroIcon() -- (starterTile) the ad's own big picture: Midas with starterPet
	end
	-- (menuIcons, issue 2601) a merged menu's word and picture, in every look
	local renamed = MenuIcons.of(spec.window)
	if renamed then
		icon = renamed.icon
		if word ~= "" then
			word = renamed.caption
		end
	end
	-- (starterTwenty, issue 4746) the pack's time left in place of the word "Starter"
	local clock = look == "bare" and clockOf(entry)
	if clock then
		word = entry.note.Text
	end
	local iconAt = spec.iconAt
	if quick and iconAt and LiveFlags.isOn(iconAt.flag) then
		icon = iconAt.icon -- (rewardsOne) the Rewards present, over menuIcons' calendar
	end
	if icon ~= entry.drawn and icon ~= "" then
		entry.drawn = icon
		drawIcon(entry.iconBox, icon)
	end
	local gradient = button:FindFirstChildOfClass("UIGradient") :: UIGradient?
	local edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke?
	local round = button:FindFirstChildOfClass("UICorner") :: UICorner?
	local caption, fill = entry.caption, entry.fill
	caption.Text = word
	fill.Text = word
	if gradient then
		gradient.Enabled = look == "tile"
	end
	if edge then
		edge.Enabled = look == "tile"
	end
	-- the note chip stays for the tile; a picture or a pill shows a small red dot in its place
	local noteOn = entry.note.Visible
	entry.note.TextTransparency = if quick then 1 else 0
	entry.note.BackgroundTransparency = if quick then 1 else 0
	local noteEdge = entry.note:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if noteEdge then
		noteEdge.Enabled = not quick
	end
	entry.dot.Visible = quick and noteOn and not clock and not entry.alert.Visible
	if look == "pill" then
		local text = if word == ""
			then 0
			else TextService:GetTextSize(word, PILL_TEXT, Kit.FONT, Vector2.new(1000, 100)).X
		local width = if word == "" then PILL_H else PILL_PAD + PILL_ICON + 6 + math.ceil(text) + 14
		button.Size = UDim2.fromOffset(width, PILL_H)
		button.BackgroundColor3 = PILL_FILL
		-- (topIconRow) a dark circle like Roblox's own top bar buttons, even with hudPolish's bare pictures
		button.BackgroundTransparency = if roundRow then ROW.see elseif polish then 1 else PILL_SEE
		if round then
			round.CornerRadius = UDim.new(0.5, 0)
		end
		local iconBox = entry.iconBox
		iconBox.AnchorPoint = if word == "" then Vector2.new(0.5, 0.5) else Vector2.new(0, 0.5)
		iconBox.Position = if word == ""
			then UDim2.fromScale(0.5, 0.5)
			else UDim2.new(0, PILL_PAD, 0.5, 0)
		local picture = if roundRow then ROW.icon elseif polish then POLISH.icon else PILL_ICON
		iconBox.Size = UDim2.fromOffset(picture, picture)
		caption.AnchorPoint = Vector2.new(0, 0.5)
		caption.Position = UDim2.new(0, PILL_PAD + PILL_ICON + 6, 0.5, 0)
		caption.TextSize = PILL_TEXT
		caption.Visible = word ~= ""
		if polish or roundRow then
			-- (hudPolish, topIconRow) the "!" and the dot inside the box's top right corner, never past its edge
			entry.alert.AnchorPoint = Vector2.new(1, 0)
			-- (topIconRow) one px further in: a round badge flush with a circle's box corner reads as a square end
			entry.alert.Position = if roundRow
				then UDim2.new(1, -2, 0, 2)
				else UDim2.new(1, -1, 0, 1)
			entry.alert.Size = UDim2.fromOffset(POLISH.alert, POLISH.alert)
			entry.alert.TextSize = 14
			entry.dot.AnchorPoint = Vector2.new(1, 0)
			entry.dot.Position = UDim2.new(1, -2, 0, 2)
			entry.dot.Size = UDim2.fromOffset(12, 12)
		else
			entry.alert.AnchorPoint = Vector2.new(0.5, 0.5)
			entry.alert.Position = UDim2.new(1, -4, 0, 4)
			entry.alert.Size = UDim2.fromOffset(20, 20)
			entry.alert.TextSize = 15
			entry.dot.AnchorPoint = Vector2.new(0.5, 0.5)
			entry.dot.Position = UDim2.new(1, -4, 0, 4)
			entry.dot.Size = UDim2.fromOffset(16, 16)
		end
	elseif look == "bare" then
		button.Size = UDim2.fromOffset(size, size)
		button.BackgroundTransparency = 1
		if round then
			round.CornerRadius = UDim.new(0, 22)
		end
		local picture = math.floor(size * QUICK_ICON)
		entry.iconBox.AnchorPoint = Vector2.new(0.5, 0.5)
		entry.iconBox.Position = UDim2.fromScale(0.5, 0.44)
		entry.iconBox.Size = UDim2.fromOffset(picture, picture)
		caption.AnchorPoint = Vector2.new(0.5, 1)
		caption.Position = UDim2.new(0.5, 0, 1, 2)
		caption.Visible = true
		if polish then
			-- (hudPolish) smaller words, never under 14 real px; the "!" and dot inside the picture's top right
			local screenScale = Kit.screenScale()
			caption.TextSize = math.max(
				math.floor(POLISH.caption * math.min(hudFactor, 1) + 0.5),
				math.ceil(14 / math.max(screenScale, 0.01))
			)
			entry.alert.AnchorPoint = Vector2.new(1, 0)
			entry.alert.Position = UDim2.fromScale(1, 0)
			entry.alert.Size = UDim2.fromOffset(POLISH.bareAlert, POLISH.bareAlert)
			entry.alert.TextSize = 16
			entry.dot.AnchorPoint = Vector2.new(1, 0)
			entry.dot.Position = UDim2.fromScale(1, 0)
			entry.dot.Size = UDim2.fromOffset(14, 14)
		else
			-- (hudSize) words shrink with Small but never grow: a longer word under a big picture runs off the edge
			caption.TextSize = math.floor(QUICK_CAPTION * math.min(hudFactor, 1) + 0.5)
			entry.alert.AnchorPoint = Vector2.new(0.5, 0.5)
			entry.alert.Position = UDim2.new(1, -6, 0, 6)
			entry.alert.Size = UDim2.fromOffset(26, 26)
			entry.alert.TextSize = 20
			entry.dot.AnchorPoint = Vector2.new(0.5, 0.5)
			entry.dot.Position = UDim2.new(1, -6, 0, 6)
			entry.dot.Size = UDim2.fromOffset(16, 16)
		end
	else
		button.Size = UDim2.fromOffset(size, size)
		button.BackgroundTransparency = 0
		if round then
			round.CornerRadius = UDim.new(0, 22)
		end
		entry.iconBox.AnchorPoint = Vector2.new(0.5, 0.5)
		entry.iconBox.Position = UDim2.fromScale(0.5, 0.5)
		caption.AnchorPoint = Vector2.new(0.5, 0)
		caption.Position = UDim2.new(0.5, 0, 1, -6)
		caption.TextSize = CAPTION_TEXT
		caption.Visible = true
		entry.alert.AnchorPoint = Vector2.new(0.5, 0.5)
		entry.alert.Position = UDim2.new(1, -6, 0, 6)
		entry.alert.Size = UDim2.fromOffset(26, 26)
		entry.alert.TextSize = 20
	end
	fill.AnchorPoint = caption.AnchorPoint
	fill.Position = caption.Position
	fill.TextSize = caption.TextSize
	-- (boostPrice) the coin boost button's price as a price tag; the pill is solid, so no ink fill behind its letters
	local tagged = quick and CoinBoostViewRules.tagged(LiveFlags.isOn, spec.window, word)
	-- (starterStack, issue 4747) in place of the pill the price and the "x2" on the picture slide through the rainbow
	local rainbow = look == "bare" and CoinBoostViewRules.rainbow(LiveFlags.isOn, spec.window, word)
	priceTag(caption, tagged and not rainbow)
	if spec.window == CoinBoostViewRules.WINDOW then
		Rainbow.paint(caption, rainbow)
		local mark = entry.iconBox:FindFirstChild("Word", true)
		if mark and mark:IsA("TextLabel") then
			Rainbow.paint(mark :: TextLabel, rainbow)
		end
	end
	if rainbow then
		caption.TextSize = math.floor(caption.TextSize * CoinBoostViewRules.RAINBOW_WORDS + 0.5)
	end
	-- (boostPriceBelow, issue 4579) beside the coins the tag stands under the whole picture: on it, it hid the "x2"
	local below = tagged
		and look == "bare"
		and place(spec) == "coins"
		and LiveFlags.isOn(CoinBoostViewRules.BELOW_FLAG)
	if below then
		local picture = math.floor(size * CoinBoostViewRules.BELOW_PICTURE)
		local under = CoinBoostViewRules.priceTop(
			LiveFlags.isOn,
			picture,
			PRICE.rim,
			Icons.BOOST_WORD_ENDS,
			rainbow
		)
		entry.iconBox.AnchorPoint = Vector2.new(0.5, 0)
		entry.iconBox.Position = UDim2.fromScale(0.5, 0)
		entry.iconBox.Size = UDim2.fromOffset(picture, picture)
		caption.AnchorPoint = Vector2.new(0.5, 0)
		caption.Position = UDim2.new(0.5, 0, 0, under)
		-- a tap on the price is a tap on the button
		button.Size = UDim2.fromOffset(size, under + caption.TextSize + 2 * PRICE.padY)
	end
	if tagged and LiveFlags.isOn("bigTextHud") then
		-- (issue 4383) with Roblox's largest text the tag grows down, not up over the "x2" on the picture; (bigTextTrue)
		-- or keeps its size, under the text floor too: at the floor it stood on the "x2" and on Quests beside it
		if TextRoom.holds(caption) then
			Kit.keepSmall(caption, math.max(caption.TextSize, Kit.MIN_TEXT))
		elseif not below then
			caption.Position += UDim2.fromOffset(0, Kit.textGrow(caption.TextSize))
		end
	end
	fill.TextSize = caption.TextSize
	fill.Visible = caption.Visible and LiveFlags.isOn(HOLES_FLAG) and (not tagged or rainbow)
end

-- (hudQuick) Places the pills at the right end of Roblox's top bar row, centred on its buttons.
local function placePills()
	local holder = pills
	if holder == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local wide = if camera then camera.ViewportSize.X else 1280
	local ok, inset = pcall(function()
		return GuiService.TopbarInset
	end)
	local right = wide - PILL_GAP
	local middle = 29 -- half of Roblox's 58 px top bar
	if ok and typeof(inset) == "Rect" and inset.Height > 0 then
		right = inset.Max.X - PILL_GAP
		middle = inset.Min.Y + inset.Height / 2
	end
	holder.Position = UDim2.fromOffset(right, middle)
end

local function quickOrder(entry: Button): number
	local leftFlag = entry.spec.leftFlag
	if leftFlag and LiveFlags.isOn(leftFlag) then
		return entry.spec.leftOrder or entry.spec.quickOrder or 50 -- (petsLeft) its place in the quick menu
	end
	if entry.spec.row ~= nil and LiveFlags.isOn(ROW.flag) then
		local rowAt = entry.spec.rowAt
		if rowAt and LiveFlags.isOn(rowAt.flag) then
			return rowAt.row -- (rewardsOne) the Rewards button at Quests' old place
		end
		if entry.spec.window == "Settings" and LiveFlags.isOn(DECLUTTER_FLAG) then
			return DECLUTTER.gearLast -- (hudDeclutter) Derek 2026-12-10: the gear at the top right, "as most games do"
		end
		return entry.spec.row :: number -- (topIconRow) the round icon row's order
	end
	if entry.spec.window == "Starter" then
		return StarterViewRules.TILE_ORDER -- (starterTile) last in the quick menu
	end
	if entry.spec.window == COIN_TILE.window then
		-- (coinOfferTile, issue 3241) while it shows the launch coin offer it stands beside Shop, at the far left, so
		-- on a phone whose menu is one line (thumbClear) the offer is never near the top middle
		local coinTiled: (() -> any)? = if starterAd then starterAd.coinTiled else nil
		if coinTiled and coinTiled() ~= nil then
			return COIN_TILE.order
		end
	end
	return entry.spec.quickOrder or 50
end

-- (thumbClear, issue 3240) How many lines of the quick menu end 8 px above the thumbstick's zone on this screen, the
-- px a line that does not fit must start in from the menu's left to stand beside the zone, and the px a single line
-- may reach across before it meets the coins; nil on a screen with no touch. `size` and `gap` are a button's side
-- and the room between lines in real px. Everything is in the AbsolutePosition space (the screen under the top bar).
local function thumbRoom(
	r: Frame,
	size: number,
	gap: number,
	screenScale: number
): (number?, number, number)
	local camera = Workspace.CurrentCamera
	if camera == nil or not UserInputService.TouchEnabled then
		return nil, 0, 0
	end
	local area = camera.ViewportSize - Vector2.new(0, GuiService:GetGuiInset().Y)
	local at = r.AbsolutePosition
	local fit = QuickFitViewRules.linesFit(at.Y, size, gap, QuickFitViewRules.zoneTop(area))
	local limit = area.X - (COIN_ROOM + THUMB_COIN_GAP) * screenScale - at.X
	return fit, QuickFitViewRules.indent(at.X), limit
end

-- (thumbClear) The lines after the first start `indent` design px in (0: as before); `from` is the first line moved.
local function stepLines(indent: number, from: number)
	for index, line in lines do
		local pad = line:FindFirstChild("ThumbStep") :: UIPadding?
		local want = if index >= from then indent else 0
		if pad == nil and want > 0 then
			local new = Instance.new("UIPadding")
			new.Name = "ThumbStep"
			new.Parent = line
			pad = new
		end
		if pad then
			pad.PaddingLeft = UDim.new(0, want)
		end
	end
end

-- (hudQuick) The quick menu on the left and the pills on top; nothing else shows, and there is no More button or tray.
-- Where a controller's left and right go from each button in `visible`. (switch padOrder, issue 5129) Only along its own
-- line, as it looks: the menu and the pills at the top right are one list, so Right from Shop went to the gifts and
-- skipped Build. Past the end of a line Roblox finds the nearest button.
local function linkSides(visible: { GuiObject })
	local lines = LiveFlags.isOn("padOrder")
	if lines then
		visible = table.clone(visible)
		table.sort(visible, function(a: GuiObject, b: GuiObject)
			return a.LayoutOrder < b.LayoutOrder
		end)
	end
	for index, button in visible do
		local left: GuiObject?, right: GuiObject? = visible[index - 1], visible[index + 1]
		if lines then
			left, right = nil, nil
			for at, other in visible do
				if other.Parent == button.Parent and at < index then
					left = other
				elseif other.Parent == button.Parent and at > index and right == nil then
					right = other
				end
			end
		end
		button.NextSelectionLeft = left :: any -- nil lets Roblox find it
		button.NextSelectionRight = right :: any
	end
end

local function redrawQuick(r: Frame, scale: UIScale, screenScale: number, short: boolean)
	scale.Scale = screenScale
	trayOpen = false
	-- (hudSize) Small, Normal or Large; a picture never under the 44 px tap
	local hudSize = HudSize.get()
	hudFactor = SettingsRules.hudScale(hudSize)
	local size =
		SettingsRules.quickSize(if short then QUICK_SHORT else QUICK_FULL, hudSize, screenScale)
	local across = if short then 3 else 2 -- a short screen's 3 by 2 stays above the thumbstick
	local entries = table.clone(buttons)
	if short and starterTiled() then
		-- (starterTile) the Starter button as a seventh: four across, so no third line reaches the thumbstick
		local left = 0
		for _, entry in entries do
			local quickFlag = entry.spec.quickFlag
			if
				place(entry.spec) == "left"
				and shown(entry.spec)
				and (quickFlag == nil or LiveFlags.isOn(quickFlag))
			then
				left += 1
			end
		end
		across = StarterViewRules.across(across, left, true)
	end
	table.sort(entries, function(a, b)
		return quickOrder(a) < quickOrder(b)
	end)
	-- (thumbClear, issue 3240) on a touch screen no line may come within 8 px of the thumbstick's zone: where fewer
	-- lines fit above it than the menu has, more buttons go to a line (one line on a Galaxy A06)
	local thumbOn = LiveFlags.isOn(QuickFitViewRules.FLAG)
	local usual = across
	local thumbFit: number?, thumbIndent, thumbLimit = nil, 0, 0
	if thumbOn then
		local left = 0
		for _, entry in entries do
			local quickFlag = entry.spec.quickFlag
			if
				place(entry.spec) == "left"
				and shown(entry.spec)
				and (quickFlag == nil or LiveFlags.isOn(quickFlag))
			then
				left += 1
			end
		end
		thumbFit, thumbIndent, thumbLimit = thumbRoom(
			r,
			size * screenScale,
			math.floor(QUICK_ROW_GAP * SettingsRules.hudScale(hudSize) + 0.5) * screenScale,
			screenScale
		)
		if thumbFit then
			across = QuickFitViewRules.across(left, usual, thumbFit)
		end
	end
	local visible: { GuiObject } = {}
	local seated: { Button } = {} -- the left buttons showing, in order
	local count = 0
	local pillCount = 0
	local offerCount = 0 -- (phoneMenu) the offer tiles showing
	local offerWords: { TextLabel } = {}
	local holder = pills
	local offers = OfferStack.holder()
	local spot = BoostSpot.holder()
	local spotOn = false -- (boostBeside) the coin boost button stands beside the coin pill
	for _, entry in entries do
		local at = place(entry.spec)
		local quickFlag = entry.spec.quickFlag -- (passButton) a quick place that waits for its own switch
		local on = shown(entry.spec)
			and (at == "left" or at == "top" or (at == "offer" and offers ~= nil) or (at == "coins" and spot ~= nil))
			and (quickFlag == nil or LiveFlags.isOn(quickFlag))
		entry.button.Visible = on
		if at == "offer" and offers then
			dress(
				entry,
				"bare",
				if short
					then size
					else SettingsRules.quickSize(BoostBesideRules.SIZE, hudSize, screenScale) -- (offerBeside)
			)
			if entry.button.Parent ~= offers then
				entry.button.Parent = offers
			end
			entry.button.LayoutOrder = PhoneMenuRules.order(entry.spec.window) or 9
			if on then
				offerCount += 1
				table.insert(offerWords, entry.caption)
			end
		elseif at == "coins" and spot then
			dress(
				entry,
				"bare",
				if short
					then size
					else SettingsRules.quickSize(BoostBesideRules.SIZE, hudSize, screenScale)
			)
			if entry.button.Parent ~= spot then
				entry.button.Parent = spot
			end
			spotOn = on
		elseif at == "top" and holder then
			dress(entry, "pill", size)
			if entry.button.Parent ~= holder then
				entry.button.Parent = holder
			end
			if on then
				pillCount += 1
				entry.button.LayoutOrder = pillCount
			end
		else
			dress(entry, "bare", size)
			if on then
				count += 1
				table.insert(seated, entry)
				local line = lines[math.min(#lines, (count - 1) // across + 1)]
				if entry.button.Parent ~= line then
					entry.button.Parent = line
				end
				entry.button.LayoutOrder = count
			end
		end
		if on then
			table.insert(visible, entry.button)
			local window = entry.spec.window
			if not seen[window] then
				seen[window] = true
				if settled then
					pending[window] = entry.button
				end
			end
		end
	end
	local m = more
	if m then
		m.button.Visible = false
	end
	local t = tray
	if t then
		t.Visible = false
	end
	TipLine.setAside(false)
	if starterAd then
		starterAd.setAside(aside or calm or offersHeld())
	end
	-- (issue 2485, Studio look check on dev at 667 x 375: "Helpers" ran into the Claim tile, "Helper:Claim") a word
	-- under a picture may be wider than the picture, so two neighbours in a row stand far enough apart for their two
	-- words, with the room a phone's font takes over TextService's width
	local base = math.floor(QUICK_GAP * hudFactor + 0.5)
	local spread = LiveFlags.isOn(POLISH.flag) -- (hudPolish) goes live with the polish
	-- (hudDeclutter, issue 2713: Derek's phone on dev, 2026-12-10, still read "ShopUpgradeCats" and "HelpersClaim" as
	-- one word each) more room: the phone draws the bold words wider still than CAPTION_WIDER allowed for
	local declutter = LiveFlags.isOn(DECLUTTER_FLAG)
	local wider = if declutter then DECLUTTER.wider else CAPTION_WIDER
	local clear = if declutter then DECLUTTER.clear else QUICK_CAPTION_CLEAR
	local lastHang = 14 -- design px the last button's word may reach past its picture
	-- Sets each line's gap for the buttons it holds now, `per` to a line; returns the widest line in design px.
	local unify = short and LiveFlags.isOn(PhoneMenuRules.FLAG)
	-- (offerBeside) the words' widths as this redraw wrote them: with Roblox's larger text TextRoom writes a held word's
	-- TextSize far smaller a moment later, so refit must not measure them again
	local measured: { [TextLabel]: number } = {}
	local function spreadLines(per: number): number
		local widest = 0
		local gaps: { number } = {}
		local least = base -- (offerBeside) the smallest gap that keeps the words apart
		for index, line in lines do
			line.Visible = count > (index - 1) * per
			local row: { { width: number, drawn: number, size: number, order: number } } = {}
			for _, entry in entries do
				if spread and entry.button.Visible and entry.button.Parent == line then
					local caption = entry.caption
					local wide = measured[caption]
						or if caption.Visible and caption.Text ~= ""
							then TextService:GetTextSize(
								caption.Text,
								caption.TextSize,
								Kit.FONT,
								Vector2.new(1000, 100)
							).X
									* wider
								-- (boostPrice) a price tag is its words and the pill round them
								+ (
									if caption.BackgroundTransparency < 1
										then 2 * (PRICE.padX + PRICE.rim)
										else 0
								)
							else 0
					measured[caption] = wide
					table.insert(row, {
						width = wide,
						drawn = if caption.Visible
							then (restedWide[caption] or 0) / screenScale
							else 0,
						size = entry.button.Size.X.Offset,
						order = entry.button.LayoutOrder,
					})
				end
			end
			table.sort(row, function(x: { order: number }, y: { order: number }): boolean
				return x.order < y.order
			end)
			local gap = base
			for i = 2, #row do
				local left, right = row[i - 1], row[i]
				local need = (left.width + right.width) / 2 + clear - (left.size + right.size) / 2
				gap = math.max(gap, math.ceil(need))
				local tight = math.max(
					(left.width + right.width) / 2 / wider * OfferBesideRules.WIDER,
					(left.drawn + right.drawn) / 2 -- Roblox's larger text draws them wider than their TextSize says
				)
				least = math.max(
					least,
					math.ceil(tight + OfferBesideRules.CLEAR - (left.size + right.size) / 2)
				)
			end
			gaps[index] = gap
		end
		-- (phoneMenu) every line the widest gap, so the buttons stand in lined-up columns
		local shared = PhoneMenuRules.lineGap(gaps, base)
		local offersLeft = OfferStack.left() -- (offerBeside) nil unless they stand beside the 2x money
		for index, line in lines do
			local gap = if unify then shared else gaps[index] or base
			if offersLeft and index == 1 and count <= per then
				-- (offerBeside) the one line of a Galaxy A06 closes up to leave the offers their place
				local room = (offersLeft - OfferBesideRules.MENU_CLEAR - r.AbsolutePosition.X)
						/ screenScale
					- lastHang
				gap = OfferBesideRules.lineGap(gap, least, room, count, size)
			end
			local list = line:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
			if list then
				list.Padding = UDim.new(0, gap)
			end
			local held = math.min(per, count - (index - 1) * per)
			if held > 0 then
				widest = math.max(widest, held * size + (held - 1) * gap)
			end
		end
		return widest
	end
	local widest = spreadLines(across)
	refit = function(rested: boolean)
		if rested then
			for _, entry in entries do
				restedWide[entry.caption] = entry.caption.TextBounds.X
			end
		end
		spreadLines(across)
	end
	if thumbOn then
		local step = 0
		if thumbFit and across ~= usual then
			if QuickFitViewRules.tooWide(0, widest * screenScale, thumbLimit) then
				-- one line would reach the coins: the usual lines, and those that do not fit stand beside the zone
				across = usual
				for index, entry in seated do
					local line = lines[math.min(#lines, (index - 1) // across + 1)]
					if entry.button.Parent ~= line then
						entry.button.Parent = line
					end
				end
				spreadLines(across)
				step = thumbIndent / screenScale
			end
		end
		stepLines(step, (thumbFit or 1) + 1)
	elseif lines[2]:FindFirstChild("ThumbStep") then
		stepLines(0, 1) -- the switch went off: the lines start at the left again
	end
	local stack = r:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if stack then
		stack.Padding = UDim.new(0, math.floor(QUICK_ROW_GAP * hudFactor + 0.5))
	end
	local room = captionRoom
	if room then
		room.PaddingBottom = UDim.new(0, 0)
	end
	local dot = moreDot
	if dot then
		dot.Visible = false
	end
	if holder then
		placePills()
		holder.Visible = pillCount > 0 and not aside and not picturesHeld()
	end
	settled = settled or #visible > 0
	linkSides(visible)
	r.Visible = count > 0 and not aside and not picturesHeld()
	-- (phoneMenu) the offer tiles stand far enough apart for their two words, as the menu's neighbours do
	local offerGap = base
	if #offerWords == 2 then
		local a, b = offerWords[1], offerWords[2]
		local function wide(label: TextLabel): number
			if not label.Visible or label.Text == "" then
				return 0
			end
			return TextService:GetTextSize(
				label.Text,
				label.TextSize,
				Kit.FONT,
				Vector2.new(1000, 100)
			).X * wider
		end
		offerGap = math.max(base, math.ceil((wide(a) + wide(b)) / 2 + clear - size))
	end
	BoostSpot.layout(screenScale, spotOn and not aside and not picturesHeld())
	-- after it: (offerBeside) they stand beside it
	OfferStack.layout(screenScale, offerGap, offerCount > 0 and not aside and not picturesHeld())
	if r.Visible then
		for window, button in pending do
			pending[window] = nil
			if button.Visible and LiveFlags.isOn(ARRIVE_FLAG) then
				Arrive.play(button)
			end
		end
	end
end

local function redraw()
	local r, scale = row, rowScale
	if r == nil or scale == nil or #lines < 2 then
		return
	end
	for _, entry in buttons do
		if entry.spec.window == RewardsOneRules.LEAD then
			entry.alert.Visible = alertLit(entry.spec.window) -- (rewardsOne) a flip relights or clears it
		end
	end
	local screenScale, short = Kit.screenScale()
	if quickOn() then
		redrawQuick(r, scale, screenScale, short)
		return
	end
	OfferStack.layout(screenScale, 0, false) -- (phoneMenu) offer tiles only with the quick menu
	BoostSpot.layout(screenScale, false) -- (boostBeside) and so is the place beside the coins
	scale.Scale = screenScale
	local size = if short then SIZE_SHORT else SIZE_FULL
	for _, line in lines do
		local list = line:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
		if list then
			list.Padding = UDim.new(0, GAP)
		end
	end
	lines[1].Visible = true
	lines[3].Visible = false
	local holder = pills
	if holder then
		holder.Visible = false
	end
	local isTidy = tidy()
	if not isTidy or aside then
		trayOpen = false
	end
	local hasMore = isTidy and anyMore()
	if not hasMore then
		trayOpen = false
	end

	-- the grid's buttons in order (tidy), or the whole row in the list's order
	local mains: { Button } = {}
	local extras: { Button } = {}
	for _, entry in buttons do
		local at = place(entry.spec)
		local on = shown(entry.spec) and (at ~= "more" or trayOpen) and at ~= "ad" and at ~= "none"
		entry.button.Visible = on
		dress(entry, "tile", size)
		if at == "none" then
			continue
		end
		entry.iconBox.Size = UDim2.fromOffset(math.min(ICON, size - 10), math.min(ICON, size - 10))
		if at == "more" then
			table.insert(extras, entry)
		elseif at ~= "ad" then
			table.insert(mains, entry)
		end
		if on then
			local window = entry.spec.window
			if not seen[window] then
				seen[window] = true
				if settled then
					pending[window] = entry.button
				end
			end
		end
	end
	local m = more
	local arrow = isTidy and LiveFlags.isOn(ARROW_FLAG)
	local small = if arrow
		then math.max(math.ceil(44 / screenScale), math.floor(size * ARROW_SCALE))
		else size
	if m then
		m.button.Visible = hasMore
		m.button.Size = UDim2.fromOffset(small, small)
		m.iconBox.Size = if arrow
			then UDim2.fromOffset(small - 8, small - 8)
			else UDim2.fromOffset(math.min(ICON, size - 10), math.min(ICON, size - 10))
		local dotsMark = m.iconBox:FindFirstChild("Dots")
		if dotsMark and dotsMark:IsA("GuiObject") then
			(dotsMark :: GuiObject).Visible = not arrow
		end
		local arrowMark = m.iconBox:FindFirstChild("Arrow")
		if arrowMark and arrowMark:IsA("TextLabel") then
			local label = arrowMark :: TextLabel
			label.Visible = arrow
			label.Text = if trayOpen then ARROW_BACK else ARROW_OUT
		end
		local round = m.button:FindFirstChildOfClass("UICorner")
		if round then
			(round :: UICorner).CornerRadius = if arrow then UDim.new(0.5, 0) else UDim.new(0, 22)
		end
	end
	if isTidy then
		table.sort(mains, function(a, b)
			return order(a) < order(b)
		end)
		table.sort(extras, function(a, b)
			return order(a) < order(b)
		end)
		if m and hasMore and not arrow then
			table.insert(mains, m)
		end
	end

	-- lay them out: two to a line with hudTidy, else one line
	local visible: { TextButton } = {}
	local count = 0
	for _, entry in mains do
		if entry.button.Visible then
			count += 1
			local line = if isTidy and count > 2 then lines[2] else lines[1]
			if entry.button.Parent ~= line then
				entry.button.Parent = line
			end
			entry.button.LayoutOrder = count
			table.insert(visible, entry.button)
		end
	end
	lines[2].Visible = isTidy and count > 2
	-- (moreArrow) the arrow at the end of the top line: the top right corner of the grid
	if m and arrow and hasMore then
		if m.button.Parent ~= lines[1] then
			m.button.Parent = lines[1]
		end
		m.button.LayoutOrder = 100
		table.insert(visible, m.button)
	end
	local t, tScale = tray, trayScale
	if t and tScale then
		tScale.Scale = screenScale
		local trayCount = 0
		for _, entry in extras do
			if entry.button.Parent ~= t then
				entry.button.Parent = t
			end
			if entry.button.Visible then
				trayCount += 1
				entry.button.LayoutOrder = trayCount
				table.insert(visible, entry.button)
			end
		end
		t.Visible = trayOpen and trayCount > 0 and not aside
		-- the open tray reaches the starter pack's side ad on a phone (six tray buttons with spaSupplies), so the ad
		-- steps aside while the tray is open and comes back when it closes (issue 1598, dev-state gate HudTidyMore)
		if starterAd then
			starterAd.setAside(aside or calm or offersHeld() or t.Visible)
		end
		TipLine.setAside(t.Visible) -- (tipTray) the tutorial's tip pill sat over the tray's top row
		-- beside the grid, level with its top line
		local across = math.min(count, 2)
		local arrowRoom = if arrow and hasMore then small + GAP else 0
		local left = EDGE.X / screenScale + across * (size + GAP) + arrowRoom + GAP - TRAY_PAD
		t.Position = UDim2.fromOffset(left * screenScale, EDGE.Y - TRAY_PAD * screenScale)
		local grid = trayGrid
		if grid then
			local camera = Workspace.CurrentCamera
			local wide = (if camera then camera.ViewportSize.X else 1280) / screenScale
			local widest = 0
			for _, entry in extras do
				if entry.button.Visible then
					local words = TextService:GetTextSize(
						entry.spec.caption,
						CAPTION_TEXT,
						Kit.FONT,
						Vector2.new(math.huge, math.huge)
					)
					widest = math.max(widest, words.X)
				end
			end
			local gap = math.max(
				if short then TRAY_GAP_SHORT else GAP,
				math.ceil(widest * CAPTION_WIDER + CAPTION_CLEAR - size)
			)
			local fits = math.floor((wide - left - COIN_ROOM - 2 * TRAY_PAD + gap) / (size + gap))
			local cols = if trayCount > fits
				then math.max(3, math.ceil(trayCount / 2))
				else math.max(1, trayCount)
			local rows = math.max(1, math.ceil(trayCount / cols))
			grid.CellSize = UDim2.fromOffset(size, size)
			grid.CellPadding = UDim2.fromOffset(gap, GAP + CAPTION_ROOM)
			grid.FillDirectionMaxCells = cols
			-- sized by hand, not AutomaticSize, so the grid never wraps against its own width
			t.Size = UDim2.fromOffset(
				cols * size + (cols - 1) * gap + 2 * TRAY_PAD,
				rows * size + (rows - 1) * (GAP + CAPTION_ROOM) + 2 * TRAY_PAD + CAPTION_ROOM
			)
		end
	end
	settled = settled or #visible > 0
	linkSides(visible :: any)
	local noted = false
	local moreNoted = false
	local moreAlerted = false -- (crateMenu) a tray button's "!": More's dot says "!" too
	for _, entry in buttons do
		local at = place(entry.spec)
		if at == "more" then
			moreNoted = moreNoted
				or (shown(entry.spec) and (entry.note.Visible or entry.alert.Visible))
			moreAlerted = moreAlerted or (shown(entry.spec) and entry.alert.Visible)
		else
			noted = noted or (entry.button.Visible and entry.note.Visible)
		end
	end
	local dot = moreDot
	if dot then
		-- (moreArrow) the first-time "!" too, and always the red "!" badge rather than the pink dot
		local first = arrow and hasMore and firstMore
		local loud = moreAlerted or first or (arrow and moreNoted)
		dot.Visible = (moreNoted or first) and not trayOpen
		dot.BackgroundColor3 = if arrow then ALERT_RED else Color3.fromHex("FF5A7A")
		local found = dot:FindFirstChild("Mark")
		if found and found:IsA("TextLabel") then
			local mark = found :: TextLabel
			mark.Visible = loud
			dot.Size = if loud then UDim2.fromOffset(26, 26) else UDim2.fromOffset(18, 18)
		end
	end
	local room = captionRoom
	if room then
		room.PaddingBottom = UDim.new(0, if noted then NOTE_ROOM else CAPTION_ROOM)
	end
	local stack = r:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if stack then
		stack.Padding = UDim.new(0, (if noted then NOTE_ROOM else CAPTION_ROOM) + 6)
	end
	r.Visible = #visible > 0 and not aside
	if r.Visible then
		for window, button in pending do
			pending[window] = nil
			if button.Visible and LiveFlags.isOn(ARRIVE_FLAG) then
				Arrive.play(button)
			end
		end
	end
end

-- A small chip under button `window`'s caption, or none with nil (the starter pack's time left).
function SideButtons.setNote(window: string, text: string?)
	if window == "Starter" and starterAd then
		starterAd.setNote(text)
	end
	local ticked = true
	for _, entry in buttons do
		if entry.spec.window == window then
			local note, was = entry.note, entry.note.Text
			local ticks = text ~= nil and #text == #was and clockOf(entry)
			note.Visible = text ~= nil
			note.Text = text or ""
			-- (starterTwenty) a new second changes the word alone; the menu is laid out again when the word gets shorter
			if ticks and entry.caption.Text == was then
				entry.caption.Text = note.Text
				entry.fill.Text = note.Text
			end
			ticked = ticked and ticks
		end
	end
	if not ticked then
		redraw()
	end
end

-- (crateMenu, issue 1518) A red "!" on button `window` while `on`; a button in the More tray lights More's dot too.
-- (rewardsOne, issue 3529) `window` may also be a Rewards tab with no button (Gift): the Rewards button's "!"
-- is lit while any of its tabs waits (RewardsOneRules.lit); each tab's own "!" stays its own (SideButtons.waiting).
function SideButtons.setAlert(window: string, on: boolean)
	local changed = (ownAlert[window] == true) ~= on
	ownAlert[window] = on
	for _, entry in buttons do
		if entry.spec.window == window or entry.spec.window == RewardsOneRules.LEAD then
			local lit = alertLit(entry.spec.window)
			changed = changed or entry.alert.Visible ~= lit
			entry.alert.Visible = lit
		end
	end
	if changed or not LiveFlags.isOn("payLight") then -- (payLight, issue 5192) as it was: nothing to lay out
		redraw()
	end
end

-- True while button `window` shows its own red "!" or a note: what a window's picture tab mirrors (UI/WindowTabs).
function SideButtons.waiting(window: string): boolean
	for _, entry in buttons do
		if entry.spec.window == window then
			return ownAlert[window] == true or entry.note.Visible
		end
	end
	-- (rewardsOne) a Rewards tab with no button of its own (the free cat)
	return rewardsOn() and RewardsOneRules.isTab(window) and ownAlert[window] == true
end

-- (rewardsOne) The Rewards tab a tap on its button opens: the first with a reward ready, else Daily. (dailyGoal,
-- issue 4136) `want` is the tab the current goal asks for, which wins.
function SideButtons.rewardsPick(shown: (window: string) -> boolean, want: string?): string
	return RewardsOneRules.pick(ownAlert, shown, want)
end

-- (rewardsOne) Whether the Rewards window is one window now (the switch on, with hudQuick).
function SideButtons.rewardsOne(): boolean
	return rewardsOn()
end

-- Whether button `window`'s window may be opened now: its switches and attributes, wherever the button stands
-- (UI/WindowTabs shows a tab for a window that has no button of its own with hudQuick).
function SideButtons.allows(window: string): boolean
	for _, spec in SideButtons.BUTTONS do
		if spec.window == window then
			return shown(spec)
		end
	end
	return false
end

-- (inviteTop, issue 3290) Whether button `window` stands in the top bar's round row now.
function SideButtons.stands(window: string): boolean
	for _, spec in SideButtons.BUTTONS do
		if spec.window == window then
			return place(spec) == "top" and shown(spec)
		end
	end
	return false
end

-- (oneInvite, issue 3872) Whether the top bar's round row is button `window`'s place while its switches are on,
-- showing now or not (SideButtons.stands says whether it shows).
function SideButtons.placedTop(window: string): boolean
	for _, spec in SideButtons.BUTTONS do
		if spec.window == window then
			local also = spec.also
			return LiveFlags.isOn(spec.flag)
				and (also == nil or LiveFlags.isOn(also))
				and place(spec) == "top"
		end
	end
	return false
end

-- (hudQuick) Whether an "offered" button may show (Claim: the play gifts' clock has come; PlayGiftController).
function SideButtons.setOffered(window: string, on: boolean)
	if (offered[window] == true) ~= on then
		offered[window] = on
		redraw()
	end
end

-- (coinBoostButton, issue 2358) A tap on button `window` runs fn in place of opening a window of that name.
function SideButtons.onTap(window: string, fn: () -> ())
	tapped[window] = fn
end

-- (coinBoostButton) Button `window`'s picture and word in the quick menu, and its hint; redraws when they change.
function SideButtons.setLook(window: string, icon: string, caption: string, says: string)
	for _, entry in buttons do
		local spec = entry.spec
		if spec.window == window then
			entry.button:SetAttribute("Says", says)
			if spec.quickIcon ~= icon or spec.quickCaption ~= caption then
				spec.quickIcon, spec.quickCaption = icon, caption
				redraw()
			end
		end
	end
end

-- True while the quick menu layout (switch hudQuick) is on.
function SideButtons.quick(): boolean
	return quickOn()
end

function SideButtons.setAside(on: boolean)
	if starterAd then
		starterAd.setAside(on or calm or offersHeld())
	end
	if aside ~= on then
		aside = on
		redraw()
	end
end

-- (switch firstCalm, issue 2005) While `on`, only the buttons SettledRules.CALM_KEEPS names show (Settings): Shop,
-- Build and the rest, the More button and its badge wait until the first cat is washed.
function SideButtons.setCalm(on: boolean)
	-- only when the server's own mark says the first cat was washed: the HUD let go by the play, not by a reset
	if
		HudStagedRules.begins(LiveFlags.isOn(HudStagedRules.FLAG), calm, on)
		and Players.LocalPlayer:GetAttribute(SettledRules.WASHED_ATTRIBUTE) == true
		-- (joinFast, issue 3997) and not by a save that loaded already washed: that is every returning join
		and HudStagedRules.byPlay(LiveFlags.isOn(HudStagedRules.FAST_FLAG), unwashedSeen)
	then
		-- (hudStaged) the HUD comes in one button at a time from Suds's card closing (SideButtons.stageGo)
		stage = HudStagedRules.new()
		stage.live = true
		task.delay(HudStagedRules.START_CAP, function()
			SideButtons.stageGo()
		end)
	end
	if calm ~= on then
		calm = on
		if starterAd then
			starterAd.setAside(aside or calm or offersHeld()) -- the pack's ad waits with the buttons
		end
		redraw()
	end
end

function SideButtons.isAside(): boolean
	return aside
end

-- One badge named `name` on `button`: `icon` from HUD/Icons on a white disc, or on a green one with a soft glow when
-- `ready`; its middle `x` design px from the button's left, `size` px across. nil takes it away.
local function badgeAt(
	button: GuiObject,
	name: string,
	icon: string?,
	ready: boolean,
	x: number,
	size: number,
	layer: number
)
	local old = button:FindFirstChild(name)
	if icon == nil then
		if old then
			old:Destroy()
		end
		return
	end
	if
		old
		and old:GetAttribute("Icon") == icon
		and old:GetAttribute("Ready") == ready
		and old:GetAttribute("X") == x
		and old:GetAttribute("Across") == size
	then
		return
	end
	if old then
		old:Destroy()
	end
	local badge = Instance.new("Frame")
	badge.Name = name
	badge:SetAttribute("Icon", icon)
	badge:SetAttribute("Ready", ready)
	badge:SetAttribute("X", x)
	badge:SetAttribute("Across", size)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromOffset(x, 6)
	if LiveFlags.isOn(QUICK_FLAG) and LiveFlags.isOn(POLISH.flag) then
		-- (hudPolish) inside the button's top left corner, never hanging past its edge
		local half = size / 2 + 1
		badge.Position = UDim2.fromOffset(math.max(x, half), half)
	end
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = if ready then Kit.TICK_STRONG else Kit.WHITE
	badge.ZIndex = button.ZIndex + 2 + layer
	Kit.corner(badge, UDim.new(0.5, 0))
	local rim = Kit.stroke(badge, if ready then 4 else 3)
	if ready then
		rim.Color = Color3.fromHex("8CF06B") -- a soft green glow round the tick
	end
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(0.78, 0.78)
	pic.ZIndex = badge.ZIndex + 1
	pic.Parent = badge
	Icons.draw(icon, pic)
	badge.Parent = button
end

-- The badges past the first are named Badge2 to Badge4 (setBadges).
SideButtons.BADGES_MOST = 4
local BADGE, BADGE_SMALL, BADGE_STEP = 30, 24, 16 -- design px: one badge, each of several, and their middles apart

-- (buildPin, issue 1591) A small picture badge at the top left of button `window`, or none with nil: `icon` from
-- HUD/Icons on a white disc, or on a green one with a soft glow when `ready`. Pictures only, so it reads without words.
function SideButtons.setBadge(window: string, icon: string?, ready: boolean)
	SideButtons.setBadges(window, if icon then { icon } else {}, ready)
end

-- (supplyStack, issue 1884) Up to BADGES_MOST small picture badges in a row along the top of button `window`, from
-- its top left corner; one is the same badge setBadge draws. The row stays inside the button's width at both sizes
-- (four: 24 px each, middles 16 apart, so 6 to 66 design px of a 66 px button).
function SideButtons.setBadges(window: string, icons: { string }, ready: boolean)
	for _, entry in buttons do
		if entry.spec.window == window then
			local count = math.min(#icons, SideButtons.BADGES_MOST)
			local size = if count > 1 then BADGE_SMALL else BADGE
			if LiveFlags.isOn(QUICK_FLAG) and LiveFlags.isOn(POLISH.flag) then
				size = math.min(size, POLISH.badge)
			end
			for index = 1, SideButtons.BADGES_MOST do
				badgeAt(
					entry.button,
					if index == 1 then "Badge" else `Badge{index}`,
					if index <= count then icons[index] else nil,
					ready,
					6 + (index - 1) * BADGE_STEP,
					size,
					index - 1
				)
			end
			return
		end
	end
end

-- (moreArrow, issue 1593) Whether the first-time "!" shows on the arrow: true until the player has opened the tray
-- once (the save's "moreTray" mark; the caller reads it).
function SideButtons.setMoreFirst(on: boolean)
	if firstMore ~= on then
		firstMore = on
		redraw()
	end
end

-- (moreArrow) fn() the first time the tray opens while the first-time "!" shows: the caller saves the mark.
function SideButtons.onMoreOpened(fn: () -> ())
	table.insert(openedListeners, fn)
end

-- True while the More tray is open (switch hudTidy).
function SideButtons.trayOpen(): boolean
	return trayOpen
end

-- Closes the More tray (a window opened, or a tap elsewhere).
function SideButtons.closeTray()
	if trayOpen then
		trayOpen = false
		redraw()
	end
end

-- Opens the More tray as the More button does (the UI gate's scene).
function SideButtons.openTray()
	if not trayOpen then
		trayOpen = true
		redraw()
	end
end

-- The starter pack's side ad takes the Starter button's place while hudTidy is on (HUD/StarterAd).
function SideButtons.useAd(ad: any)
	starterAd = ad
	-- (starterTile) the Starter button comes and goes with the offer: a pass bought, the clock, the coin offer
	local onTile: ((fn: () -> ()) -> ())? = ad.onTile
	if onTile then
		onTile(function()
			for _, fn in changedListeners do
				fn()
			end
		end)
	end
end

local function tile(spec: Spec, parent: Instance, index: number): Button
	local button = Instance.new("TextButton")
	button.Name = spec.window
	button.LayoutOrder = index
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = Kit.WHITE
	button.Selectable = true
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(spec.top, spec.bottom)
	g.Parent = button
	Kit.corner(button, UDim.new(0, 22))
	local edge = Kit.stroke(button, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local iconBox = Instance.new("Frame")
	iconBox.Name = "IconBox"
	iconBox.BackgroundTransparency = 1
	iconBox.AnchorPoint = Vector2.new(0.5, 0.5)
	iconBox.Position = UDim2.fromScale(0.5, 0.5)
	iconBox.Parent = button
	if spec.icon ~= "" then
		drawIcon(iconBox, PawLess.swap(spec.icon, "pass")) -- (pawLess) the CatPass button's paw
	end
	-- (switch inkHoles, issue 1986, Derek 2026-12-07: "lots of the letters in the ui menu have random color showing
	-- through ... maybe just fill them with black") the same word's thick ink outline sits right behind
	-- the caption, so the holes in o, p and d are ink and the world never shows through them
	local fill = Kit.outlined("CaptionFill", button)
	fill.AnchorPoint = Vector2.new(0.5, 0)
	fill.Position = UDim2.new(0.5, 0, 1, -6)
	fill.TextSize = CAPTION_TEXT
	fill.Text = spec.caption
	fill.TextTransparency = 1 -- only its outline draws; the caption's own letters sit on top
	local fillEdge = fill:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if fillEdge then
		fillEdge.Thickness = HOLE_EDGE
	end
	fill.Visible = LiveFlags.isOn(HOLES_FLAG)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HOLES_FLAG)
		:Connect(function()
			local words = button:FindFirstChild("Caption") :: TextLabel?
			fill.Visible = LiveFlags.isOn(HOLES_FLAG) and (words == nil or words.Visible)
		end)
	local caption = Kit.outlined("Caption", button)
	caption.AnchorPoint = Vector2.new(0.5, 0)
	caption.Position = UDim2.new(0.5, 0, 1, -6)
	caption.TextSize = CAPTION_TEXT
	caption.Text = spec.caption
	-- a small chip under the caption (SideButtons.setNote): the starter pack's time left
	local note = Instance.new("TextLabel")
	note.Name = "Note"
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = UDim2.new(0.5, 0, 1, 18)
	note.AutomaticSize = Enum.AutomaticSize.X
	note.Size = UDim2.fromOffset(0, 22)
	note.BackgroundColor3 = Kit.WHITE
	note.Font = Kit.FONT
	note.TextColor3 = Kit.INK
	note.TextSize = 17
	note.Visible = false
	Kit.minText(note)
	Kit.corner(note, UDim.new(0, 10))
	local noteEdge = Kit.stroke(note, 2)
	noteEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local notePad = Instance.new("UIPadding")
	notePad.PaddingLeft, notePad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	notePad.Parent = note
	note.Parent = button
	-- (crateMenu, issue 1518) a red "!" at the top right corner while something waits behind this button
	local alert = Instance.new("TextLabel")
	alert.Name = "Alert"
	alert.AnchorPoint = Vector2.new(0.5, 0.5)
	alert.Position = UDim2.new(1, -6, 0, 6)
	alert.Size = UDim2.fromOffset(26, 26)
	alert.BackgroundColor3 = ALERT_RED
	alert.Font = Kit.FONT
	alert.Text = "!"
	alert.TextColor3 = Kit.WHITE
	alert.TextSize = 20
	alert.ZIndex = button.ZIndex + 2
	alert.Visible = false
	Kit.corner(alert, UDim.new(0.5, 0))
	Kit.stroke(alert, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	alert.Parent = button
	-- (hudQuick) a small red dot at the top right, for a note on a picture or a pill with no room for the chip
	local dot = Instance.new("Frame")
	dot.Name = "NoteDot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -6, 0, 6)
	dot.Size = UDim2.fromOffset(16, 16)
	dot.BackgroundColor3 = ALERT_RED
	dot.ZIndex = button.ZIndex + 2
	dot.Visible = false
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	dot.Parent = button
	button.Parent = parent
	Motion.press(button) -- trial springs, switch springUi (#183)
	return {
		spec = spec,
		button = button,
		iconBox = iconBox,
		note = note,
		alert = alert,
		caption = caption,
		fill = fill,
		dot = dot,
		drawn = spec.icon,
	}
end

-- Three round dots: the More button's picture (a drawn mark, not a model icon).
local function dots(box: Frame)
	local holder = Instance.new("Frame")
	holder.Name = "Dots"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 0.3)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0.08, 0)
	list.Parent = holder
	for index = 1, 3 do
		local dot = Instance.new("Frame")
		dot.Name = `Dot{index}`
		dot.LayoutOrder = index
		dot.BackgroundColor3 = Kit.WHITE
		dot.Size = UDim2.fromScale(0.22, 0.22 / 0.3)
		Kit.corner(dot, UDim.new(0.5, 0))
		Kit.stroke(dot, 3)
		dot.Parent = holder
	end
	holder.Parent = box
end

local function line(name: string, parent: Instance, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.Size = UDim2.fromOffset(0, 0)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, GAP)
	list.Parent = frame
	frame.Parent = parent
	return frame
end

function SideButtons.build(root: Instance, open: (window: string) -> ())
	local frame = Instance.new("Frame")
	frame.Name = "SideButtons"
	TextRoom.hold(frame, true) -- (bigTextTrue, issue 4512) the words stand on the pictures: grown they hid half of each
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromOffset(EDGE.X, EDGE.Y)
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.Size = UDim2.fromOffset(0, 0)
	frame.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = frame
	local stack = Instance.new("UIListLayout")
	stack.FillDirection = Enum.FillDirection.Vertical
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, CAPTION_ROOM + 6)
	stack.Parent = frame
	-- room under the buttons for their captions
	local pad = Instance.new("UIPadding")
	pad.Name = "CaptionRoom"
	pad.PaddingBottom = UDim.new(0, CAPTION_ROOM)
	pad.Parent = frame
	captionRoom = pad
	frame.Parent = root
	if root:IsA("GuiObject") then
		BoostSpot.build(root :: GuiObject) -- (boostBeside) the coin boost button's holder beside the coin pill
		OfferStack.build(root :: GuiObject) -- (phoneMenu) the offer tiles' holder at the right
	end
	lines = { line("Top", frame, 1), line("Bottom", frame, 2), line("Third", frame, 3) }
	lines[3].Visible = false
	-- (hudQuick) the pills in Roblox's top bar row: their own ScreenGui that ignores the top inset, as HUD/WalkButton
	local hudGui = root:FindFirstAncestorOfClass("ScreenGui")
	local pillGui = Instance.new("ScreenGui")
	pillGui.Name = "TopPills"
	pillGui.ResetOnSpawn = false
	pillGui.IgnoreGuiInset = true
	pillGui.DisplayOrder = if hudGui then hudGui.DisplayOrder else 0
	local holder = Instance.new("Frame")
	holder.Name = "Pills"
	TextRoom.hold(holder, true)
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.AutomaticSize = Enum.AutomaticSize.X
	holder.Size = UDim2.fromOffset(0, PILL_H)
	holder.Visible = false
	local pillList = Instance.new("UIListLayout")
	pillList.FillDirection = Enum.FillDirection.Horizontal
	pillList.SortOrder = Enum.SortOrder.LayoutOrder
	pillList.VerticalAlignment = Enum.VerticalAlignment.Center
	pillList.Padding = UDim.new(0, PILL_GAP)
	pillList.Parent = holder
	holder.Parent = pillGui
	pillGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	pills = holder

	-- the More tray (switch hudTidy): a cream panel beside the grid with the "more" buttons
	local panel = Instance.new("Frame")
	panel.Name = "MoreTray"
	TextRoom.hold(panel, true)
	panel.BackgroundColor3 = Kit.CREAM
	panel.Size = UDim2.fromOffset(0, 0) -- set in redraw from the buttons it holds
	panel.Visible = false
	Kit.corner(panel, UDim.new(0, 24))
	local panelEdge = Kit.stroke(panel, 4)
	panelEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local panelScale = Instance.new("UIScale")
	panelScale.Name = "HudScale"
	panelScale.Parent = panel
	-- a grid, so on a narrow phone the tray takes a second line instead of running under the coins (issue 1598)
	local panelGrid = Instance.new("UIGridLayout")
	panelGrid.FillDirection = Enum.FillDirection.Horizontal
	panelGrid.SortOrder = Enum.SortOrder.LayoutOrder
	panelGrid.CellSize = UDim2.fromOffset(SIZE_FULL, SIZE_FULL)
	panelGrid.CellPadding = UDim2.fromOffset(GAP, GAP + CAPTION_ROOM)
	panelGrid.Parent = panel
	trayGrid = panelGrid
	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingLeft, panelPad.PaddingRight = UDim.new(0, TRAY_PAD), UDim.new(0, TRAY_PAD)
	panelPad.PaddingTop, panelPad.PaddingBottom =
		UDim.new(0, TRAY_PAD), UDim.new(0, TRAY_PAD + CAPTION_ROOM)
	panelPad.Parent = panel
	panel.Parent = root
	tray, trayScale = panel, panelScale

	for index, spec in SideButtons.BUTTONS do
		local entry = tile(spec, lines[1], index)
		entry.button.Activated:Connect(function()
			if trayOpen then
				trayOpen = false
				redraw()
			end
			local instead = tapped[spec.window]
			if instead then
				instead()
				return
			end
			open(spec.window)
		end)
		table.insert(buttons, entry)
	end
	local moreEntry = tile(MORE_SPEC, lines[1], #SideButtons.BUTTONS + 1)
	dots(moreEntry.iconBox)
	moreEntry.button.Visible = false
	moreEntry.button:SetAttribute("Says", "More buttons")
	local arrowMark = Kit.outlined("Arrow", moreEntry.iconBox) -- (moreArrow) the big arrow
	arrowMark.AutomaticSize = Enum.AutomaticSize.None
	arrowMark.Size = UDim2.fromScale(1, 1)
	arrowMark.TextScaled = true
	arrowMark.Text = ARROW_OUT
	arrowMark.Visible = false
	moreEntry.button.Activated:Connect(function()
		trayOpen = not trayOpen
		if trayOpen and firstMore and LiveFlags.isOn(ARROW_FLAG) then
			firstMore = false
			for _, listener in openedListeners do
				task.spawn(listener)
			end
		end
		redraw()
	end)
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -6, 0, 6)
	dot.Size = UDim2.fromOffset(18, 18)
	dot.BackgroundColor3 = Color3.fromHex("FF5A7A")
	dot.Visible = false
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 3)
	local mark = Instance.new("TextLabel") -- (crateMenu) "!" when a tray button holds an alert
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.Size = UDim2.fromScale(1, 1)
	mark.Font = Kit.FONT
	mark.Text = "!"
	mark.TextColor3 = Kit.WHITE
	mark.TextSize = 20
	mark.Visible = false
	mark.Parent = dot
	dot.Parent = moreEntry.button
	more, moreDot = moreEntry, dot

	row, rowScale = frame, scale
	-- (joinFast, issue 3997) note a first-wash mark that reads false: the session of a player who has yet to wash.
	-- A mark taken away (firstCalm turned off) starts over.
	local function noteUnwashed()
		local washed = Players.LocalPlayer:GetAttribute(SettledRules.WASHED_ATTRIBUTE)
		if washed == false then
			unwashedSeen = true
		elseif washed == nil then
			unwashedSeen = false
		end
	end
	Players.LocalPlayer
		:GetAttributeChangedSignal(SettledRules.WASHED_ATTRIBUTE)
		:Connect(noteUnwashed)
	noteUnwashed()
	SideButtons.onChanged(redraw)
	OfferStack.onMoved(
		function(rested: boolean) -- (offerBeside) the menu's one line leaves the offers their place
			local again = refit
			if again and quickOn() then
				again(rested)
			end
		end
	)
	PictureReady.onChanged(function() -- (hudReady) the pictures are in, or the wait is over
		for _, look in covers do
			look()
		end
		redraw()
	end)
	Comfort.onTextScaleChanged(redraw) -- (bigTextTrue, issue 4512) the price tag's place and the gaps between words
	HudSize.onChanged(redraw) -- (hudSize) the player's pick, or the switch
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

-- (hudStaged) The buttons that would show now, in the quick menu's order: the reveal's order.
local function stageOrder(): { string }
	local entries = table.clone(buttons)
	table.sort(entries, function(a, b)
		return quickOrder(a) < quickOrder(b)
	end)
	local order = {}
	for _, entry in entries do
		local at = place(entry.spec)
		if at ~= "none" and at ~= "more" and shown(entry.spec, true) then
			table.insert(order, entry.spec.window)
		end
	end
	return order
end

-- (hudStaged) One button arrives, then the next STEP seconds later; once all are in, staging ends with the offers.
local function stageStep()
	if not stage.live or not stage.started then
		return
	end
	local order = stageOrder()
	local nextUp = if stage.allIn then nil else HudStagedRules.nextUp(stage, order)
	if nextUp then
		stage.revealed[nextUp] = true
		redraw()
		task.delay(HudStagedRules.STEP, stageStep)
		return
	end
	stage.allIn = true
	if HudStagedRules.done(stage, order) then
		stage.live = false
	end
	if starterAd then
		starterAd.setAside(aside or calm or offersHeld())
	end
	redraw()
end

-- (hudStaged) Suds's naming card closed ("Open the spa!"), or START_CAP passed: the buttons start arriving.
function SideButtons.stageGo()
	if stage.live and not stage.started then
		stage.started = true
		stageStep()
	end
end

-- (hudStaged) A customer's recap card closed: the offers may show.
function SideButtons.customerDone()
	if stage.live and not stage.offersReady then
		stage.offersReady = true
		if stage.started then
			if stage.allIn then
				stageStep()
			end
		else
			SideButtons.stageGo()
		end
	end
end

return SideButtons
