--!nocheck
-- BuildName (issues 3939 and 3940, switches buildName and decorInBuild; Derek 2026-12-22: "maybe change upgrade icon/menu
-- to be "build"" and "maybe add the decor section into buildings its too plain to have its own section"): the Upgrade
-- menu reads Build with the house and hammer, and its decor rows are in Buildings. Fails (a script error) when the
-- button, title or picture is another one, a Decor section still shows, or no decor row is in Buildings.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"menuIcons",
	"hudQuick",
	"windowFit", -- the window clear of the coins and the X, as every place with hudQuick runs it
	"windowClear",
	"windowCentre",
	"buildName",
	"decorInBuild",
}
local before = {}

local function on()
	for _, name in FLAGS do
		if before[name] == nil then
			before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
				== true
		end
		h.flag(name, true)
	end
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

return {
	scenes = {
		{
			"BuildNameWindow",
			function()
				h.hud(true)
				on()
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
				local function isOn(name)
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end
				local rows = BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn)
				local decor = {}
				for _, row in rows do
					if BuildTabRules.DECOR_IDS[row.id] then
						row.group = "decor"
						decor[row.name] = true
					end
				end
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
					.choose("Decor")
				h.UI.setBuildOld(nil)
				h.UI.setBuild(
					rows,
					BuildViewRules.upgrades(isOn, function(id)
						return id == "BubbleSoap"
					end, "Ribbon")
				)
				h.UI.open("Build")
				h.UIShim.advance(1)
				local layer = gui().HUD.Root:FindFirstChild("Build")
				local band = layer:FindFirstChild("Band", true)
				local title = band:FindFirstChild("Title")
				if title.Text ~= "Build" then
					error("BuildName: the title reads " .. title.Text)
				end
				if not layer:FindFirstChild("Hammer", true) then
					error("BuildName: the badge is not the house and hammer")
				end
				if layer:FindFirstChild("TabDecor", true) then
					error("BuildName: a Decor section still shows")
				end
				local seen = next(decor) == nil
				for _, piece in layer:GetDescendants() do
					if piece:IsA("TextLabel") and decor[piece.Text] then
						seen = true
					end
				end
				if not seen then
					error("BuildName: no decor row in Buildings")
				end
			end,
		},
		{
			"BuildNameButton",
			function()
				h.allButtons(true)
				on()
				h.UIShim.advance(0.5)
				local hammer = false
				for _, piece in gui():GetDescendants() do
					if piece.Name == "Hammer" and piece:IsA("GuiObject") then
						hammer = true
					elseif piece:IsA("TextLabel") and piece.Visible and piece.Text == "Upgrade" then
						error("BuildName: a button still reads Upgrade")
					end
				end
				if not hammer then
					error("BuildName: no button has the house and hammer")
				end
			end,
		},
	},
	close = function()
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
