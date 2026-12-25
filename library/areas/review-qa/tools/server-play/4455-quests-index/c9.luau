-- c9: everything waiting at once: what Claim all pays and what it says; then the permanent bonuses before and after
boot() task.wait(4)
local D, C, AR = all.DataService, S("CatRules"), S("AchievementRules")
local index = {} for _, l in C.roster() do for _, c in l do index[c] = { washed = true, resident = false } end end
for _, c in C.specialCats() do index[c] = { washed = true, resident = false } end
local sv = rich({ coins = 1000, save = { index = index, achievements = { counts = { wash = 1000, stars = 600, coins = 1000000, crates = 150, dirty = 250, bows = 500 }, tiers = {} } } })
sv.pets = {} sv.workers = {} D.stored[501] = sv
local b = join("Ann", 501) b:open() task.wait(8)
local function crates() local o = {} for k, n in b:save().crates do table.insert(o, k .. "=" .. n) end table.sort(o) return table.concat(o, " ") end
local function perks() local o = {} for k, v in all.PetService.perks(b.p) do table.insert(o, `{k}={v}`) end table.sort(o) return table.concat(o, " ") .. " HandSpeed " .. tostring(b:attr("HandSpeed")) .. " rarer " .. tostring(b:attr(C.RARER_ATTRIBUTE)) end
for _, kind in { "index", "achievements", "playGifts" } do
	for round = 1, 8 do
		local c0, k0, p0 = b:save().coins, crates(), perks()
		local n0 = #b.notices
		b:up("RequestClaimAll", kind) task.wait(3)
		if #b.notices == n0 then break end
		say("DONE", kind, "coins +" .. b:save().coins - c0) say("DONE   before", k0) say("DONE   after ", crates()) for i = n0 + 1, #b.notices do say("DONE   said", b.notices[i]) end
		say("DONE   perks", p0, "->", perks())
	end
end
say("DONE index tier now")
