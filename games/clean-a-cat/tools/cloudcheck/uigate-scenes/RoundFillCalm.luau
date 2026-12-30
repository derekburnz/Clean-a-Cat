--!nocheck
-- RoundFillCalm (issue 3881, switch barRound): a bar's resize signal only asks for a refit of its fill. Setting the
-- fill inside the signal looped in Studio ("Maximum event re-entrancy depth exceeded" as the CatPass opened at PC
-- size). The gate's layout does not fire signals inside each other as Roblox does, so the scene fires the signal by
-- hand: it fails (a script error) when the fill changes inside the signal, or when it does not have the bar's new
-- round end after it.
local h = ...

return {
	scenes = {
		{
			"RoundFillCalm",
			function()
				h.flag("barRound", true)
				local UI = "StarterPlayer.StarterPlayerScripts.Client.UI."
				local RoundFill = h.UIShim.require(UI .. "RoundFill")
				local BarRoundRules = h.UIShim.require("ReplicatedStorage.Shared.BarRoundRules")
				local gui = Instance.new("ScreenGui")
				gui.Name = "RoundFillCalm"
				gui.Parent = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local bar = Instance.new("Frame")
				bar.Size = UDim2.fromOffset(200, 20)
				bar.Position = UDim2.fromOffset(100, 100)
				bar.Parent = gui
				local fill = Instance.new("Frame")
				fill.Parent = bar
				RoundFill.set(fill, 0.25)
				h.UIShim.advance(0.1)
				local before = fill.Size.X.Scale
				local resized = bar:GetPropertyChangedSignal("AbsoluteSize")
				bar.Size = UDim2.fromOffset(80, 20)
				for _ = 1, 3 do
					h.UIShim.fire(resized)
				end
				local during = fill.Size.X.Scale
				h.UIShim.advance(0.1)
				local after = fill.Size.X.Scale
				gui:Destroy()
				if math.abs(before - BarRoundRules.width(0.25, 20 / 200, true)) > 0.001 then
					error(`RoundFillCalm: the fill starts at {before} of its bar`)
				end
				if during ~= before then
					error("RoundFillCalm: the fill was set inside the bar's resize signal")
				end
				if math.abs(after - BarRoundRules.width(0.25, 20 / 80, true)) > 0.001 then
					error(`RoundFillCalm: the fill is {after} of its bar after the resize`)
				end
			end,
		},
	},
}
