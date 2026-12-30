--!nocheck
-- FeedbackPics (issue 3889): the Send feedback card with a picture beside each choice's words, one choice picked, with
-- phoneFill (four in a row on a phone) and without it (two rows). Fails when a choice has no picture, two share one,
-- the picture or the words leave the button, or the button is under 44 px to tap on a touch screen.
local h = ...

local function check()
	h.UIShim.advance(1.5) -- past the pop-in
	local FeedbackCard =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touch = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
	local seen, count = {}, 0
	for _, button in gui:GetDescendants() do
		local id = string.match(button.Name, "^Choice_(%a+)$")
		if id == nil or not button:IsA("TextButton") then
			continue
		end
		count += 1
		local pic, words = button:FindFirstChild("Picture"), button:FindFirstChild("Words")
		if pic == nil or words == nil or pic:FindFirstChild("Icon") == nil then
			error(`FeedbackPics: {button.Name} has no picture`)
		end
		local name = FeedbackCard.PICTURES[id]
		if name == nil or seen[name] then
			error(`FeedbackPics: {button.Name} has no picture of its own`)
		end
		seen[name] = true
		-- (feedbackText, on in dev's switch state) the short words of its one row
		local said = words.Text == FeedbackCard.WORDS[id] or words.Text == FeedbackCard.TAGS[id]
		if not said or button.Text ~= "" then
			error(`FeedbackPics: {button.Name} does not show its words once`)
		end
		local low, high = button.AbsolutePosition, button.AbsolutePosition + button.AbsoluteSize
		for _, piece in { pic, words } do
			local a, b = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
			if
				a.X < low.X - 0.5
				or a.Y < low.Y - 0.5
				or b.X > high.X + 0.5
				or b.Y > high.Y + 0.5
			then
				error(`FeedbackPics: {button.Name}'s {piece.Name} leaves its button`)
			end
		end
		if pic.AbsolutePosition.X + pic.AbsoluteSize.X > words.AbsolutePosition.X + 0.5 then
			error(`FeedbackPics: {button.Name}'s picture covers its words`)
		end
		if touch and math.min(button.AbsoluteSize.X, button.AbsoluteSize.Y) < 43.5 then
			error(`FeedbackPics: {button.Name} is under 44 px to tap`)
		end
	end
	if count ~= 4 then
		error(`FeedbackPics: {count} choices drawn, not 4`)
	end
end

local function scene(name, fill)
	return {
		name,
		function()
			h.hud(true)
			h.flag("windowFit", fill)
			h.flag("phoneFill", fill)
			h.flag("feedback", true)
			h.flag("feedbackPics", true)
			h.UI.open("Feedback")
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
				.pick("idea")
			check()
		end,
	}
end

return { scenes = { scene("FeedbackPics", true), scene("FeedbackPicsNarrow", false) } }
