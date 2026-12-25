--!nocheck
-- BellQuiet (issue 4585, switch bellQuiet; Derek 2026-12-25: "remove the bell pop-ups from washes"). A wash ends with
-- its recap card up and the bells grow twice, then the card closes. Fails (a script error, which the gate counts) when
-- the bells "+N" chip shows under the card or after it. The other bells switches are on, as in dev and live.
local h = ...

local Recap = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap")
local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")

local function noChip(when: string)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui:FindFirstChild("BellPop", true) then
		error(`BellQuiet: the bells chip shows {when}`)
	end
end

local function bells(n: number)
	local pill = BellViewRules.pill(true, true, n, 350, true, false)
	h.UI.setBells(
		pill,
		{ bells = pill.text, gift = true, rows = BellViewRules.rows({}, n), presents = {} }
	)
end

return {
	scenes = {
		{
			"BellQuiet",
			function()
				for _, name in
					{
						"christmasEvent",
						"hudDeclutter",
						"bellWait",
						"bellBeside",
						"recapCard",
						"recapCalm",
						"recapMiddle",
						"bellQuiet",
					}
				do
					h.flag(name, true)
				end
				workspace:SetAttribute("ChristmasOn", true)
				h.hud(true)
				h.UI.setToolRow(nil)
				Recap.close()
				h.UIShim.advance(3) -- a chip left by the scene before fades
				bells(20000)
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
				h.UIShim.advance(1) -- past BellWaitRules.BEAT
				noChip("while the recap card is open")
				Recap.close()
				h.UIShim.advance(0.6) -- the wait loop's step and BellWaitRules.AFTER
				noChip("after the recap card closed")
				bells(20900)
				bells(21350)
				h.UIShim.advance(1)
				noChip("with no recap")
			end,
		},
	},
}
