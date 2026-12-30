--!nocheck
-- ArrowClear (issue 3884, switch arrowClear): the yellow arrows keep off paid buttons, other buttons and words, one at
-- a time. Each scene fails (a script error) on a miss.
--   ArrowClearEdge     the screen edge's arrow with the thing to walk to all the way round the player, the paid offers
--                      up: it never meets a HUD button, never a paid offer, and the task finger never shows with it
--   ArrowClearUpgrade  the guide's arrow on each quick menu button: it meets no other button, not
--                      its own button's word and not Roblox's own icons. (A round icon in the top row has no free side at all: it takes the least bad.)
--   ArrowClearTake     the "Take the cat" finger with the Take button up: the finger and its words are off the pill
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

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local FOV = 70

local function gui()
	return game:GetService("Players").LocalPlayer.PlayerGui
end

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

-- the HUD's buttons and every piece of words on it
local function pieces()
	local view = workspace.CurrentCamera.ViewportSize
	local out = {}
	for _, name in { "HUD", "TopPills" } do
		local layer = gui():FindFirstChild(name)
		for _, piece in if layer then layer:GetDescendants() else {} do
			local words = piece:IsA("TextLabel") and piece.Text ~= ""
			if (words or piece:IsA("GuiButton")) and shown(piece, layer) then
				local size = piece.AbsoluteSize
				if
					size.X > 0
					and size.Y > 0
					and not (size.X > view.X * 0.4 and size.Y > view.Y * 0.4)
				then
					table.insert(out, piece)
				end
			end
		end
	end
	return out
end

local function offers()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterStrip",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"starterTile",
			"coinBoostButton",
			"phoneMenu",
			"arrowClear",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UIShim.require(CLIENT .. "UI.HUD.SideButtons").setOffered("CoinBoost", true)
end

local function finger()
	h.UIShim.setProjecting(true)
	for _, name in
		{
			"washShowHow",
			"stepHint",
			"firstPointer",
			"hintOnCat",
			"showHand",
			"fingerHint",
			"pawSmall",
			"hintClear",
		}
	do
		h.flag(name, true)
	end
	game:GetService("Players").LocalPlayer:SetAttribute("MetSteps", "")
	h.UI.setWashStage(nil)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.new()
end

