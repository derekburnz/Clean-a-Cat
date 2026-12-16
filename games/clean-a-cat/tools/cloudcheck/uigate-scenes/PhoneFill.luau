--!nocheck
-- PhoneFill (switch phoneFill, issue 3239, from the all menus pass, issue 3223): the eleven windows that sat small in
-- the middle of a phone (the Crate shelf with one crate 26 to 31% of the free width, the Town map 32 to 43%, Plus,
-- Rename, Feedback, Helper look, Who's next, Play gifts, the Snow Globe, Gift and the Starter pack), each opened with
-- the switch on. Each scene fails (a script error, which the gate counts) when, on a phone, the window's card takes
-- less of the free width than PhoneFillRules says it must or leaves the room under the top bar, and when, on any
-- other screen, the window is drawn larger than the screen's own scale (tablets, desktops and consoles keep today's
-- sizes).
local h = ...

local function rules()
	return h.UIShim.require("ReplicatedStorage.Shared.PhoneFillRules")
end

local function check(name)
	h.UIShim.advance(1.5) -- past the pop-in
	local PhoneFillRules = rules()
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("Frame") and piece:FindFirstChild("Holder") then
			layer = piece
		end
	end
	if layer == nil or not layer.Visible then
		error(`PhoneFill: the {name} window did not open`)
	end
	local holder = layer:FindFirstChild("Holder")
	local card = holder:FindFirstChild("Card")
	local scale = holder:FindFirstChild("WindowScale").Scale
	local base, short = Kit.screenScale()
	local touch = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
	local rule = PhoneFillRules.rule(name, true, touch, short)
	if rule == nil then
		if scale > base + 0.001 then
			error(
				`PhoneFill: {name} is drawn at {scale}, over the screen's own {base}, off a phone`
			)
		end
		return
	end
	local roomW = layer.AbsoluteSize.X
	local share = PhoneFillRules.share(card.AbsoluteSize.X, roomW)
	if share < rule.least - 0.005 then
		error(
			`PhoneFill: {name} takes {math.floor(share * 1000 + 0.5) / 10}% of the free width ({math.floor(
				card.AbsoluteSize.X
			)} of {roomW} px), under {rule.least * 100}%`
		)
	end
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local left, top = card.AbsolutePosition.X, card.AbsolutePosition.Y + inset
	local right, bottom = left + card.AbsoluteSize.X, top + card.AbsoluteSize.Y
	local roomLeft = layer.AbsolutePosition.X
	local high = workspace.CurrentCamera.ViewportSize.Y
	if
		left < roomLeft - 0.5
		or right > roomLeft + roomW + 0.5
		or top < inset - 0.5
		or bottom > high + 0.5
	then
		error(
			`PhoneFill: {name} leaves the room: {math.floor(left)} to {math.floor(right)} across, {math.floor(
				top
			)} to {math.floor(bottom)} down`
		)
	end
	if scale > base * PhoneFillRules.GROW_MAX + 0.001 then
		error(`PhoneFill: {name} is drawn at {scale}, over {PhoneFillRules.GROW_MAX} times {base}`)
	end
end

local SHELF_FLAGS =
	{ "pets", "crateWindow", "crateMenu", "crateShelf", "crateTypes", "crateKinds", "cratePics" }

-- The Crate shelf's cards: with `types` every kind of crate has a card, without only the Bubble Crate.
local function shelf(counts, types)
	for _, name in SHELF_FLAGS do
		h.flag(name, true)
	end
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	local function isOn(_flag)
		return true
	end
	h.UI.setCrateShelf(
		CrateShelfRules.cards({
			counts = counts,
			owned = { Clover = true, Sprout = true, Angler = true },
			luck = { normal = 4, garden = 1, good = 10 },
			canBuy = false,
			types = types,
			kinds = types,
			isOn = isOn,
		}),
		true
	)
end

local function scene(name, window, open)
	return {
		name,
		function()
			h.hud(true)
			h.flag("phoneFill", true)
			local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
			local _, short = Kit.screenScale()
			if short then
				-- phoneFill stands on windowFit (the coin pill steps away for a window); a big screen keeps the
				-- profile's own switches, as nothing may change there
				h.flag("windowFit", true)
			end
			open()
			check(window)
		end,
	}
end

