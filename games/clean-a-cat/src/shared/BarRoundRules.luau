--!strict
-- BarRoundRules: a rounded bar's fill stays inside the bar's round ends (switch barRound; Derek 2026-12-21, goal card:
-- "the bars in goal look like the progress is sticking outside the bar fix that", and the Snow Globe's legendary
-- pity bar). A fill only a few px wide is a full-height pill sticking out past the bar's curved end, because
-- ClipsDescendants clips to the square box, not the round corners. With the switch on, a fill is never narrower than
-- the bar is tall: its smallest shape is the circle that fits the bar's own end, and it grows from there to the full
-- bar at 100%. The client's UI/RoundFill puts it on a fill frame. Pure, so tests/specs/BarRoundRules.spec.luau
-- covers it.
local BarRoundRules = {}

BarRoundRules.FLAG = "barRound"

-- The fill's width as a share of the bar (0 to 1) and whether it shows, for `share` (0 to 1) done on a bar whose
-- height is `ratio` of its width (AbsoluteSize.Y / AbsoluteSize.X: unit free, so UIScale does not matter).
-- Off: the old fill, `share` itself, always shown.
function BarRoundRules.width(share: number, ratio: number, on: boolean): (number, boolean)
	local s = if share ~= share then 0 else math.clamp(share, 0, 1)
	if not on then
		return s, true
	end
	if s <= 0 then
		return 0, false
	end
	local r = if ratio ~= ratio then 0 else math.clamp(ratio, 0, 1)
	-- r at the first step (a circle as tall as the bar), the whole bar when full
	return r + s * (1 - r), true
end

return table.freeze(BarRoundRules)
