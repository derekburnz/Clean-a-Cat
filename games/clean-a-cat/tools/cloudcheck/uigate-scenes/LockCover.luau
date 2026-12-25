--!nocheck
-- LockCover (issue 4459, switch lockCover): the dark shade on a locked Build row reaches both ends of the row. Off, the
-- row's own padding held it 8 to 10 design px short, a pale strip at each end.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildRead",
	"buildPrice",
	"builds",
	"tubBuilds",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"catHotel",
	"spaTiers",
	"menuIcons",
	"lockDark",
	"lockTierText",
	"lockCover",
}

return {
	scenes = {
		{
			"LockCoverBuild",
			function()
				for _, key in FLAGS do
					h.flag(key, true)
				end
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
					.choose("Build")
				h.UI.setBuildOld(nil)
				h.UI.setBuild(
					BuildViewRules.builds({}, {}, 1000, LiveFlags.isOn, 1, {}),
					BuildViewRules.upgrades(LiveFlags.isOn, function()
						return false
					end, "Ribbon")
				)
				h.UI.open("Build")
				h.UIShim.advance(0.6)
				local seen = 0
				local gui = game:GetService("Players").LocalPlayer.PlayerGui
				for _, shade in gui:GetDescendants() do
					if shade.Name == "LockShade" then
						seen += 1
						local row = shade.Parent
						local left = shade.AbsolutePosition.X - row.AbsolutePosition.X
						local right = row.AbsoluteSize.X - shade.AbsoluteSize.X - left
						if math.abs(left) > 0.6 or math.abs(right) > 0.6 then
							error(
								`LockCover: {row.Name}'s shade stops {left} px and {right} px short of its ends`,
								0
							)
						end
					end
				end
				if seen == 0 then
					error("LockCover: no locked row", 0)
				end
			end,
		},
	},
}
