--!nocheck
-- HomeGone (issue 4763, switch homeGone; Derek 2026-12-27: "remove the teleport back to spa button (the one that pops up
-- when far away from spa)"): far from the spa with the full HUD up, the button shows with the switch off and is gone the
-- moment it goes on: the pill, and (homeFar off) the older round house, which must not come back in its place. The town
-- map keeps its own trip home. The real controller, near and far: ringcheck.luau.
local h = ...

local storage = game:GetService("ReplicatedStorage")

-- set by hand: in dev's switch state h.flag keeps a switch on
local function set(name, on)
	storage:SetAttribute("LiveFlag_" .. name, on)
end

local function shown()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local bar = gui:FindFirstChild("HomeBar")
	local out = {}
	for _, name in { "HomeSpa", "Home" } do
		if bar:FindFirstChild(name).Visible then
			table.insert(out, name)
		end
	end
	return table.concat(out, "+")
end

local function far()
	h.flag("townRing", true)
	h.flag("townMap", true)
	h.flag("teleportSpa", true)
	h.allButtons(true)
	game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
	h.UI.setTownHome(true)
end

return {
	scenes = {
		{
			"HomeGone",
			function()
				far()
				for _, look in
					{ { pill = false, name = "Home" }, { pill = true, name = "HomeSpa" } }
				do
					set("homeFar", look.pill)
					set("homeGone", false)
					h.UIShim.advance(0.3)
					assert(
						shown() == look.name,
						`HomeGone: before, "{shown()}" shows, not {look.name}`
					)
					set("homeGone", true)
					h.UIShim.advance(0.3)
					assert(shown() == "", `HomeGone: {shown()} still shows far from the spa`)
				end
			end,
		},
		{
			"HomeGoneMap",
			function()
				far()
				set("homeGone", true)
				h.UI.setTownSpas({
					{ slot = 1, userId = 1, own = true },
					{ slot = 2, userId = nil, own = false },
				})
				local card =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownMapCard")
				h.UI.open("TownMap")
				card.pick("Home")
				h.UIShim.advance(0.3)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local pick = gui:FindFirstChild("Pick", true)
				assert(
					pick and pick:FindFirstChild("Go") and pick.Go:GetAttribute("Says") == "Go home",
					"HomeGoneMap: the map has no Go home"
				)
				assert(shown() == "", `HomeGoneMap: {shown()} shows`)
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		h.UI.setTownHome(false)
	end,
}
