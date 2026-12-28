--!nocheck
-- StarterFit (issue 3706, switch starterFit): the Spa Starter Pack window with live's sale prices, where the line
-- "Worth 218 Robux on their own" and Get pack ran out of the window at both ends on PC and tablet in Studio (which
-- draws words about 15% wider than the gate). With the switch on the row is measured with that slack and the words go
-- over the button when they do not fit beside it. Fails (a script error, which the gate counts) when the words or the
-- button leave the window's sides, or when the row is side by side with less than the slack's room.
local h = ...

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name, root)
	for _, piece in root:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, root) then
			return piece
		end
	end
	return nil
end

local function check()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local row = find("BuyRow", gui)
	if not row then
		error("starterFit: no buy row on the Starter Pack window")
	end
	local was, buy = find("Was", row), find("Buy", row)
	if not buy then
		error("starterFit: Get pack is missing")
	end
	if not was then
		was = buy -- no "Worth" line where the parts cost less than the pack (the shipped switch set)
	end
	local body = row.Parent
	local left, right = body.AbsolutePosition.X, body.AbsolutePosition.X + body.AbsoluteSize.X
	for _, piece in { was, buy } do
		local a, b = piece.AbsolutePosition.X, piece.AbsolutePosition.X + piece.AbsoluteSize.X
		if a < left - 1 or b > right + 1 then
			error(
				string.format(
					"starterFit: %s runs from %.0f to %.0f, past the window's %.0f to %.0f",
					piece.Name,
					a,
					b,
					left,
					right
				)
			)
		end
	end
	local side = math.abs(was.AbsolutePosition.Y - buy.AbsolutePosition.Y) < buy.AbsoluteSize.Y / 2
	if side then
		-- words drawn 15% wider grow each piece by a tenth of its width at each end of the centred row
		local grow = (was.AbsoluteSize.X + buy.AbsoluteSize.X) * 0.1
		if
			was.AbsolutePosition.X - grow < left
			or buy.AbsolutePosition.X + buy.AbsoluteSize.X + grow > right
		then
			error("starterFit: side by side with no room for words drawn 15% wider")
		end
	end
end

return {
	scenes = {
		{
			"StarterFitOpen",
			function()
				h.hud(true)
				local StarterViewRules =
					h.UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
				local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
				local prices = {
					SecondPetSlot = 99,
					DoubleCoins = 5,
					TripleCoins = 20,
					SecondBuilder = 99,
					Lou = 99, -- (builderGone) in its place
					GoldenSponge = 25,
				}
				h.UI.setStarter(
					StarterViewRules.items(function(key)
						return prices[key]
					end, LiveFlags.isOn),
					199,
					os.time() + 44 * 3600
				)
				h.flag("starterFit", true)
				h.UI.open("Starter")
				h.UIShim.advance(0.6)
				check()
			end,
		},
	},
}
