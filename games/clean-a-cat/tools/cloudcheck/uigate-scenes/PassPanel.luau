--!nocheck
-- PassPanel (issue 4751, switch passPanel): the CatPass window's sell panel at the left. Each scene fails when the
-- panel, its picture or its price button is missing or not whole inside the card, when fewer than three levels show
-- beside it, when the price stands in the window more than once (twice with passBright), when an owner sees a price, or when the old banner shows too.
-- PassPanelScrolled scrolls the levels to the end: the panel may not move. PassPanelPress presses the price: one buy.
local h = ...

local GuiService = game:GetService("GuiService")

local Window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow")

local christmas = false -- a scene here turned the Christmas look on
local worn = false -- a scene here gave the pass something to wear
local passed = false -- a scene here gave the pass a state
local bought = 0
local listening = false

local function pass(level, owned)
	return {
		season = 1,
		daysLeft = 23,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = { ["1"] = level > 0 or nil },
		paid = {},
		owned = owned,
		paidOn = true,
	}
end

local function shown(piece)
	while piece and piece:IsA("GuiObject") do
		if not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

local function inside(piece, outer, slack)
	local a, b = piece.AbsolutePosition, outer.AbsolutePosition
	local c, d = a + piece.AbsoluteSize, b + outer.AbsoluteSize
	return a.X >= b.X - slack and a.Y >= b.Y - slack and c.X <= d.X + slack and c.Y <= d.Y + slack
end

-- The words of a step of the "what the pass is" row that stands outside its strip, nil when all are in.
local function strayStep(info)
	for _, chip in if shown(info) then info.Steps:GetChildren() else {} do
		local words = chip:FindFirstChild("Words")
		if words and not (inside(chip, info, 0.5) and inside(words, chip, 1)) then
			return words.Text
		end
	end
	return nil
end

local function layerNow()
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item.Name == "CatPass" and item:FindFirstChild("Holder") then
			return item -- the window's layer, not the HUD's button of the same name
		end
	end
	error("PassPanel: the window did not open")
end

local function open(level, owned, xmas)
	for _, key in
		{
			"catPass",
			"catPassPaid",
			"catPassInfo",
			"passLayout",
			"passBanner",
			"passKeep",
			"shortMenuFit",
		}
	do
		h.flag(key, true)
	end
	h.flag("passPanel", true)
	if xmas then
		h.flag("christmasEvent", true)
		christmas = true
		workspace:SetAttribute("ChristmasOn", true)
	end
	passed = true
	h.UI.setCatPass(pass(level, owned), 199, true)
	h.UI.open("CatPass")
	h.UIShim.advance(3)
	return layerNow()
end

local function check(scene, layer, owned)
	local card = layer:FindFirstChild("Card", true)
	local panel = card:FindFirstChild("PassPanel")
	if panel == nil or not shown(panel) then
		error(scene .. ": the sell panel is missing")
	end
	if not inside(panel, card, 0.5) then
		error(scene .. ": the panel runs out of the window")
	end
	local art = panel:FindFirstChild("Scene")
	if art.AbsoluteSize.Y < 60 then
		error(string.format("%s: the picture is only %.0f px tall", scene, art.AbsoluteSize.Y))
	end
	local buy = panel:FindFirstChild("BuyPaid")
	if shown(buy) == owned or (not owned and not inside(buy, panel, 0.5)) then
		error(scene .. ": the price button is wrong for this player")
	end
	local prices, where = 0, {}
	for _, item in card:GetDescendants() do
		-- a word's ink copies (TextInkFace, TextInkPlug) are its own children: not a second word
		if item:IsA("TextLabel") and not item.Parent:IsA("TextLabel") and shown(item) then
			if string.find(item.Text, "Robux", 1, true) then
				prices += 1
				table.insert(where, item:GetFullName())
			end
		elseif item.Name == "Banner" and shown(item) then
			error(scene .. ": the old banner shows beside the panel")
		end
	end
	-- (passBright, issue 5182) the locked Paid row's Unlock button says the price too
	local unlock = card:FindFirstChild("UnlockRow", true)
	local most = if unlock and shown(unlock) then 2 else 1
	if prices ~= (if owned then 0 else most) then
		error(
			string.format(
				"%s: the price stands in the window %d times: %s",
				scene,
				prices,
				table.concat(where, ", ")
			)
		)
	end
	local claimAll = card:FindFirstChild("ClaimAll", true)
	if claimAll and shown(claimAll) and not inside(claimAll, card, 0.5) then
		error(scene .. ": Claim all runs out of the window")
	end
	local track = card:FindFirstChild("Track", true)
	if track.AbsolutePosition.X < panel.AbsolutePosition.X + panel.AbsoluteSize.X then
		error(scene .. ": the levels run under the panel")
	end
	local whole = 0
	for _, column in track:GetChildren() do
		if string.match(column.Name, "^Level%d+$") then
			local left = column.AbsolutePosition.X
			if
				left >= track.AbsolutePosition.X - 0.5
				and left + column.AbsoluteSize.X
					<= track.AbsolutePosition.X + track.AbsoluteSize.X + 0.5
			then
				whole += 1
			end
		end
	end
	if whole < 3 then
		error(string.format("%s: only %d levels show beside the panel", scene, whole))
	end
	return panel, buy, track
