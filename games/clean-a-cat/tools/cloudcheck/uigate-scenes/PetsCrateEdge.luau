--!nocheck
-- PetsCrateEdge (issue 2861): the Pets window with no pets yet and three crates to open, as the UI QA pass saw it in
-- Studio on a Galaxy A06 (705 x 338): the crates card sat 2 px from the window's left edge, against the window's
-- normal padding. The scene fails (a script error) when the crates card sits closer than 14 design px to the card's
-- left edge (its padding and some room, so the two outlines read apart), or when it cannot find that card: until
-- issue 4457 it looked for "Pets" anywhere, met the HUD's button of that name first and measured nothing at any size.
local h = ...

local function edge()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root:FindFirstChild("Pets") -- the window; the HUD's own Pets button sits deeper
	if layer == nil or not layer.Visible then
		return nil
	end
	local card = layer:FindFirstChild("Card", true)
	local crates = layer:FindFirstChild("Crates", true)
	if card == nil or crates == nil or not crates.Visible then
		return nil
	end
	return crates.AbsolutePosition.X - card.AbsolutePosition.X, card
end

return {
	scenes = {
		{
			"PetsCrateEdge",
			function()
				h.hud(true)
				for _, name in
					{ "pets", "petsWindow", "petsTidy", "crateMenu", "crateBuyRow", "petsRead" }
				do
					h.flag(name, true)
				end
				h.UI.setPets({}, {}, false)
				h.UI.setPetCrates("normal", 3)
				h.UI.open("Pets")
				h.UIShim.advance(1)
				local gap, card = edge()
				if gap == nil then
					error("PetsCrateEdge: no crates card shows in the open Pets window")
				end
				local scale = card.Parent:FindFirstChildOfClass("UIScale")
				local want = 14 * (if scale then scale.Scale else 1)
				if gap < want then
					error(
						string.format(
							"PetsCrateEdge: the crates card is %.1f px from the window's edge",
							gap
						)
					)
				end
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
	end,
}
