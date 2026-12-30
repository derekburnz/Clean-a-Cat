--!strict
-- ScrollEnd (issue 5336): how much of a scrolling list waits below what shows, read from where its pieces are drawn.
-- CanvasPosition is not used: under a UIScale the engine gives it in on-screen px, and code that took it for the
-- list's own unscaled px never saw the end of a list on a phone.
local ScrollEnd = {}

-- On-screen px of the list below its window's foot, 0 or less at the end. `k` is the on-screen px per unscaled px (the
-- ancestors' UIScale), for the list's own foot padding.
function ScrollEnd.left(scroll: ScrollingFrame, k: number): number
	local foot = -math.huge
	for _, child in scroll:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			foot = math.max(foot, child.AbsolutePosition.Y + child.AbsoluteSize.Y)
		end
	end
	local pad = scroll:FindFirstChildOfClass("UIPadding")
	if pad then
		foot += pad.PaddingBottom.Offset * k
	end
	return foot - scroll.AbsolutePosition.Y - scroll.AbsoluteWindowSize.Y
end

-- Calls `check` each time the list scrolls or its size changes, and once more a frame later: the pieces may be drawn at
-- their new place only then, and the last step of a scroll has no later one to put a wrong answer right.
function ScrollEnd.watch(scroll: ScrollingFrame, check: () -> ()): { RBXScriptConnection }
	local waiting = false
	local function changed()
		check()
		if waiting then
			return
		end
		waiting = true
		task.delay(0, function()
			waiting = false
			if scroll.Parent ~= nil then
				check()
			end
		end)
	end
	local connections = {}
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		table.insert(connections, scroll:GetPropertyChangedSignal(prop):Connect(changed))
	end
	return connections
end

return ScrollEnd
