--!nocheck
-- DecorRow (issue 4523, switch decorRow): no pet and no pet crate, two Decor Crates held. The Pets window shows its
-- crates row with the count, the Decor Crate's picture, its button and the red "!". The count goes in the way
-- CrateController sends it; the scene fails when the row, its words or its button are missing.
local h = ...
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FLAGS = {
	"petsWindow",
	"windowFit",
	"crateMenu",
	"crateOpenNow",
	"crateBang",
	"petsRoomy",
	"decorCrates",
	"decorRow",
}

return {
	scenes = {
		{
			"DecorRowPets",
			function()
				h.hud(true)
				for _, name in FLAGS do
					h.flag(name, true)
				end
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
				h.UI.setPets({}, { Jo = true })
				h.UI.setPetCrates(Rules.withRow(nil, 0, 2))
				h.UI.open("Pets")
				task.wait(0.5)
				local line = nil
				for _, item in Players.LocalPlayer.PlayerGui:GetDescendants() do
					-- by its name too: outlined words (petBright) have a copy of themselves inside
					if
						item:IsA("TextLabel")
						and item.Name == "Line"
						and item.Text == "2 crates to open"
					then
						line = item
					end
				end
				for _, item in Players.LocalPlayer.PlayerGui:GetDescendants() do
					if
						item:IsA("TextLabel")
						and string.find(item.Text, "Each crate holds one", 1, true)
					then
						error("the empty pet list says a Decor Crate holds a pet")
					end
				end
				local row = line and line.Parent
				if not (row and row.Visible) then
					error("the Pets window shows no crates row for two Decor Crates")
				end
				local button = row:FindFirstChild("LookInside")
				if not (button and button.Visible) then
					error("the crates row has no button")
				end
			end,
		},
	},
	-- only this file's own switch and state (Scenes.close runs every file's close after every scene)
	close = function()
		if ReplicatedStorage:GetAttribute("LiveFlag_decorRow") then
			h.UI.setPetCrates(nil, 0)
		end
		h.flag("decorRow", false)
	end,
}