local function fail(name, misses)
	if #misses > 0 then
		error(name .. ": " .. table.concat(misses, "; ", 1, math.min(#misses, 6)), 0)
	end
end

local lead = nil
local started = false
local function edge()
	local controller = h.UIShim.require(CLIENT .. "Controllers.OpenArrowController")
	if not started then
		started = true
		controller.Init({
			OpeningController = {
				leadSpot = function()
					return lead
				end,
			},
		})
		controller.Start()
	end
	h.flag("openArrow", true)
end

return {
	scenes = {
		{
			"ArrowClearEdge",
			function()
				offers()
				finger()
				edge()
				local misses, seen = {}, 0
				h.UI.setTask("takeCat", function()
					return lead
				end)
				for turn = 0, 345, 15 do
					local a = math.rad(turn)
					lead = Vector3.new(math.sin(a) * 20, -3, -math.cos(a) * 20)
					h.UIShim.advance(0.6)
					local layer = gui():FindFirstChild("CleanACat_OpenArrow")
					local arrow = layer and layer:FindFirstChild("Arrow")
					if arrow and arrow.Visible then
						seen += 1
						for _, piece in pieces() do
							if cross(arrow, piece) then
								table.insert(
									misses,
									`at {turn} degrees it meets {piece:GetFullName()}`
								)
							end
						end
						local hint = gui():FindFirstChild("ShowHow")
						if hint and hint:FindFirstChild("Finger").Visible then
							table.insert(misses, `at {turn} degrees the finger shows too`)
						end
					end
				end
				if seen < 12 then
					table.insert(misses, `the arrow showed at {seen} of 24 turns`)
				end
				-- leave it on the right, where the offers stand, for the picture
				lead = Vector3.new(12, -3, 15)
				h.UIShim.advance(1)
				fail("ArrowClearEdge", misses)
			end,
		},
		{
			"ArrowClearUpgrade",
			function()
				lead = nil
				h.UI.setTask(nil, nil)
				offers()
				local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
				local misses, seen = {}, 0
				for _, name in { "Shop", "Index", "Helpers", "Pets", "Quests", "Build" } do
					local button = h.UI.sideButton(name)
					if
						button
						and button:FindFirstAncestor("SideButtons")
						and shown(button, gui():FindFirstChild("HUD"))
					then
						GuideArrow.point(button, nil, TO_DO)
						h.UIShim.advance(0.6)
						local arrow =
							gui():FindFirstChild("CleanACat_GuideArrow"):FindFirstChild("Arrow")
						if arrow.Visible then
							seen += 1
							for _, piece in pieces() do
								if
									piece ~= button
									and not piece:IsDescendantOf(button)
									and cross(arrow, piece)
								then
									table.insert(misses, `on {name} it meets {piece:GetFullName()}`)
								end
							end
							for _, word in button:GetDescendants() do
								if
									word:IsA("TextLabel")
									and word.Text ~= ""
									and shown(word, button)
									and cross(arrow, word)
								then
									table.insert(
										misses,
										`on {name} it covers its own word {word.Text}`
									)
								end
							end
							local free = game:GetService("GuiService").TopbarInset
							if
								arrow.AbsolutePosition.Y < 0
								and arrow.AbsolutePosition.X < free.Min.X
							then
								table.insert(misses, `on {name} it is over Roblox's icons`)
							end
						elseif GuideArrow.ringed() == button then
							seen += 1 -- (arrowRing) no free place beside it: the ring points instead
						else
							table.insert(misses, `on {name} it does not show`)
						end
					end
				end
				if seen == 0 then
					table.insert(misses, "no quick menu button to point at")
				end
				-- leave it on Shop, walled in on a phone, for the picture
				GuideArrow.point(h.UI.sideButton("Shop"), nil, TO_DO)
				h.UIShim.advance(0.6)
				fail("ArrowClearUpgrade", misses)
			end,
		},
		{
			"ArrowClearTake",
			function()
				lead = nil
				h.UIShim.require(CLIENT .. "UI.GuideArrow").point(nil)
				offers()
				finger()
				h.flag("takeButton", true)
				h.flag("takeNear", true)
				local bar = gui():FindFirstChild("TakeBar")
				local misses = {}
				for _, spot in { { 0.3, 0.7 }, { 0.7, 0.7 }, { 0.5, 0.5 } } do
					local size = bar.AbsoluteSize
					local at =
						Vector2.new(size.X * spot[1] + bar.AbsolutePosition.X, size.Y * spot[2])
					h.UI.setTake(false)
					h.UI.setTake(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX, at, true)
					h.UI.setTask("takeCat", function()
						return Vector3.new(0, 0, -10)
					end)
					h.UIShim.advance(2)
					local layer = gui():FindFirstChild("ShowHow")
					local pill = bar:FindFirstChild("Pill", true)
					local hand = layer:FindFirstChild("Hand", true)
					local words = layer:FindFirstChild("Words")
					if not layer:FindFirstChild("Finger").Visible then
						table.insert(misses, `{spot[1]},{spot[2]}: no finger`)
					elseif cross(hand, pill) then
						table.insert(
							misses,
							`{spot[1]},{spot[2]}: the finger is on the Take button`
						)
					end
					if words.Visible and (cross(words, pill) or cross(words, hand)) then
						table.insert(
							misses,
							`{spot[1]},{spot[2]}: the words are on Take or the finger`
						)
					end
					h.UI.setTask(nil, nil)
					h.UIShim.advance(0.3)
				end
				h.UI.setTask("takeCat", function()
					return Vector3.new(0, 0, -10)
				end)
				h.UIShim.advance(1.5)
				fail("ArrowClearTake", misses)
			end,
		},
	},
	close = function()
		lead = nil
		h.UI.setTask(nil, nil)
		h.UI.setTake(false)
		h.UIShim.setProjecting(false)
		h.UIShim.require(CLIENT .. "UI.GuideArrow").point(nil)
		h.UIShim.require(CLIENT .. "UI.HUD.SideButtons").setOffered("CoinBoost", false)
		game:GetService("Players").LocalPlayer:SetAttribute("MetSteps", nil)
	end,
}
