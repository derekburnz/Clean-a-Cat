--!nocheck
-- QuestQuiet (issue 4635, switch questQuiet): a finished quest pops up nothing in the middle of the screen, alone or
-- with its crate and supplies, right after a recap's Claim! too; the next notice still shows. Fails (a script error,
-- which the gate counts) on a miss.
local h = ...

-- a notice sets its own line breaks (popSteady, issue 4757): "Quest" over "done" still reads "Quest done"
local function find(words)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, item in gui:GetDescendants() do
		if
			(item:IsA("TextLabel") or item:IsA("TextButton"))
			and string.find(string.gsub(item.Text, "%s+", " "), words, 1, true)
		then
			local up, seen = item, true
			while up and up ~= gui do
				if
					(up:IsA("GuiObject") and not up.Visible)
					or (up:IsA("ScreenGui") and not up.Enabled)
				then
					seen = false
				end
				up = up.Parent
			end
			if seen then
				return item
			end
		end
	end
	return nil
end

return {
	scenes = {
		{
			"QuestQuiet",
			function()
				h.allButtons(true)
				for _, name in
					{ "toastCards", "rewardPop", "rewardBurst", "washTidy", "questQuiet" }
				do
					h.flag(name, true)
				end
				h.hud(true)
				h.UI.closeAll()
				h.UIShim.advance(5) -- an earlier scene's notice is gone
				for _, text in
					{
						"Quest done: Wash 3 cats! +60 coins",
						"2 quests done! +110 coins. +1 Bubble Shampoo",
						"Quest done: Wash 20 cats! +200 coins. Every weekly quest done! A Garden Crate is yours",
					}
				do
					h.UI.toast(text, "info")
					h.UIShim.advance(0.5)
					if
						find("done!")
						or find("Quest done")
						or h.UI.popShown()
						or h.UI.popsHeld() > 0
					then
						error(`questQuiet: "{text}" still pops up`, 0)
					end
				end
				h.UI.toast("Not enough coins", "warning")
				h.UIShim.advance(0.5)
				if not find("Not enough coins") then
					error("questQuiet: another notice does not show any more", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		h.UIShim.advance(4)
	end,
}
