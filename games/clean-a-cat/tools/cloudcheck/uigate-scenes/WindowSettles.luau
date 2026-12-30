--!nocheck
-- WindowSettles (issue 5085, switch settleLoop): placing a window resizes the very pieces whose resize places it. On
-- live 126 a Windows computer went round in that loop until Roblox stopped it ("Maximum event re-entrancy depth
-- exceeded", Window.luau). The gate's layout does not fire signals inside each other as Roblox does, so the scene does:
-- each placement (Window.avoid is asked once in each) fires the piece's resize signal again, up to MOST deep. It
-- fails when a resize signal places the window inside a placement it started itself.
local h = ...

local MOST = 20

return {
	scenes = {
		{
			"WindowSettles",
			function()
				h.hud(true)
				h.flag("settleLoop", true)
				h.flag("tabFrameFirst", true)
				local Window =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window")
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local card
				for _, piece in gui:GetDescendants() do
					local holder = piece.Name == "Settings" and piece:FindFirstChild("Holder")
					card = card or (holder and holder:FindFirstChild("Card"))
				end
				local stack = card:FindFirstChild("Band", true).Parent
				local size, avoid = card.Size, Window.avoid
				local wrong = {}
				for name, piece in { card = card, stack = stack } do
					-- a card held at its tab group's frame: only then is what it holds listened to
					card.Size = UDim2.fromOffset(size.X.Offset, math.max(size.Y.Offset, 100))
					local resized = piece:GetPropertyChangedSignal("AbsoluteSize")
					local depth, deepest, runs = 0, 0, 0
					Window.avoid = function()
						runs += 1
						depth += 1
						deepest = math.max(deepest, depth)
						if depth < MOST then
							card.Size = UDim2.fromOffset(size.X.Offset, 100 + runs)
							h.UIShim.fire(resized)
						end
						depth -= 1
						return avoid()
					end
					h.UIShim.fire(resized)
					Window.avoid = avoid
					if runs == 0 then
						table.insert(wrong, `the {name}'s resize never placed the window`)
					elseif deepest > 1 then
						table.insert(wrong, `the {name}'s resize placed the window {deepest} deep`)
					end
				end
				card.Size = size
				h.UIShim.advance(0.5)
				if #wrong > 0 then
					error("WindowSettles: " .. table.concat(wrong, ", "))
				end
			end,
		},
	},
}
