--!strict
-- TierClearRules (switch tierClear, issue 3358; Derek 2026-12-16: "make the spa tier 2 goals at top more obvious on
-- whats needed" and "it says tier 2 some places and level 2 some other places make it more consistent"). Pure words
-- for the Build window's spa bar: one word ("Level") for a spa tier, the count as "1/3 built", and one line saying
-- what to build next. UI/BuildWindow draws them; nothing here fires a remote or decides an outcome.
local TierClearRules = {}

TierClearRules.FLAG = "tierClear"
-- (switch levelEvery, issue 3706; live bug hunt 2026-12-20) "Level" on the running build's pill too, and the bar
-- counts a tier up's own pieces (x/3) while it is built or waits for its tap, not "1/1"
TierClearRules.EVERY_FLAG = "levelEvery"

-- "Spa Tier 2" and "Tier 3" read "Spa Level 2" and "Level 3".
function TierClearRules.level(text: string): string
	return (string.gsub(text, "%f[%a]Tier (%d)", "Level %1"))
end

-- (switch rightWords, issue 3890; Studio bug run 2026-12-22) The bar's name read "Spa Level 2" while rows under it said
-- "Locked until Level 2": the bar names the level being worked towards. Now it says both, as a row's step does
-- ("2 → 3"): "Spa Level 1 → 2".
TierClearRules.STEP_FLAG = "rightWords"
function TierClearRules.step(text: string): string
	return (
		string.gsub(text, "(%d+)$", function(digits: string): string
			local to = tonumber(digits) or 1
			return if to > 1 then `{to - 1} → {to}` else digits
		end)
	)
end

-- The bar's count: "1/3 built".
function TierClearRules.count(done: number, total: number): string
	return `{done}/{total} built`
end

-- What to do now: the first piece not built yet, "Next: Second Tub". Nothing when every piece stands.
function TierClearRules.nextLine(pieces: { any }?): string?
	local list: { any } = pieces or {}
	for _, piece: { done: boolean, name: string? } in list do
		if not piece.done then
			return `Next: {piece.name or "the next piece"}`
		end
	end
	return nil
end

return TierClearRules
