--!strict
-- BarRoundRules: a rounded bar's fill stays inside the bar's round ends (switch barRound; Derek 2026-12-21, goal card:
-- "the bars in goal look like the progress is sticking outside the bar fix that"). A fill only a few px wide is a
-- full-height pill sticking out past the bar's curved end, because ClipsDescendants clips to the square box, not the
-- round corners. With the switch on, a fill is never narrower than the bar is tall: its smallest shape is the circle
-- that fits the bar's own end, and it grows from there to the full bar at 100%. Pure, so
-- tests/specs/BarRoundRules.spec.luau covers it.
local BarRoundRules = {}

BarRoundRules.FLAG = "barRound"

-- The fill's Size and whether it shows, for `share` (0 to 1) of a bar `height` design px tall. Off: the old scale fill.
function BarRoundRules.size(share: number, height: number, on: boolean): (UDim2, boolean)
	local s = if share ~= share then 0 else math.clamp(share, 0, 1)
	if not on then
		return UDim2.fromScale(s, 1), true
	end
	if s <= 0 then
		return UDim2.fromScale(0, 1), false
	end
	-- width = height + s x (bar width - height): `height` at the first step, the whole bar when full
	return UDim2.new(s, math.max(height, 0) * (1 - s), 1, 0), true
end

return table.freeze(BarRoundRules)
