-- idx: can every cat, pet and look the Index counts be got? and how long a full set takes
local C, CR = S("CatRules"), S("CrateRules")
local tier = mode.tier or 5
math.randomseed(5)
for _, t in { 1, 2, 3, 4, 5, 6 } do
	local rng = Random.new(t) local seen, n, at = {}, 0, {}
	local need = {} for r, l in C.roster() do need[r] = #l end
	local left = 0 for _, k in need do left += k end
	local got = {}
	local rolls = 0
	while left > 0 and rolls < 400000 do rolls += 1 local c = C.roll(function() return rng:NextNumber() end, false, t, 0, 1, nil) if not seen[c] then seen[c] = true left -= 1 local r = C.rarityOf(c) got[r] = (got[r] or 0) + 1 if got[r] == need[r] then at[r] = rolls end end end
	local o = {} for r, k in need do table.insert(o, `{r} {got[r] or 0}/{k} at {at[r]}`) end table.sort(o)
	say("DONE tier", t, "left", left, table.concat(o, ", "))
	local lines = {} for _, l in C.boardLines(t, 0, 1) do table.insert(lines, `{l.rarity} {string.format("%.2f", l.percent)}`) end say("DONE   shown", table.concat(lines, ", "))
end
-- pets
for _, kind in CR.KINDS do local o = {} for _, l in CR.odds(kind) do table.insert(o, `{l.pet}:{l.percent}`) end say("DONE crate", kind, table.concat(o, " ")) end
