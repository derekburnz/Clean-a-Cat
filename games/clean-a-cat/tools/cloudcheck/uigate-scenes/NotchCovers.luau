--!nocheck
-- NotchCovers (issue 2275): the full screen covers reach every edge of the screen, the notch strips too. On the
-- notchphone size (uigate-checks.mjs, 47 px out of the safe area at each side) a cover kept to the safe area left a bar
-- at each side; this fails when a cover's box is short of the screen at any edge, at
-- every size. The notch check itself (nothing pressable in the strips) runs on every scene at that size.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."

-- fails when `piece` (a cover) is short of the whole screen
local function mustFill(piece, what)
	if piece == nil then
		error(`NotchCovers: no {what} to measure`)
		return
	end
	local width, height, inset = h.UIShim.screen()
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	-- AbsolutePosition counts from under Roblox's top bar, even in a gui that ignores it (ui CONTEXT, Known traps)
	local top = at.Y + inset
	local short = math.max(at.X, top, width - (at.X + size.X), height - (top + size.Y))
	if short > 0.5 then
		-- an error, not a warning, so the gate fails (uigate-checks.mjs gates 'error')
		error(`NotchCovers: {what} stops {math.floor(short + 0.5)} px short of the screen edge`)
	end
end

local function playerGui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

return {
	scenes = {
		-- the bubble wipe into the wash screen and back, held at the moment it covers the screen
		{
			"NotchCoverBubbleWipe",
			function()
				h.hud(true)
				local wipe = h.UIShim.require(CLIENT .. "Effects.BubbleWipe")
				wipe.play(function() end)
				h.UIShim.advance(wipe.COVER - 0.02)
				local gui = playerGui():FindFirstChild("CleanACat_Fx_BubbleWipe")
				mustFill(gui and gui:FindFirstChild("Fill"), "the bubble wipe's fill")
			end,
		},
		-- the pet roll over the screen: its dim and its cream band run edge to edge
		{
			"NotchCoverPetRoll",
			function()
				h.hud(true)
				local roll = h.UIShim.require(CLIENT .. "UI.PetRoll")
				local strip = {}
				for index = 1, 30 do -- RollRules.CARDS, landing on RollRules.LAND (26)
					strip[index] = if index % 2 == 0 then "Clover" else "Glitch"
				end
				roll.play(strip, true, function() end)
				h.UIShim.advance(0.2)
				local gui = playerGui():FindFirstChild("CleanACat_PetRoll")
				local dim = gui and gui:FindFirstChild("PetRoll")
				mustFill(dim, "the pet roll's dim")
				local band = dim and dim:FindFirstChild("Band")
				if band then
					local width = h.UIShim.screen()
					if band.AbsolutePosition.X > 0.5 or band.AbsoluteSize.X < width - 0.5 then
						error("NotchCovers: the pet roll's band stops short of the screen's sides")
					end
				end
			end,
		},
		-- the reward card's dim, behind a pet won
		{
			"NotchCoverRewardPop",
			function()
				h.hud(true)
				h.flag("toastCards", true)
				h.flag("rewardPop", true)
				h.flag("petCard", true)
				h.UI.setCoins(1240)
				h.UI.toast("You got Dragon! Epic, +12% when it sits beside you or a helper", "info")
				h.UIShim.advance(0.3)
				local gui = playerGui():FindFirstChild("RewardPopLayer")
				mustFill(gui and gui:FindFirstChild("RewardPop"), "the reward card's dim")
			end,
		},
	},
}
