--!strict
-- ShopTrackController (switch shopTrack, issue 4610): tells the server which Shop tab shows and what is tapped there
-- (UI.onShopTrack), and that the visit is over once no window is open, so a crate or the CatPass opened from the Shop
-- and back is one visit. The server checks every word (ShopTrackService). Sends nothing with the switch off.
-- (shopFunnelV2, issue 4711) the same reports feed the funnel shop_v2, plus "away" when a window that is not the Shop's
-- opens over the visit (Build from the tab row), so a prompt there is not the Shop's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local ShopTrackController = {}

local visiting = false

local function on(): boolean
	return LiveFlags.isOn(ShopTrackRules.FLAG) or LiveFlags.isOn(ShopTrackRules.FUNNEL_FLAG)
end

function ShopTrackController.Start()
	UI.onShopTrack(function(what: string, key: string?, how: string?)
		if not on() then
			return
		end
		if what == "tab" then
			visiting = true
		end
		if visiting then
			Remotes.event(ShopTrackRules.REMOTE):FireServer(what, key, how)
		end
	end)
	UI.onOpened(function(name: string)
		if visiting and on() and table.find(ShopTrackRules.FROM_SHOP, name) == nil then
			Remotes.event(ShopTrackRules.REMOTE):FireServer("away")
		end
	end)
	UI.onWindowsChanged(function(open: boolean)
		if open or not visiting then
			return
		end
		task.delay(ShopTrackRules.DONE_WAIT, function()
			if visiting and not UI.anyWindowOpen() then
				visiting = false
				Remotes.event(ShopTrackRules.REMOTE):FireServer("done")
			end
		end)
	end)
end

return ShopTrackController
