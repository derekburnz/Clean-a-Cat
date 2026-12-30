--!nocheck
-- SpectateBarWords (issue 4912): the owner's spectate bar, whose "Prev" and "Next" are dark words on a white button.
-- Fails (a script error, which the gate counts) when dark words wear Window.button's dark edge, which was made for
-- white words and runs the letters together, or when "Exit" loses its white words or their edge. Asked with the menu
-- ink switches as they stand and again after each was flipped and put back, since ButtonInk redraws the words then.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function spectateBar()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SpectateBar")
end

local function light(colour)
	return 0.299 * colour.R + 0.587 * colour.G + 0.114 * colour.B
end

-- The words of a button as a player sees them: their colour, and the colour of their edge or nil for none.
local function words(button)
	local label = button:FindFirstChild("InkWords") or button
	for _, child in label:GetChildren() do
		if child:IsA("UIStroke") and child.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			return label.TextColor3, child.Color
		end
	end
	return label.TextColor3,
		if label.TextStrokeTransparency < 1 then label.TextStrokeColor3 else nil
end

local function look(when)
	local bar = Players.LocalPlayer.PlayerGui.SpectateBar.Bar
	for _, name in { "Prev", "Next" } do
		local colour, edge = words(bar[name])
		if light(colour) > 0.5 then
			error(`spectateBar: {when}: "{name}" is light words on a white button`, 0)
		end
		if edge then
			error(
				`spectateBar: {when}: "{name}" is dark words with an edge, which fills its letters`,
				0
			)
		end
	end
	local colour, edge = words(bar.Exit)
	if light(colour) < 0.9 or edge == nil or light(edge) > 0.5 then
		error(`spectateBar: {when}: "Exit" is not white words with a dark edge`, 0)
	end
end

return {
	scenes = {
		{
			"SpectateBarWords",
			function()
				spectateBar().show("Whiskers123")
				look("as it opens")
				for _, flag in { "menuContrast3", "inkEvery" } do
					local key = "LiveFlag_" .. flag
					local was = ReplicatedStorage:GetAttribute(key)
					for _, on in { true, false } do
						ReplicatedStorage:SetAttribute(key, on)
						h.UIShim.advance(0.1)
						look(`{flag} {on}`)
					end
					ReplicatedStorage:SetAttribute(key, was)
					h.UIShim.advance(0.1)
				end
				look("with the switches put back")
			end,
		},
	},
	close = function()
		spectateBar().show(nil)
	end,
}
