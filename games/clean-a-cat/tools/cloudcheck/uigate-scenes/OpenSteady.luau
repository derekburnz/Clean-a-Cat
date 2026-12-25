--!nocheck
-- OpenSteady (issue 4425, switch fillOnce): two windows that changed shape in the first moments of the session's
-- first open.
--   ProfileSteady: the placement moved the X, the card drew itself again for that and ended the pause its own redraw
--     had asked for, so the placement worked the fill out from a card measured as empty: for two frames the card stood
--     far too tall with its tiles spread apart.
--   CatPassSteady: the pass opened with small tiles and measured its room only once the pop had ended, so after 0.3 s
--     the whole window was drawn anew, taller (a tablet and a TV; the measure is kept, so only the first open of the
--     gate run can show it).
-- Each fails when the card, from its first frame on, is not as tall for its width as where it settles.
local h = ...

local ON = {
	"springUi",
	"windowFit",
	"windowCentre",
	"windowBig",
	"windowRoom",
	"tabRowStill",
	"tabRowWide",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowSteady",
	"tabFill",
	"roomFill",
	"fillOnce",
}
local SLACK = 0.03 -- of the card's width

local function on()
	for _, flag in ON do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
end

-- watches `card` for a second from its window's first frame
local function watch(name, card)
	local seen = {}
	for _ = 1, 20 do
		h.UIShim.advance(0.05)
		local size = card.AbsoluteSize
		if size.X > 1 then
			table.insert(seen, size.Y / size.X)
		end
	end
	local rest = seen[#seen]
	for frame, ratio in seen do
		if math.abs(ratio - rest) > SLACK then
			error(
				string.format(
					"%s: frame %d is %.2f of its width tall, it settles at %.2f",
					name,
					frame,
					ratio,
					rest
				)
			)
		end
	end
end

local function profile()
	on()
	local w = h.UI.windowFrame("Profile")
	local card = w:FindFirstChild("Card", true)
	local close = w:FindFirstChild("Close", true)
	if card == nil or close == nil then
		error("ProfileSteady: no card or X")
	end
	-- as on a first open: no fill on record, and an X that has not found its corner yet
	card:SetAttribute("FillSpare", nil)
	card:SetAttribute("FillUsed", nil)
	close.Position = UDim2.new(1, 1, 0, 1)
	h.UI.open("Profile")
	watch("ProfileSteady", card)
end

local function catPass()
	on()
	for _, flag in
		{ "catPass", "catPassPaid", "passLayout", "catPassInfo", "passSteady", "passKeep" }
	do
		h.flag(flag, true)
	end
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = 340,
		level = 3,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = false,
		paidOn = true,
	}, 199, true)
	h.UI.open("CatPass")
	watch("CatPassSteady", h.UI.windowFrame("CatPass"):FindFirstChild("Card", true))
end

return {
	scenes = {
		{
			"ProfileSteady",
			profile,
		},
		{
			"CatPassSteady",
			catPass,
		},
	},
	close = function()
		h.UI.closeAll()
	end,
}
