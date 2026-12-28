--!nocheck
-- StuckClear (issue 4824, switch stuckClear): the idle hand of stuckPointer on every HUD button a goal can send it to.
--   StuckClear  all through its bounce the hand meets no other button, no words (its own button's too) and not the card,
--               and the card meets no button and no words of the HUD, also with no hand
-- It fails (a script error, which the gate counts) on a miss, and is left on Helpers for the picture.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local StuckPointer = h.UIShim.require(CLIENT .. "UI.StuckPointer")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local StuckRules = h.UIShim.require(SHARED .. "StuckRules")
local player = game:GetService("Players").LocalPlayer

local LOOKS = 5 -- moments of one bounce looked at
local LEFT_ON = "Helpers"

-- (arrowGate, issue 4607) here the goal is always there to do
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local function shown(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function cross(a, b)
	local a2, b2 = a.AbsolutePosition + a.AbsoluteSize, b.AbsolutePosition + b.AbsoluteSize
	return math.min(a2.X, b2.X) - math.max(a.AbsolutePosition.X, b.AbsolutePosition.X) > 0.5
		and math.min(a2.Y, b2.Y) - math.max(a.AbsolutePosition.Y, b.AbsolutePosition.Y) > 0.5
end

-- the HUD's buttons and every piece of words on it, `button` itself (nil: none) left out
local function pieces(button)
	local view = workspace.CurrentCamera.ViewportSize
	local out = {}
	for _, name in { "HUD", "TopPills", "TakeBar" } do
		local layer = player.PlayerGui:FindFirstChild(name)
		for _, piece in if layer and layer.Enabled then layer:GetDescendants() else {} do
			local words = piece:IsA("TextLabel") and piece.Text ~= ""
			if piece ~= button and (words or piece:IsA("GuiButton")) and shown(piece, layer) then
				local size = piece.AbsoluteSize
				local cover = size.X > view.X * 0.4 and size.Y > view.Y * 0.4
				if size.X > 0 and size.Y > 0 and not cover then
					table.insert(out, piece)
				end
			end
		end
	end
	return out
end

-- the windows the goals open, each once, with the first goal that opens it; LEFT_ON last
local function goals()
	local seen, out, last = {}, {}, nil
	for at = 1, 80 do
		local line = GuideViewRules.line(at, 0, false, false)
		local window = line and GuideViewRules.go(line.id).window
		if window and not seen[window] then
			seen[window] = true
			if window == LEFT_ON then
				last = { window = window, line = line }
			else
				table.insert(out, { window = window, line = line })
			end
		end
	end
	table.insert(out, last)
	return out
end

return {
	scenes = {
		{
			"StuckClear",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("stuckPointer", true)
				h.flag("stuckClear", true)
				h.hud(true)
				h.UI.closeAll()
				h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
				StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
				h.UIShim.advance(1)
				local layer = player.PlayerGui:FindFirstChild("StuckPointer")
				local hand, card = layer:FindFirstChild("Hand"), layer:FindFirstChild("Card")
				local misses, seen = {}, {}
				for _, goal in goals() do
					local button = h.UI.sideButton(goal.window)
					if button and button.AbsoluteSize.X > 0 and shown(button, nil) then
						StuckPointer.show(
							button,
							{ text = goal.line.text, picture = "Helpers" },
							TO_DO
						)
						local said = {}
						h.UIShim.advance(0.1)
						for _, piece in pieces(nil) do
							if cross(card, piece) then
								said[`has its card on {piece:GetFullName()}`] = true
							end
						end
						for _ = 1, LOOKS do
							h.UIShim.advance(1 / StuckRules.BOUNCE_HZ / LOOKS)
							if not hand.Visible then
								said["does not show"] = true
								continue
							end
							seen[goal.window] = true
							if cross(hand, card) then
								said["is on its own card"] = true
							end
							for _, piece in pieces(button) do
								if cross(hand, piece) then
									said[`meets {piece:GetFullName()}`] = true
								end
							end
						end
						for what in said do
							table.insert(misses, `on {goal.window} the hand {what}`)
						end
					end
				end
				StuckPointer.show(nil, { text = "Wash 4 cats", picture = "Helpers" }, TO_DO)
				h.UIShim.advance(0.1)
				if hand.Visible then
					table.insert(misses, "a hand with nothing to point at")
				end
				for _, piece in pieces(nil) do
					if cross(card, piece) then
						table.insert(misses, `the card alone is on {piece:GetFullName()}`)
					end
				end
				local last = goals()
				StuckPointer.show(
					h.UI.sideButton(LEFT_ON),
					{ text = last[#last].line.text, picture = "Helpers" },
					TO_DO
				)
				if not seen[LEFT_ON] then
					table.insert(misses, `no hand at {LEFT_ON}`)
				end
				if #misses > 0 then
					error("stuckClear: " .. table.concat(misses, "; ", 1, math.min(#misses, 8)), 0)
				end
			end,
		},
	},
	close = function()
		StuckPointer.hide()
	end,
}
