--!nocheck
-- RollNow (switch rollNow, issue 3898; Derek 2026-12-22: "dont give a confirm for roll in snowglobe gacha just do
-- it"): one tap on a Snow Globe bell price rolls once with no "Roll?" step, a double tap still rolls once, a tap
-- later rolls again, a free roll goes on one tap, and a price the bells do not cover rolls nothing. Fails (a script
-- error) otherwise.
local h = ...

local rolled = {}
local hooked = false

local function globe(bells, free)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	h.UI.setGacha(true, {
		bells = tostring(bells),
		sure = GachaViewRules.sureText(7),
		shards = "45",
		rolls = GachaViewRules.rolls(bells, nil, free),
		featured = GachaViewRules.featured({}, 45),
		results = {},
	})
end

local function tap(card, name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == card then
			local button = piece:FindFirstChild(name)
			if button == nil then
				error(`RollNow: no {name} button on {card}`)
			end
			h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
			if piece.Parent and piece:FindFirstChild("Sure") then
				error(`RollNow: {card} still asks to confirm`)
			end
			return
		end
	end
	error(`RollNow: no {card}`)
end

local function expect(want, when)
	local got = table.concat(rolled, ",")
	if got ~= want then
		error(`RollNow: {when}: rolled "{got}", not "{want}"`)
	end
end

return {
	scenes = {
		{
			"RollNow",
			function()
				h.flag("christmasEvent", true)
				h.flag("eventGacha", true)
				h.flag("eventClear", true)
				h.flag("rollNow", true)
				h.allButtons(true)
				h.UI.setWashStage(nil)
				if not hooked then
					hooked = true
					h.UI.onGachaRoll(function(size)
						table.insert(rolled, size)
					end)
				end
				table.clear(rolled)
				globe(100000, nil)
				h.UI.open("SnowGlobe")
				h.UIShim.advance(1)
				tap("Roll_5", "Bells")
				expect("5", "one tap")
				tap("Roll_5", "Bells")
				expect("5", "a double tap")
				h.UIShim.advance(1)
				tap("Roll_1", "Bells")
				expect("5,1", "a later tap")
				h.UIShim.advance(1)
				globe(0, 1)
				tap("Roll_1", "Free")
				expect("5,1,1", "a free roll")
				h.UIShim.advance(1)
				tap("Roll_10", "Bells")
				expect("5,1,1", "a price the bells do not cover")
				globe(1240, nil)
				h.UIShim.advance(0.5)
			end,
		},
	},
	close = function()
		h.UI.close("SnowGlobe")
		h.flag("rollNow", false)
		h.flag("eventClear", false)
		h.flag("eventGacha", false)
		h.flag("christmasEvent", false)
	end,
}
