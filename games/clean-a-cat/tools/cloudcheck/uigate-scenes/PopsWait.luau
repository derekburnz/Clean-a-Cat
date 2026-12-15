--!nocheck
-- PopsWait (issue 3193, switch popsWait): a crate's reward popup waits while the wash loop is under way (a cat in the
-- arms, the wash screen and the moment after it), shows once the player stands free and stays until tapped. Each
-- scene fails (a script error, which the gate counts) when the popup is up too early, never comes or closes itself.
local h = ...

local carrying = false

local function switches()
	for _, name in { "popsWait", "rewardPop", "toastCards", "recapCalm" } do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setCoins(1250)
	-- the carry's part of the look, as AskController gives it: tub, arms, fetch, walk
	h.UI.setPopLook(function()
		return false, carrying, false, carrying
	end)
end

local function crate()
	h.UI.toast("Sherbet left you a crate! Tap it to open", "info", "Sherbet")
end

return {
	scenes = {
		{
			"PopsWaitWalk",
			function()
				switches()
				carrying = true -- the Next cat walk, the cat in the arms
				crate()
				h.UIShim.advance(3)
				if h.UI.popShown() then
					error("popsWait: the crate popup is up during the Next cat walk")
				end
				if h.UI.popsHeld() ~= 1 then
					error("popsWait: the crate popup was not kept for later")
				end
				carrying = false -- the player stands free
				h.UIShim.advance(2)
				if not h.UI.popShown() then
					error("popsWait: the crate popup never showed once the player stood free")
				end
				h.UIShim.advance(8)
				if not h.UI.popShown() then
					error("popsWait: the crate popup closed by itself")
				end
			end,
		},
		{
			"PopsWaitWash",
			function()
				switches()
				carrying = false
				crate()
				h.UIShim.advance(0.5)
				if not h.UI.popShown() then
					error("popsWait: the crate popup did not show to a free player")
				end
				h.UI.setWashFocus(true) -- a wash starts under it
				h.UIShim.advance(5)
				if h.UI.popShown() or h.UI.popsHeld() ~= 1 then
					error("popsWait: the wash did not put the crate popup aside")
				end
				h.UI.setWashFocus(false)
				h.UIShim.advance(3)
				if h.UI.popShown() then
					error("popsWait: the crate popup is up in the moment after the wash")
				end
				h.UIShim.advance(4)
				if not h.UI.popShown() then
					error("popsWait: the crate popup never came back after the wash")
				end
			end,
		},
	},
	close = function()
		carrying = false
		h.UI.setWashFocus(false)
		h.UI.closePop()
		h.UI.setPopLook(function()
			return false, false, false, false
		end)
	end,
}
