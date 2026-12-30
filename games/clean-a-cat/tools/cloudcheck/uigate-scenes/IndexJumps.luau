--!nocheck
-- IndexJumps (issue 5346): a tap that sends a list to a place lands there, on every screen size. Derek: "if I want to
-- jump to rare or legendary it keeps going to the wrong one". CanvasPosition is on-screen px (measured in Studio,
-- issue 5336) and the jump divided it by the window's scale, so each tap on a phone went too far down.
-- Every rarity button of the Cats and Pets tabs is tapped from the list's top and from its end: its header must end at
-- the list's top (or the list at its end, when too little is under it) and its button alone must be lit.
local h = ...

local function fail(why)
	error(`IndexJumps: {why}`, 0)
end

local function tap(button)
	h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
	h.UIShim.advance(0.5)
end

local function edgeOf(button)
	return button:FindFirstChildOfClass("UIStroke").Thickness
end

local function index(tab)
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	h.UI.showIndexTab(tab, nil, nil)
	h.UIShim.advance(1)
	local legend = gui:FindFirstChild("Legend", true)
	local buttons = {}
	for _, child in legend:GetChildren() do
		if child:IsA("TextButton") and child.Visible and string.sub(child.Name, 1, 4) == "Jump" then
			table.insert(buttons, child)
		end
	end
	table.sort(buttons, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	if #buttons < 3 then
		fail(`{tab} shows {#buttons} rarity buttons`)
	end
	local first = gui:FindFirstChild(`Head{string.sub(buttons[1].Name, 5)}`, true)
	local list = first:FindFirstAncestorOfClass("ScrollingFrame")
	local least = math.huge -- a lit pill's edge is thicker (UI/LegendPill)
	for _, button in buttons do
		least = math.min(least, edgeOf(button))
	end
	for _, from in { 0, 100000 } do
		for _, button in buttons do
			list.CanvasPosition = Vector2.new(0, from)
			h.UIShim.advance(0.2)
			tap(button)
			local key = string.sub(button.Name, 5)
			local head = list:FindFirstChild(`Head{key}`)
			local off = head.AbsolutePosition.Y - list.AbsolutePosition.Y
			local last = list.CanvasPosition.Y
				>= list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y - 2
			-- near the list's end a header cannot reach the top: then the list must stand at its end
			if off < -2 or (off > 8 and not last) then
				error(
					string.format("%s, a tap on %s put its header %.0f px from the list's top", tab, key, off),
					0
				)
			end
			for _, other in buttons do
				local lit = edgeOf(other) > least
				if lit ~= (other == button) then
					error(`{tab}, after a tap on {key} the lit button is wrong ({other.Name})`, 0)
				end
			end
		end
	end
	list.CanvasPosition = Vector2.zero
end

return {
	scenes = {
		{
			"IndexJumps",
			function()
				h.hud(true)
				for _, key in
					{
						"catIndexWindow",
						"indexTabs",
						"indexOneList",
						"indexLegend",
						"indexQuick",
						"indexKeep",
						"legendPolish",
						"moreCats",
						"newCoats",
						"catVariants",
						"specialVisitors",
						"pets",
					}
				do
					h.flag(key, true)
				end
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
				h.UIShim.advance(1)
				h.UIShim.canvasInScreenPx = true -- as Studio counts (issue 5336)
				local ok, why = pcall(function()
					index("Cats")
					index("Pets")
				end)
				h.UIShim.canvasInScreenPx = nil
				if not ok then
					fail(why)
				end
			end,
		},
	},
}
