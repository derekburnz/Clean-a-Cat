--!nocheck
-- ShopTrack (issue 4610, switch shopTrack): what the Shop tells its listeners as a player opens it, goes to another tab,
-- opens an info card, taps a price and leaves by the X. Fails when a tab or a tap is missing, told twice or told in the
-- wrong order. Nothing of it shows, so the picture is the Passes tab as it always was.
local h = ...

local heard: { string } = {}
local listening = false

local function shopButton(test: (piece: any) -> boolean): any
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece:IsA("GuiButton") and test(piece) then
			return piece
		end
	end
	error("ShopTrack: a button of the Shop is not there", 0)
end

local function press(test: (piece: any) -> boolean)
	h.UIShim.fire(h.UIShim.eventOf(shopButton(test), "Activated"))
	h.UIShim.advance(0.2)
end

local function expectHeard(want: string)
	local got = table.concat(heard, " ")
	if got ~= want then
		error(`ShopTrack: heard "{got}", not "{want}"`, 0)
	end
end

return {
	scenes = {
		{
			"ShopTrack",
			function()
				h.storeTabsState(true)
				h.flag("codes", true)
				h.flag("shopLook", true)
				h.flag("shopInfo", true)
				h.flag("shopTrack", true)
				if not listening then
					listening = true
					h.UI.onShopTrack(function(what: string, key: string?, how: string?)
						table.insert(heard, `{what}:{key or ""}:{how or ""}`)
					end)
				end
				h.UI.open("Shop")
				h.UIShim.advance(0.2)
				table.clear(heard)
				h.UI.close("Shop")
				h.UIShim.advance(0.2)
				h.UI.open("Shop")
				h.UI.showShopTab("Codes") -- as going back to the Shop does: Featured never showed
				h.UIShim.advance(0.2)
				expectHeard("hidden:: tab:Codes:")
				press(function(piece)
					return piece.Name == "Passes" and piece.Parent and piece.Parent.Name == "Rail"
				end)
				press(function(piece)
					local says = piece:GetAttribute("Says")
					return type(says) == "string" and says:match("^Buy Second Builder for") ~= nil
				end)
				expectHeard("hidden:: tab:Codes: tab:Passes: tap:SecondBuilder:buy")
			end,
		},
	},
}
