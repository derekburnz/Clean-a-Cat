--!nocheck
-- GiftLead (issue 4726, switch giftLead): on the quest "Open a play gift" the goal arrow leads with no Go tap, played
-- by GuideController's own look. Each scene fails (a script error) on a miss.
--   GiftLeadHud     no arrow while no gift is ready, then the arrow on the HUD's button for the gifts; no window opens
--   GiftLeadClaim   inside the window it is on Claim, and it goes once the quest is done
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Ladder = h.UIShim.require(CLIENT .. "UI.PlayGiftLadder")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local PlayGiftRules = h.UIShim.require(SHARED .. "PlayGiftRules")
local Rules = h.UIShim.require(SHARED .. "GiftLeadRules")
local player = game:GetService("Players").LocalPlayer

local ON = {
	"guideGo",
	"goArrow",
	"goAfford",
	"arrowHold",
	"arrowGate",
	"arrowClear",
	"playGifts",
	"playGiftSteps",
	"goPlayGift",
	"giftBoard",
	"giftTop",
	"claimAll",
	"windowFit",
	"hudQuick",
	"goalPath",
	"goalVariety",
	"spaSupplies",
	"shampooGoal",
	"shampooEarly",
	"visitorGoalGone",
}

local function look()
	Guide.check()
	h.UIShim.advance(0.3)
	Guide.check()
end

-- the play clock reads `seconds`, as PlayGiftService and PlayGiftController would have it
local function clock(seconds)
	player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, workspace:GetServerTimeNow() - seconds)
	player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, 0)
	Ladder.setShown(true)
	Ladder.set(seconds, 0)
	look()
end

local function start()
	h.allButtons(true)
	for _, name in ON do
		h.flag(name, true)
	end
	h.flag(Rules.FLAG, true)
	h.UIShim.require(CLIENT .. "UI.HUD.SideButtons").setOffered("PlayGifts", true)
	GuideArrow.point(nil)
	for place = GuideRules.VARIETY_BASE + 1, GuideRules.VARIETY_BASE + 10 do
		local step = GuideRules.stepNow(place, LiveFlags.isOn)
		if step and step.id == Rules.STEP then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, place)
		end
	end
	assert(player:GetAttribute(GuideRules.AT_ATTRIBUTE), "GiftLead: no play gift quest")
	clock(5)
end

local function onHud()
	local button = h.UI.sideButton("PlayGifts")
	assert(button and button.Visible, "GiftLead: no gifts button on the HUD")
	assert(GuideArrow.pointed() == button, "GiftLead: no arrow on the gifts button")
end

local function finish()
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
	Guide.check()
	GuideArrow.point(nil)
	player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, nil)
	player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, nil)
	h.flag(Rules.FLAG, false)
end

return {
	scenes = {
		{
			"GiftLeadHud",
			function()
				start()
				assert(GuideArrow.pointed() == nil, "GiftLead: an arrow with no gift ready")
				clock(70)
				onHud()
				assert(not h.UI.isOpen("PlayGifts"), "GiftLead: the window opened by itself")
				h.flag(Rules.FLAG, false)
				player:SetAttribute(GuideRules.READY_ATTRIBUTE, true) -- the quest done: the arrow goes
				look()
				assert(GuideArrow.pointed() == nil, "GiftLead: the arrow stayed after the quest")
				player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
				look()
				if not LiveFlags.isOn(Rules.FLAG) then -- dev's switch state holds it on
					assert(GuideArrow.pointed() == nil, "GiftLead: it leads with the switch off")
				end
				h.flag(Rules.FLAG, true)
				look()
				onHud()
			end,
		},
		{
			"GiftLeadClaim",
			function()
				start()
				clock(70)
				h.UI.open("PlayGifts")
				look()
				local lit = GuideArrow.pointed()
				assert(lit and lit.Name == "Claim", "GiftLead: no arrow on Claim in the window")
				h.flag("giftTop", false)
				h.flag("claimAll", false)
				Ladder.set(71, 0)
				look()
				if not LiveFlags.isOn("giftTop") then -- dev's switch state holds it on
					local card = GuideArrow.pointed()
					assert(card and card ~= lit, "GiftLead: no arrow on the ready gift's card")
				end
				h.flag("giftTop", true)
				h.flag("claimAll", true)
				Ladder.set(72, 0)
				look()
				assert(GuideArrow.pointed() == lit, "GiftLead: the arrow left Claim")
			end,
		},
	},
	close = finish,
}
