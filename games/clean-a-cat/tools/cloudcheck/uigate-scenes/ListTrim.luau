--!nocheck
-- ListTrim (issue 3361, switch listTrim): finished steps leave the wash's tick list. The scene fails (a script error,
-- which the gate counts) when a finished row is still in the list after its fold, when the list is not exactly the
-- steps left with the current one first and gold, when a finished row leaves before its tick showed, or when a new
-- cat's list does not start whole.
local h = ...

local function card()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "StepList" and piece:IsA("Frame") then
			return piece
		end
	end
	return nil
end

local function rows(list)
	local out = {}
	for _, row in list:GetChildren() do
		if row:IsA("Frame") then
			table.insert(out, row)
		end
	end
	table.sort(out, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return out
end

local function start()
	h.hud(true)
	h.flag("washChecklist", true)
	h.flag("phoneList", true)
	h.flag("kidWords", true)
	h.flag("listTrim", true)
	h.UI.setCoins(1240)
	-- a wash left by an earlier scene ends first
	h.UI.setWashStage(nil)
	h.UIShim.advance(2)
	-- the stage, then its plan, as the game sends them (planWait holds the list until the plan is in)
	h.UI.setWashStage("dirty")
	h.UI.setWashPlan({ "bath", "claws" })
	h.UIShim.advance(0.5)
end

return {
	scenes = {
		{
			"ListTrimSteps",
			function()
				start()
				local list = card()
				if not (list and list.Visible) then
					error("listTrim: the wash has no task list")
				end
				local whole = #rows(list)
				if whole < 4 then
					error("listTrim: a new cat's list starts with " .. whole .. " rows")
				end
				-- the first step is done: its row keeps its tick a moment
				h.UI.setWashStage("clean")
				h.UIShim.advance(0.2)
				local first = rows(list)[1]
				if #rows(list) ~= whole or not first.Tick.Visible then
					error("listTrim: the finished row left before its tick showed")
				end
				h.UIShim.advance(1.2)
				if #rows(list) ~= whole - 1 then
					error(
						string.format(
							"listTrim: %d rows after one finished step of %d",
							#rows(list),
							whole
						)
					)
				end
				h.UI.setWashStage("bath")
				h.UIShim.advance(1.5)
				local left = rows(list)
				if #left ~= whole - 2 then
					error(
						string.format(
							"listTrim: %d rows after two finished steps of %d",
							#left,
							whole
						)
					)
				end
				for place, row in left do
					if row.Tick.Visible then
						error("listTrim: a finished row is still in the list")
					end
					if row.AbsoluteSize.Y < 20 or row.ClipsDescendants then
						error("listTrim: a row left in the list is folded")
					end
					local gold = row.BackgroundTransparency == 0
					if gold ~= (place == 1) then
						error("listTrim: the current step is not the list's first row")
					end
				end
			end,
		},
		{
			-- the next cat's list starts whole again
			"ListTrimNextCat",
			function()
				start()
				local list = card()
				local whole = #rows(list)
				h.UI.setWashStage("bath")
				h.UIShim.advance(1.5)
				if #rows(list) ~= whole - 2 then
					error("listTrim: a list first drawn mid-wash holds finished steps")
				end
				h.UI.setWashStage(nil)
				h.UIShim.advance(2)
				h.UI.setWashStage("dirty")
				h.UI.setWashPlan({ "bath", "claws" })
				h.UIShim.advance(0.5)
				local again = rows(list)
				if #again ~= whole then
					error(
						string.format(
							"listTrim: the next cat's list has %d rows of %d",
							#again,
							whole
						)
					)
				end
				for _, row in again do
					if row.AbsoluteSize.Y < 20 or row.Tick.Visible then
						error("listTrim: the next cat's list starts with a folded or ticked row")
					end
				end
			end,
		},
	},
}