end

return {
	scenes = {
		{
			"PassPanelSell",
			function()
				check("PassPanelSell", open(6, false), false)
			end,
		},
		{
			"PassPanelNew",
			function()
				check("PassPanelNew", open(0, false), false)
			end,
		},
		{
			-- (issue 4860) with Roblox's largest text the row that says what the pass is keeps inside its strip
			"PassPanelBigText",
			function()
				local before = GuiService.PreferredTextSize
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				local panel = check("PassPanelBigText", open(6, false), false)
				local info = panel.Parent:FindFirstChild("Info", true)
				local out = strayStep(info)
				-- back to the usual text size with the window open, as the gate reads the words after the scene
				GuiService.PreferredTextSize = before
				h.UIShim.advance(1)
				out = out or strayStep(info)
				if out then
					error(`PassPanelBigText: "{out}" runs out of its strip`)
				end
			end,
		},
		{
			"PassPanelScrolled",
			function()
				local panel, _, track = check("PassPanelScrolled", open(6, false), false)
				local at = panel.AbsolutePosition
				track.CanvasPosition = Vector2.new(99999, 0)
				h.UIShim.advance(1)
				if (panel.AbsolutePosition - at).Magnitude > 0.5 then
					error("PassPanelScrolled: the panel moved with the levels")
				end
			end,
		},
		{
			"PassPanelPress",
			function()
				if not listening then
					listening = true
					h.UI.onCatPassBuy(function()
						bought += 1
					end)
				end
				local _, buy = check("PassPanelPress", open(6, false), false)
				bought = 0
				h.UIShim.fire(h.UIShim.eventOf(buy, "Activated"))
				h.UIShim.advance(0.5)
				if bought ~= 1 then
					error(string.format("PassPanelPress: a press asked to buy %d times", bought))
				end
			end,
		},
		{
			"PassPanelOwned",
			function()
				-- bought with the window open: the panel turns over in place
				local panel = check("PassPanelOwned", open(6, false), false)
				local at, size = panel.AbsolutePosition, panel.AbsoluteSize
				h.UI.setCatPass(pass(6, true), 199, true)
				h.UIShim.advance(1)
				panel = check("PassPanelOwned", layerNow(), true)
				if
					(panel.AbsolutePosition - at).Magnitude > 1
					or (panel.AbsoluteSize - size).Magnitude > 1
				then
					error("PassPanelOwned: the panel moved or changed size at the buy")
				end
			end,
		},
		{
			"PassPanelDone",
			function()
				check("PassPanelDone", open(30, true), true)
			end,
		},
		{
			"PassPanelXmas",
			function()
				check("PassPanelXmas", open(12, false, true), false)
			end,
		},
		{
			"PassPanelXmasOwned",
			function()
				check("PassPanelXmasOwned", open(12, true, true), true)
			end,
		},
		{
			"PassPanelWear",
			function()
				-- the outfits page keeps the panel, the window's size and the page button's place
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passNoWear", false) -- (issue 5342) it takes this page away
				h.flag("passWear", true)
				worn = true
				h.UI.setPassWear({
					owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
					wear = { outfit = "BowTie" },
				})
				local layer = open(6, false)
				local panel = check("PassPanelWear", layer, false)
				local tab = layer:FindFirstChild("WearTab", true)
				local at, size = tab.AbsolutePosition, panel.AbsoluteSize
				Window.showWear(true)
				h.UIShim.advance(1)
				if
					not shown(panel)
					or (tab.AbsolutePosition - at).Magnitude > 0.5
					or (panel.AbsoluteSize - size).Magnitude > 0.5
				then
					error("PassPanelWear: the panel or the page button moved on the outfits page")
				end
			end,
		},
	},
	close = function()
		if christmas then
			christmas = false
			workspace:SetAttribute("ChristmasOn", nil)
		end
		if worn then
			worn = false
			Window.showWear(false)
			h.UI.setPassWear(nil)
		end
		if passed then
			passed = false
			h.UI.setCatPass(nil, nil, false)
		end
	end,
}
