--!nocheck
-- PadClaim (issue 4379, switch padClaim): on a controller a finished Main Quest's Claim shows the select button's
-- picture, that button rings the card, the picture turns to A, the press claims and lets the ring go; a second press
-- of the select button goes on to the menu. PadClaimWaits fails when the pill has no button picture or it does not
-- fit, PadClaimRing when the ring lands on Shop or stays after the Claim, PadClaimTouch when a phone sees any of it.
local h = ...

local GuiService = game:GetService("GuiService")
local PadMenu = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadMenu")
local QuestTracker =
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.QuestTracker")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function piece(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local root = gui:FindFirstChild("QuestTracker", true)
	return root and root:FindFirstChild(name, true)
end

local function open(pad)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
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
			"goalPath",
			"goalCardFill",
			"goalAutoClaim",
			"questTapClaim",
			"gamepadNav",
			"padMenu",
			"padClear",
			"padClaim",
		}
	do
		h.flag(name, true)
	end
	GuiService.SelectedObject = nil
	gamepad(pad)
	h.hud(true)
	h.UI.setCoins(1250)
	h.UI.setGuide(nil)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	for index, step in GuideRules.PATH do
		if step.id == "wash20" then
			h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + index, 20, false, true))
		end
	end
	h.UIShim.advance(1)
	PadMenu.sync()
end

local function key(code, what)
	local button, found = piece("GoalButton"), piece("ClaimKey")
	if button == nil or button.Text ~= "Claim" then
		error("padClaim: a finished quest shows no Claim", 0)
	end
	if found == nil then
		error("padClaim: the Claim shows no controller button " .. what, 0)
	end
	local PadKey = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadKey")
	if found.Disc.Text ~= PadKey.letter(code) then
		error(`padClaim: the Claim shows {found.Disc.Text} {what}`, 0)
	end
	local left, right = found.AbsolutePosition.X, found.AbsolutePosition.X + found.AbsoluteSize.X
	local start, stop = button.AbsolutePosition.X, button.AbsolutePosition.X + button.AbsoluteSize.X
	local pad = button:FindFirstChildOfClass("UIPadding").PaddingRight.Offset
		* piece("Card").AbsoluteSize.X
		/ 256
	if left < start - 1 or right > stop - pad - button.TextBounds.X + 1 then
		error("padClaim: the button's picture sits on the word Claim or leaves the pill", 0)
	end
end

return {
	scenes = {
		{
			"PadClaimWaits",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					return -- (issue 4575) dev's state: quests pay by themselves, so there is no Claim to tap
				end
				open(true)
				key(Enum.KeyCode.ButtonSelect, "before the ring")
			end,
		},
		{
			"PadClaimRing",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					return -- (issue 4575) dev's state: quests pay by themselves, so there is no Claim to tap
				end
				open(true)
				local asked = 0
				QuestTracker.onGuidePress(function(kind)
					asked += if kind == "claim" then 1 else 0
				end)
				local tap = piece("StartedTap")
				PadMenu.press()
				if GuiService.SelectedObject ~= tap then
					error("padClaim: the select button does not ring the quest card", 0)
				end
				h.UIShim.advance(0.2)
				key(Enum.KeyCode.ButtonA, "with the card ringed")
				PadMenu.press()
				if GuiService.SelectedObject ~= PadMenu.first() then
					error("padClaim: a second press does not go on to the menu", 0)
				end
				PadMenu.press()
				PadMenu.press()
				h.UIShim.fire(h.UIShim.eventOf(tap, "Activated"))
				if asked ~= 1 then
					error(`padClaim: the press asked for {asked} claims`, 0)
				end
				if GuiService.SelectedObject ~= nil then
					error(
						"padClaim: the ring stays on the card after the Claim, so the stick cannot walk",
						0
					)
				end
				h.UIShim.advance(0.2)
				if piece("ClaimKey") ~= nil then
					error("padClaim: the button's picture stays after the Claim", 0)
				end
				gamepad(false)
			end,
		},
		{
			"PadClaimTouch",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					return -- (issue 4575) dev's state: quests pay by themselves, so there is no Claim to tap
				end
				open(false)
				if piece("ClaimKey") ~= nil or not piece("ClaimCoin").Visible then
					error("padClaim: a player with no controller sees its button on the Claim", 0)
				end
			end,
		},
	},
}
