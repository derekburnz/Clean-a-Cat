--!nocheck
-- InkCover (issue 3297, switch inkCover): the wash step word with its letter-hole plugs. The scene fails (a script
-- error, which the gate counts) when the word has no third plug with the switch on, when that plug is nudged or its
-- outline is not the rule's, when the face does not follow an alignment set later, or when the third plug stays with
-- the switch off.
local h = ...

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("TextLabel") and piece.Text ~= "" then
			return piece
		end
	end
	return nil
end

local function plugsOf(words)
	local plugs, cover = 0, nil
	for _, kid in words:GetChildren() do
		if kid.Name == "TextInkPlug" then
			plugs += 1
			if kid:GetAttribute("Side") == 3 then
				cover = kid
			end
		end
	end
	return plugs, cover
end

local function wash()
	h.hud(true)
	h.flag("textInk", true)
	h.flag("inkPlugs", true)
	h.flag("kidWords", true)
	h.flag("stepLineRow", true)
	h.UI.setCoins(1240)
	-- a wash left by an earlier scene ends first: its last step is held a moment and would keep the line's old state
	h.UI.setWashStage(nil)
	h.UIShim.advance(2)
	-- the stage, then its plan, as the game sends them (planWait holds the line until the plan is in)
	h.UI.setWashStage("dirty")
	h.UI.setWashPlan({ "bath", "claws" })
	h.UIShim.advance(0.5)
	local words = find("Step")
	if not words then
		error("inkCover: the wash has no step word")
	end
	return words
end

return {
	scenes = {
		{
			"InkCoverOff",
			function()
				-- in dev's switch state the gate pins every dev switch on: only the on scene runs there
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_inkCover") then
					return
				end
				h.flag("inkCover", false)
				local plugs, cover = plugsOf(wash())
				if plugs ~= 2 or cover then
					error("inkCover: " .. plugs .. " plugs with the switch off")
				end
			end,
		},
		{
			"InkCoverOn",
			function()
				h.flag("inkCover", true)
				local words = wash()
				local plugs, cover = plugsOf(words)
				if plugs ~= 3 or not cover then
					error("inkCover: " .. plugs .. " plugs with the switch on, no cover")
				end
				local outline = words:FindFirstChildOfClass("UIStroke")
				local line = cover:FindFirstChildOfClass("UIStroke")
				local want = math.max(
					1,
					math.min(math.floor(outline.Thickness * 0.75), outline.Thickness - 1)
				)
				if not line or line.Thickness ~= want then
					error(
						string.format(
							"inkCover: the cover's outline is %s, the rule says %s",
							tostring(line and line.Thickness),
							tostring(want)
						)
					)
				end
				if line.Color ~= outline.Color or cover.TextColor3 ~= outline.Color then
					error("inkCover: the cover is not the outline's colour")
				end
				local pad = cover:FindFirstChildOfClass("UIPadding")
				if pad and (pad.PaddingLeft.Offset ~= 0 or pad.PaddingRight.Offset ~= 0) then
					error("inkCover: the cover is nudged")
				end
				local face = words:FindFirstChild("TextInkFace")
				local kids = words:GetChildren()
				if not face or table.find(kids, face) < table.find(kids, cover) then
					error("inkCover: the face is not drawn over the cover")
				end
				-- a window sets where its letters sit after they were first drawn: the copies follow
				local was = words.TextYAlignment
				words.TextYAlignment = Enum.TextYAlignment.Bottom
				h.UIShim.advance(0.1)
				local followed = face.TextYAlignment == Enum.TextYAlignment.Bottom
					and cover.TextYAlignment == Enum.TextYAlignment.Bottom
				words.TextYAlignment = was
				h.UIShim.advance(0.1)
				if not followed then
					error("inkCover: the copies did not follow the words' alignment")
				end
			end,
		},
	},
}
