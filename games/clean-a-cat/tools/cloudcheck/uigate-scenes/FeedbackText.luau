--!nocheck
-- FeedbackText (issue 5033, switch feedbackText): the Send feedback card as it opens, with a full length text and a
-- choice, and with no sends left. Fails when the text box is not above the choices or not the biggest piece, when Send
-- lights up for a choice alone or stays grey with words typed, when a text is lost by closing the card, or when a send
-- does not pass on the words. FeedbackTextKeyboard: on a touch screen a keyboard covers the box's lower part, and the
-- last line must stand above it.
local h = ...

local LONG = string.sub(string.rep("I want a bath for big fluffy cats and more bubbles. ", 6), 1, 300)

local function card()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("Feedback", true):FindFirstChild(name, true)
end

local function lit()
	return find("Send").AutoButtonColor == true
end

local function open(pics)
	h.hud(true)
	h.flag("windowFit", true)
	h.flag("phoneFill", true)
	h.flag("feedback", true)
	h.flag("feedbackPics", pics)
	h.flag("feedbackSendPics", pics)
	h.UI.setFeedback(false, 0, 3)
	h.flag("feedbackText", true)
	find("Note").Text = "" -- not the scene before's
	h.UI.openFeedback()
	h.UIShim.advance(1.5) -- past the pop-in
end

local function placed()
	local box, choices, send = find("NoteHolder"), find("Choices"), find("Send")
	if box.AbsolutePosition.Y + box.AbsoluteSize.Y > choices.AbsolutePosition.Y + 0.5 then
		error("FeedbackText: the text box is not above the choices")
	end
	if box.AbsoluteSize.Y <= math.max(choices.AbsoluteSize.Y, send.AbsoluteSize.Y) then
		error("FeedbackText: the text box is not the biggest piece")
	end
end

return {
	scenes = {
		{
			"FeedbackText",
			function()
				open(true)
				placed()
				card().pick("idea")
				if lit() then
					error("FeedbackText: Send is lit with nothing typed")
				end
				if find("Note").PlaceholderText ~= card().ASKS.idea then
					error("FeedbackText: the box does not ask about the picked choice")
				end
			end,
		},
		{
			"FeedbackTextTyped",
			function()
				open(true)
				card().pick("love")
				find("Note").Text = LONG
				h.UIShim.advance(0.1)
				if not lit() then
					error("FeedbackTextTyped: Send stays grey with words typed")
				end
				h.UI.closeAll()
				h.UI.openFeedback()
				h.UIShim.advance(1.5)
				if find("Note").Text ~= LONG then
					error("FeedbackTextTyped: closing the card lost the text")
				end
				placed()
			end,
		},
		{
			"FeedbackTextKeyboard",
			function()
				open(true)
				local input = game:GetService("UserInputService")
				if input.PreferredInput ~= Enum.PreferredInput.Touch then
					return
				end
				local holder, box = find("NoteHolder"), find("Note")
				local inset = game:GetService("GuiService"):GetGuiInset().Y
				local keyTop = holder.AbsolutePosition.Y + holder.AbsoluteSize.Y * 0.65
				local view = workspace.CurrentCamera.ViewportSize
				local isFocused = h.UIShim.classMethods.IsFocused
				local focused = isFocused.fn
				isFocused.fn = function() -- the stand-in has no focus of its own
					return true
				end
				local ok, err = pcall(function()
					input.OnScreenKeyboardPosition = Vector2.new(0, keyTop + inset)
					input.OnScreenKeyboardSize = Vector2.new(view.X, view.Y - keyTop - inset)
					input.OnScreenKeyboardVisible = true
					box.Text = LONG
					box.CursorPosition = #LONG + 1
					h.UIShim.advance(0.3)
					local last = box.AbsolutePosition.Y + box.AbsoluteSize.Y
					if last > keyTop + 1 then
						error(`FeedbackTextKeyboard: the last line ends {last - keyTop} px behind the keyboard`)
					end
					if last < holder.AbsolutePosition.Y + 8 then
						error("FeedbackTextKeyboard: the last line scrolled out at the top")
					end
				end)
				isFocused.fn = focused
				input.OnScreenKeyboardVisible = false
				h.UIShim.advance(0.1)
				if not ok then
					error(err)
				end
				if find("UnderText").PaddingBottom.Offset ~= 0 then
					error("FeedbackTextKeyboard: the room for the keyboard stays after it goes")
				end
			end,
		},
		{
			"FeedbackTextFull",
			function()
				open(false)
				h.UI.setFeedback(false, 3, 3)
				h.UIShim.advance(0.1)
				if lit() or find("Note").TextEditable then
					error("FeedbackTextFull: the card still takes a text the server refuses")
				end
			end,
		},
	},
}