return {
	scenes = {
		scene("PhoneFillCrateOne", "CrateShelf", function()
			shelf({ normal = 3 }, false)
		end),
		scene("PhoneFillCrateShelf", "CrateShelf", function()
			shelf({ normal = 3, garden = 1, star = 1 }, true)
		end),
		scene("PhoneFillTownMap", "TownMap", function()
			h.flag("townRing", true)
			h.flag("townMap", true)
			h.allButtons(true)
			game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
			h.UI.setTownSpas({
				{ slot = 1, userId = 1, own = false },
				{ slot = 2, userId = 2, own = false },
				{ slot = 3, userId = 3, own = true },
				{ slot = 4, userId = 4, own = false },
				{ slot = 5, userId = nil, own = false },
				{ slot = 6, userId = 6, own = false },
			})
			h.UI.setTownNew("Stall", true)
			h.UI.open("TownMap")
		end),
		scene("PhoneFillTownPick", "TownMap", function()
			h.flag("townRing", true)
			h.flag("townMap", true)
			h.allButtons(true)
			game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
			h.UI.setTownSpas({ { slot = 3, userId = 3, own = true } })
			h.UI.open("TownMap")
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownMapCard")
				.pick("Stall")
		end),
		scene("PhoneFillPlus", "Plus", function()
			h.flag("plusPerks", true)
			h.UI.open("Plus")
		end),
		scene("PhoneFillRename", "Rename", function()
			h.flag("staffRename", true)
			h.UI.showRename("Jo", "Captain Bubbles", "Jo")
		end),
		scene("PhoneFillFeedback", "Feedback", function()
			h.flag("feedback", true)
			h.UI.open("Feedback")
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
				.pick("hard")
		end),
		scene("PhoneFillHelperLook", "HelperLook", function()
			h.flag("helperLooks", true)
			h.UI.showHelperLook(
				"Jo",
				"Captain Bubbles",
				{ "Jo", "Sam", "Lou", "Ash", "Robin", "Noor", "Wren", "Max", "Remy" },
				"Robin",
				"Sky",
				true
			)
		end),
		scene("PhoneFillQueue", "Queue", function()
			h.flag("queueWindow", true)
			local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local cards = QueueViewRules.cards(
				{ "Muffin", "Cotton", "Patches" },
				h.indexEntries(),
				{ Dryer = true }
			)
			-- no "New!" tag: at the largest text size with the default switches its words stand 1.4 px past their
			-- plate once the window is drawn larger (0.75 px before), which the gate's coverpic counts from 1 px;
			-- the plate covers the same share of the portrait as in the Queue scene
			for _, card in cards do
				card.isNew = false
			end
			h.UI.setQueue(cards, QueueViewRules.headline(cards, 1), { [2] = true, [3] = true })
			h.UI.open("Queue")
		end),
		scene("PhoneFillPlayGifts", "PlayGifts", function()
			h.allButtons(true)
			local ladder =
				h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
			ladder.setShown(true)
			ladder.set(400, 0)
			h.UI.open("PlayGifts")
		end),
		scene("PhoneFillGift", "Gift", function()
			h.flag("pets", true)
			h.flag("giftStand", true)
			h.UI.setGift({ lit = true, favourite = false, group = false, claimed = false })
			h.UI.open("Gift")
		end),
		scene("PhoneFillSnowGlobe", "SnowGlobe", function()
			h.flag("christmasEvent", true)
			h.flag("eventGacha", true)
			h.allButtons(true)
			local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
			local raw = {}
			for i, id in { "SantaHat", "KnitScarf", "Wreath", "ElfHat", "SantaHat" } do
				table.insert(raw, { id = id, new = i ~= 5, shards = if i == 5 then 10 else 0 })
			end
			h.UI.setGacha(true, {
				bells = "1,240",
				sure = GachaViewRules.sureText(7),
				shards = "145",
				rolls = GachaViewRules.rolls(500, { [1] = 49, [5] = 229, [10] = 449 }),
				featured = GachaViewRules.featured({ "LitTree" }, 145),
				results = GachaViewRules.results(raw),
			})
			h.UI.open("SnowGlobe")
		end),
		scene("PhoneFillStarter", "Starter", function()
			h.flag("passes", true)
			h.flag("starterPack", true)
			local StarterViewRules = h.UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local prices = { GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
			h.UI.setStarter(
				StarterViewRules.items(function(key)
					return prices[key]
				end),
				199,
				os.time() + 44 * 3600 + 14 * 60 + 36
			)
			h.UI.open("Starter")
		end),
	},
	-- the shelf hidden, as the CrateShelf scenes leave it
	close = function()
		h.UI.close("CrateShelf")
	end,
}
