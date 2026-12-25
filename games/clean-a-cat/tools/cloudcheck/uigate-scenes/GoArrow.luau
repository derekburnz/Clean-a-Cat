--!nocheck
-- GoArrow (issue 2640, switch goArrow): a goal's Go opens its window and the yellow arrow (UI/GuideArrow) points at
-- the button inside, found the way GuideController finds it. GoArrowPetJo: "Give Jo a pet" opens Pets on Jo's slot
-- with the arrow on a pet to tap. GoArrowHireJo: "Hire Jo" opens Helpers with the arrow on Jo's Hire. Each scene
-- fails when the button is not found.
local h = ...

-- (arrowGate, issue 4607) an arrow is shown with its two answers; here the task is always there to do
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local UIShim = h.UIShim
local GuideArrow = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GuideArrow")
local PetsWindow = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PetsWindow")
local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")

-- GuideController's findButton: the first button named `name` whose "Says" starts with `says`
local function findButton(root, name, says)
	for _, item in root:GetDescendants() do
		if item:IsA("GuiButton") and item.Name == name then
			local label = item:GetAttribute("Says")
			if says == nil or (type(label) == "string" and string.sub(label, 1, #says) == says) then
				return item
			end
		end
	end
	return nil
end

return {
	scenes = {
		{
			"GoArrowPetJo",
			function()
				h.hud(true)
				h.flag("petsWindow", true)
				h.flag("goArrow", true)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1, slot = "player" },
					{ id = 4, kind = "Ooze", star = 1 },
				}, { Jo = true, Sam = true }, true)
				local target = GuideViewRules.target("petJo")
				PetsWindow.pickOnOpen(target.slot)
				h.UI.open(GuideViewRules.go("petJo").window)
				local button = findButton(h.UI.windowFrame("Pets"), "Tap", "Put ")
				assert(button, "no pet to tap in Pets")
				GuideArrow.point(button, nil, TO_DO)
			end,
		},
		{
			"GoArrowHireJo",
			function()
				h.hud(true)
				h.UI.setCoins(1240)
				h.flag("helpersWindow", true)
				h.flag("workers", true)
				h.flag("menuOnly", true)
				h.flag("goArrow", true)
				local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				h.UI.setHelpers(
					HelperViewRules.rows(function(_name)
						return nil
					end, {}, function(name: string): boolean
						return name == "menuOnly" or name == "workers" or name == "helpersWindow"
					end),
					true,
					true
				)
				h.UI.open("Helpers")
				local target = GuideViewRules.target("hireJo")
				local rows = h.UI.windowFrame("Helpers"):FindFirstChild("Rows", true)
				local card = rows and rows:FindFirstChild(target.helper, true)
				local button = card and findButton(card, target.button)
				assert(button, "no Hire on Jo's card")
				GuideArrow.point(button, nil, TO_DO)
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
		h.flag("goArrow", false)
	end,
}
