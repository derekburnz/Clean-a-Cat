--!nocheck
-- BellWait (issue 3507, switch bellWait; Derek 2026-12-17: the bells "+N" chip showed right after the wash and sat
-- under the recap card). Each scene opens a customer's recap card, then the bells grow twice, as a wash pays.
-- BellWaitUnder fails (a script error, which the gate counts) when the chip shows while the card is open.
-- BellWaitAfter closes the card and fails when no chip with every held bell (both gains, "+450" or more) shows after it.
local h = ...

local Recap = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap")
local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")

local function chip()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "BellPop" and piece:IsA("GuiObject") and piece.Visible then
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

local function washEnds()
	-- (issue 4585) bellQuiet hides the chip this scene checks; h.flag cannot turn off a switch dev's state pins
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_bellQuiet", false)
	for _, name in
		{ "christmasEvent", "hudDeclutter", "bellWait", "recapCard", "recapCalm", "recapMiddle" }
	do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	h.hud(true)
	h.UI.setToolRow(nil)
	-- a card left by the scene before (its bells still wait for it) closes first, and those bells show and fade
	Recap.close()
	h.UIShim.advance(3)
	-- counts above the 12,345 that Scenes.close sets in dev's switch state, so the step back down is no gain
	bells(19999)
	bells(20000)
	-- in dev's state the first count is itself a gain: with the second its own chip comes and fades before the wash ends
	h.UIShim.advance(3)
	h.UI.showRecap({
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 2,
		bonus = 0,
		stars = 2,
		score = 2,
		isNew = false,
		full = true,
		arrived = 1,
	})
	bells(20150)
	bells(20450)
	h.UIShim.advance(1) -- past the beat; without the switch the chip would still show now (it holds 1.2 s)
	if chip() then
		error("BellWait: the bells chip shows while the recap card is open")
	end
end

return {
	scenes = {
		{
			"BellWaitUnder",
			function()
				washEnds()
			end,
		},
		{
			"BellWaitAfter",
			function()
				washEnds()
				Recap.close()
				h.UIShim.advance(0.6) -- the wait loop's step and BellWaitRules.AFTER
				local shown = chip()
				if shown == nil then
					error("BellWait: no bells chip after the recap card closed")
				end
				local gain = shown:FindFirstChild("Gain")
				-- +450 or more: a lone gain from before the wash (one short of a chip) rides along
				local n = gain and tonumber((string.gsub(gain.Text, "^%+", "")))
				if n == nil or n < 450 then
					error(
						`BellWait: the chip after the recap says {gain and gain.Text or "nothing"}, not +450 or more`
					)
				end
			end,
		},
	},
}
