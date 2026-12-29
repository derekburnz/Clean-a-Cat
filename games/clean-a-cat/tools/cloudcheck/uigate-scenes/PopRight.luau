--!nocheck
-- PopRight (issue 3892, switch popRight): the first crate's popup goes when the crate window opens and never comes up
-- over an open one; a crate popup shows that crate's own picture; the pet card is solid; the CatPass level toast has
-- its ticket.
local h = ...

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"toastCards",
	"rewardPop",
	"rewardBurst",
	"petCard",
	"popRight",
}
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."

local function start()
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_crateNotes", false) -- (issue 5137) no crate pops up with it
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.hud(true)
end

local function cards()
	return h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules").cards({
		counts = { normal = 1 },
		owned = {},
		types = true,
		kinds = true,
	})
end

local function pop()
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local layer = gui:FindFirstChild("RewardPopLayer")
	return layer and layer:FindFirstChild("RewardPop")
end

local function shows(back, icon)
	local Icons = h.UIShim.require(CLIENT .. "UI.HUD.Icons")
	for _, piece in back:GetDescendants() do
		if piece:IsA("ImageLabel") and piece.Image == Icons.IMAGES[icon] then
			return true
		end
	end
	return false
end

return {
	scenes = {
		{
			"PopRightCrateOpen",
			function()
				start()
				local ToastRules = h.UIShim.require("ReplicatedStorage.Shared.ToastRules")
				h.UI.toast(ToastRules.FIRST_CRATE, "info", "CrateBubble")
				h.UIShim.advance(0.6)
				assert(pop(), "PopRight: the first crate's popup did not show with no window open")
				h.UI.setCrateShelf(cards(), true)
				h.UIShim.advance(0.8)
				assert(h.UI.isOpen("CrateShelf"), "PopRight: the Crates window did not open")
				assert(pop() == nil, "PopRight: the popup stayed over the crate window")
				h.UI.toast(ToastRules.FIRST_CRATE, "info", "CrateBubble")
				h.UIShim.advance(0.6)
				assert(pop() == nil, "PopRight: the popup came up over the crate window")
			end,
		},
		{
			"PopRightRoyal",
			function()
				start()
				h.UI.close("CrateShelf")
				h.UI.toast("You got a Royal Crate!", "info")
				h.UIShim.advance(1.2)
				local back = pop()
				assert(back, "PopRight: no popup for a Royal Crate")
				assert(
					shows(back, "CrateRoyal"),
					"PopRight: the Royal Crate's popup shows another crate"
				)
				h.UIShim.advance(6)
			end,
		},
		{
			"PopRightPetCard",
			function()
				start()
				local RewardPop = h.UIShim.require(CLIENT .. "UI.RewardPop")
				h.UI.toast("You got Clover! Common, +5% on your tips", "info")
				h.UIShim.advance(1.2)
				local back = pop()
				assert(back, "PopRight: no pet card")
				local stack = back:FindFirstChild("Stack")
				assert(stack.BackgroundTransparency == 0, "PopRight: the pet card is see through")
				assert(RewardPop.openedKind == nil or type(RewardPop.openedKind) == "string")
			end,
		},
		{
			"PopRightLevelToast",
			function()
				start()
				local ToastCard = h.UIShim.require(CLIENT .. "UI.ToastCard")
				local picture =
					ToastCard.pictureOf("CatPass level 1! A reward waits.", "CatPassTicket")
				assert(
					picture and picture.name == "CatPassTicket",
					"PopRight: the level toast has no picture"
				)
				assert(
					ToastCard.pictureOf("Hello there", "NoSuchIcon") == nil,
					"PopRight: an unknown icon draws a stand-in"
				)
			end,
		},
	},
}
