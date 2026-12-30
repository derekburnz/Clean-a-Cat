--!nocheck
-- ShopTrack (issue 4610, switch shopTrack): what the Shop tells its listeners as a player opens it, goes to another tab,
-- opens an info card, taps a price and leaves by the X. Fails when a tab or a tap is missing, told twice or told in the
-- wrong order. (shopFunnelV2, issue 4711) Then what ShopTrackController sends the server on the way: "away" for a window
-- that is not the Shop's, none for one the Shop opened, "done" once no window is open. Nothing of it shows, so the picture is the Passes tab as it always was.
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

-- What ShopTrackController sends while `walk` runs, as "what:key:how" words.
-- It hears the Shop only while `walk` runs (issue 4890): the gate has no server, so in a later scene its report waited
-- for a remote that never comes, inside the Shop's own close, and the Shop opened on this scene's tab from then on.
local controller: any = nil
local walking = false
local function sentIn(walk: () -> ()): string
	local Remotes = h.UIShim.require("ReplicatedStorage.Shared.Remotes")
	local real = Remotes.event
	local sent: { string } = {}
	rawset(Remotes, "event", function(name: string)
		return {
			FireServer = function(_, what: string, key: string?, how: string?)
				if name == "ReportShop" then
					table.insert(sent, `{what}:{key or ""}:{how or ""}`)
				end
			end,
		}
	end)
	if controller == nil then
		controller = h.UIShim.require(
			"StarterPlayer.StarterPlayerScripts.Client.Controllers.ShopTrackController"
		)
		local names = { "onShopTrack", "onOpened", "onWindowsChanged" }
		local reals = {}
		for _, name in names do
			local add = h.UI[name]
			reals[name] = add
			rawset(h.UI, name, function(fn)
				add(function(...)
					if walking then
						fn(...)
					end
				end)
			end)
		end
		controller.Start()
		for _, name in names do
			rawset(h.UI, name, reals[name])
		end
	end
	walking = true
	local ok, why = pcall(walk)
	walking = false
	rawset(Remotes, "event", real)
	if not ok then
		error(why, 0)
	end
	return table.concat(sent, " ")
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

				h.flag("shopTrack", false) -- the funnel's switch alone is enough
				h.flag("shopFunnelV2", true)
				local sent = sentIn(function()
					for _, window in { "Shop", "CatPass", "Shop", "Build", "Shop" } do
						h.UI.open(window)
						h.UIShim.advance(0.2)
					end
					h.UI.close("Shop")
					h.UIShim.advance(1)
				end)
				h.flag("shopFunnelV2", false)
				h.flag("shopTrack", true)
				local want =
					"tab:Featured: hidden:: tab:Featured: hidden:: away:: tab:Featured: hidden:: done::"
				if sent ~= want then
					error(`ShopTrack: the server was told "{sent}", not "{want}"`, 0)
				end
				h.UI.open("Shop") -- the picture
				h.UI.showShopTab("Passes")
				h.UIShim.advance(0.2)
			end,
		},
	},
}
