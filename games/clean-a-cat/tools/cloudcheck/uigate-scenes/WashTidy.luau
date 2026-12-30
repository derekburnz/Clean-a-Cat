--!nocheck
-- WashTidy (issue 3893, switch washTidy), the wash screen's small faults. Each scene fails with a script error, which
-- the gate counts:
--   WashTidyDry     the dry has its own row and the bow keeps its row under it; every picture a wash draws in the list
--                   or on the wash bar is one WashTidyRules.PICTURES keeps drawn
--   WashTidyGiveUp  the longest list with Give up up: the button is in the corner, clear of the tub (which starts a
--                   third of the way across a small phone) and of the list, and it goes back beside the thumbstick when
--                   the player can walk
--   WashTidyQuest   a finished quest's line waits for the recap card to close, then shows with its picture
local h = ...

local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")

local function seen(piece)
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function find(name)
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and seen(piece) then
			return piece
		end
	end
	return nil
end

local function wash(stage, meter, fraction)
	h.hud(true)
	for _, name in
		{
			"washChecklist",
			"noStepCount",
			"autoTool",
			"kidWords",
			"oneList",
			"dryHold",
			"dryIcon",
			"dryBadge",
			"washMeter",
			"giveUp",
			"washTidy",
		}
	do
		h.flag(name, true)
	end
	h.UI.setCoins(1240)
	h.UI.setWashPlan({ "bath", "claws", "perfume" })
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(fraction, meter)
	h.UIShim.advance(0.5)
end

local function words(card)
	local out = {}
	for _, row in card:GetChildren() do
		if row:IsA("Frame") and row.Visible then
			table.insert(out, { at = row.AbsolutePosition.Y, say = row.Words.Text })
		end
	end
	table.sort(out, function(a, b)
		return a.at < b.at
	end)
	return out
end

local function checkPictures(label)
	local Icons = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.WashTidyRules")
	local kept = {}
	for _, id in Rules.pictureIds(Icons.IMAGES) do
		kept[id] = true
	end
	for _, name in { "StepList", "WashMeter" } do
		local holder = find(name)
		if holder then
			for _, piece in holder:GetDescendants() do
				if piece:IsA("ImageLabel") and piece.Image ~= "" and not kept[piece.Image] then
					error(
						"washTidy: "
							.. name
							.. " draws a picture that is not kept drawn, at "
							.. label,
						0
					)
				end
			end
		end
	end
end

local function overlap(a, b)
	local p, s, q, r = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
	return p.X < q.X + r.X and q.X < p.X + s.X and p.Y < q.Y + r.Y and q.Y < p.Y + s.Y
end

return {
	scenes = {
		{
			"WashTidyDry",
			function()
				for _, step in
					{
						{ "dirty", "scrub" },
						{ "bath", "lather" },
						{ "bath", "rinse" },
						{ "claws", "claws" },
						{ "clean", "brush" },
						{ "perfume", "perfume" },
						{ "fluffed", "dry" },
					}
				do
					wash(step[1], step[2], 0.4)
					checkPictures(step[1] .. " " .. step[2])
				end
				local card = find("StepList")
				if card == nil then
					error("washTidy: no step list", 0)
				end
				local dryAt, bowAt
				for index, row in words(card) do
					if row.say == "Dry!" then
						dryAt = index
					elseif row.say == "Bow!" then
						bowAt = index
					end
				end
				if dryAt == nil or bowAt ~= dryAt + 1 then
					error("washTidy: the dry has no row of its own over the bow's", 0)
				end
			end,
		},
		{
			"WashTidyGiveUp",
			function()
				wash("dirty", "scrub", 0.4)
				h.UI.setGiveUp(true, false)
				h.UIShim.advance(0.5)
				local walking = find("GiveUp").AbsolutePosition.X
				h.UI.setGiveUp(true, true)
				h.UIShim.advance(0.5)
				local button, card = find("GiveUp"), find("StepList")
				local view = workspace.CurrentCamera.ViewportSize
				local touch = game:GetService("UserInputService").TouchEnabled
				if touch and walking < 200 then
					error("washTidy: Give up is under the thumbstick while the player can walk", 0)
				end
				local right = button.AbsolutePosition.X + button.AbsoluteSize.X
				if right > view.X * 0.3 then
					error(
						string.format(
							"washTidy: Give up reaches %.0f of %d, over the tub",
							right,
							view.X
						),
						0
					)
				end
				if card and overlap(button, card) then
					error(
						string.format(
							"washTidy: Give up (top %.0f) meets the list (bottom %.0f)",
							button.AbsolutePosition.Y,
							card.AbsolutePosition.Y + card.AbsoluteSize.Y
						),
						0
					)
				end
			end,
		},
		{
			"WashTidyQuest",
			function()
				h.hud(true)
				for _, name in
					{
						"recapCard",
						"toastCards",
						"toastMiddle",
						"toastTop",
						"toastNear",
						"washTidy",
					}
				do
					h.flag(name, true)
				end
				h.UI.setCoins(1240)
				h.UI.showRecap({
					cat = "Cotton",
					rarity = "Common",
					coins = 8,
					tip = 0,
					bonus = 0,
					stars = 1,
					isNew = false,
					full = true,
					arrived = 1,
				})
				h.UIShim.advance(1.5)
				h.UI.toast("Quest done: Wash 3 cats! +60 coins", "info")
				h.UIShim.advance(6)
				local early = find("Toast")
				if early then
					error("washTidy: the quest's line shows under the recap card", 0)
				end
				h.UI.closeAll()
				h.UIShim.advance(0.6)
				local toast = find("Toast")
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_questQuiet") then
					-- (issue 4635) dev's state: a finished quest shows no line at all
					if toast and string.find(toast.Text, "Quest done", 1, true) then
						error("questQuiet: the quest's line still shows", 0)
					end
					return
				end
				if toast == nil or string.find(toast.Text, "Quest done", 1, true) == nil then
					error("washTidy: the quest's line never showed after the recap closed", 0)
				end
				local thing = toast:FindFirstChild("Thing", true)
				if thing == nil or not seen(thing) then
					error("washTidy: the quest's line has no picture", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setGiveUp(false)
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		h.UIShim.advance(4)
	end,
}
