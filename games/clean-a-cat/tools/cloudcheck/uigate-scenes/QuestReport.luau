--!nocheck
-- QuestReport (issue 5135, switch questSteps): the game's own FunnelController tells the server that the window of the
-- quest on the card is open. The scene fails (a script error) on a miss.
--   quest 6   both crate windows count: CrateShelf, the Pets window's crates row, and Crate
--   Build     open before the coins are there it says nothing; it says so once as they come, also when that is within
--             the 2 seconds between two reports
local h = ...

local SHARED = "ReplicatedStorage.Shared."
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local QuestStepRules = h.UIShim.require(SHARED .. "QuestStepRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local player = game:GetService("Players").LocalPlayer

local told, realEvent, controller, was = {}, nil, nil, nil

local function finish()
	h.flag(QuestStepRules.FLAG, false)
	rawset(game, "IsLoaded", nil)
	if was then
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, was.at)
		player:SetAttribute(Wallet.ATTRIBUTE, was.coins)
		was = nil
	end
	if realEvent then
		rawset(Remotes, "event", realEvent)
		realEvent = nil
	end
end

local function start()
	h.hud(true)
	h.flag(QuestStepRules.FLAG, true)
	was = {
		at = player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		coins = player:GetAttribute(Wallet.ATTRIBUTE),
	}
	-- the game stays "loading", so Start stops before its first reports (the device, the first touch)
	rawset(game, "IsLoaded", function()
		return false
	end)
	realEvent = Remotes.event
	rawset(Remotes, "event", function()
		return {
			FireServer = function(_, report, id)
				if report == QuestStepRules.REPORT then
					table.insert(told, id)
				end
			end,
			OnClientEvent = {
				Connect = function()
					return { Disconnect = function() end }
				end,
			},
		}
	end)
	if controller == nil then
		controller = h.UIShim.require(
			"StarterPlayer.StarterPlayerScripts.Client.Controllers.FunnelController"
		)
		-- it hears the windows only while this scene runs, as in ShopTrack: the gate has no server, so in a later scene
		-- its report waited for a remote that never comes, and the Shop's own work after it was lost
		local reals = {}
		for _, name in { "onShopUse", "onOpened", "onWindowsChanged" } do
			local add = h.UI[name]
			reals[name] = add
			rawset(h.UI, name, function(fn)
				add(function(...)
					if was then
						fn(...)
					end
				end)
			end)
		end
		controller.Init({})
		task.spawn(controller.Start)
		for name, add in reals do
			rawset(h.UI, name, add)
		end
	end
	h.UIShim.advance(3)
end

local function quest(id, coins)
	for place, step in GuideRules.TEN do
		if step.id == id then
			player:SetAttribute(Wallet.ATTRIBUTE, coins)
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + place)
		end
	end
	h.UIShim.advance(3)
	table.clear(told)
end

local function expect(what, want)
	local got = table.concat(told, ",")
	if got ~= want then
		error(`QuestReport: {what}: told "{got}", not "{want}"`, 0)
	end
	table.clear(told)
end

return {
	scenes = {
		{
			"QuestReport",
			function()
				start()
				quest("hotel", 0)
				h.UI.open("Build")
				h.UIShim.advance(5)
				expect("Build open, no coins", "")
				player:SetAttribute(Wallet.ATTRIBUTE, 1e6)
				h.UIShim.advance(0.1)
				expect("the coins come", "hotel")
				player:SetAttribute(Wallet.ATTRIBUTE, 1e6 + 5)
				h.UIShim.advance(3)
				expect("more coins", "")

				-- a report just before the coins come: the next one waits, and is not lost
				h.UI.close("Build")
				quest("petJo", 0)
				h.UI.open("Pets")
				h.UIShim.advance(0.1)
				expect("Pets", "petJo")
				for place, step in GuideRules.TEN do
					if step.id == "hotel" then
						player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + place)
					end
				end
				h.UI.open("Build")
				player:SetAttribute(Wallet.ATTRIBUTE, 1e6)
				h.UIShim.advance(0.5)
				expect("within the gap", "")
				h.UIShim.advance(3)
				expect("after the gap", "hotel")

				quest("crate1", 0)
				h.UI.open("Pets")
				h.UIShim.advance(3)
				expect("Pets on the crate quest", "")
				h.UI.open("Crate")
				h.UIShim.advance(3)
				expect("Crate", "crate1")
				h.UI.open("CrateShelf")
				h.UIShim.advance(3)
				expect("CrateShelf", "crate1")
				h.UI.close("CrateShelf")
				h.UIShim.advance(1)
			end,
		},
	},
	close = finish,
}
