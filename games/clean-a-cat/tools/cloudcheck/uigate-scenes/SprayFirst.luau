--!nocheck
-- SprayFirst (issue 3905, switch sprayFirst): the wash's task list with the perfume before the bow. The plan carries
-- the order ("sprayFirst", as ScrubController sends it), so the scenes check the list at the dry (which runs in the
-- perfume's place), the spray and the bow. Each fails (a script error, which the gate counts) when the Spray row is
-- not right above the Bow row, or when the current row is not the step under way.
local h = ...

local WORDS = h.UIShim.require("ReplicatedStorage.Shared.KidWordsRules")

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") then
			return piece
		end
	end
	return nil
end

local function wash(stage, meter, first)
	h.hud(true)
	for _, key in
		{
			"washChecklist",
			"noStepCount",
			"autoTool",
			"kidWords",
			"stepLineRow",
			"phoneList",
			"bowClear",
			"oneList",
			"rareSteps",
			"dryHold",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(1240)
	h.UI.setWashStage(stage)
	local plan = { "bath", "claws", "brushLast", "perfume" }
	if first then
		table.insert(plan, "sprayFirst")
	end
	h.UI.setWashPlan(plan)
	h.UI.setWashMeter(if meter then 0.3 else nil, meter)
	h.UIShim.advance(0.5)
end

local function check(label, first, current)
	local card = find("StepList")
	if card == nil then
		error("sprayFirst: no task list at " .. label)
	end
	local rows = {}
	for _, row in card:GetChildren() do
		if row:IsA("Frame") and row.Visible then
			table.insert(rows, row)
		end
	end
	table.sort(rows, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	local spray, bow, gold
	for place, row in rows do
		local text = row.Words.Text
		if text == WORDS.say("perfume", nil) then
			spray = place
		elseif text == WORDS.say("fluffed", nil) then
			bow = place
		end
		if row.BackgroundTransparency == 0 and not row.Tick.Visible then
			gold = text
		end
	end
	if gold ~= current then
		error(`sprayFirst: the current row reads {gold}, not {current}, at {label}`)
	end
	if spray and bow and bow - spray ~= (if first then 1 else -1) then
		error(`sprayFirst: Spray is row {spray} and Bow row {bow} at {label}`)
		-- (listTrim) a finished step leaves the list, so only a row still to come, or the step under way, must be there
	elseif bow == nil and (first or gold == WORDS.say("fluffed", nil)) then
		error(`sprayFirst: no Bow row at {label}`)
	elseif spray == nil and not first then
		error(`sprayFirst: no Spray row at {label}`)
	end
end

local function scene(name, stage, meter, first)
	return {
		name,
		function()
			wash(stage, meter, first)
			check(name, first, WORDS.say(stage, meter))
		end,
	}
end

return {
	scenes = {
		scene("SprayFirstDry", "perfume", "dry", true),
		scene("SprayFirstSpray", "perfume", "perfume", true),
		scene("SprayFirstBow", "fluffed", nil, true),
		scene("SprayFirstOff", "perfume", "perfume", false),
	},
}
