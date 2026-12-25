-- wq: quests over a day and week change, all quests done, crate once; a book emptied of facts; rejoins at the edge; other switches off
boot() task.wait(3)
local QR = S("QuestRules") local D = all.DataService local Spa = all.SpaService
local id = 700
local sv = rich({ coins = 0 }) sv.workers = {} sv.pets = {} D.stored[id] = sv
local b = join("Wen", id) b:open()
local paid = 0
all.Telemetry.onEconomy(function(p, c, f, t, sku, a) if sku == "quest_reward" then paid += a end end)
local crates = function() local s = b:save() return s.crates.garden + s.crates.normal end
local function wash(f) Spa.washed:Fire(b.p, f) task.wait(0.05) end
local all1 = { wash = 1, bow = 1, dirty = 1, dirt4 = 1, threeStars = 1, early = 1, special = 1 }
for day = 0, 9 do
	local s = b:save()
	local c0, p0 = crates(), paid
	local want = 0 for _, q in QR.open(s.quests, LiveFlags.isOn) do if not s.quests.claimed[q.id] then want += q.coins end end
	local wk = s.quests.weeklyCrate
	local ids = table.concat(s.quests.daily, ",")
	for _ = 1, 25 do wash(all1) end
	b:leave() task.wait(20) b = join("Wen", id) b:open() s = b:save()
	for _ = 1, 25 do wash(all1) end
	local left = 0 for _, q in QR.open(s.quests, LiveFlags.isOn) do if not s.quests.claimed[q.id] then left += 1 end end
	local gave = crates() - c0
	say("DONE day", day, ids, "paid", paid - p0, "want", want, "crates", gave, "left", left, (paid - p0 ~= want or left > 0 or gave ~= (if wk then 0 else 1)) and "PROBLEM" or "ok")
	-- the next day: move the book back one day (as the clock moving on); every 7th a week too
	s.quests.day -= 1 if day % 4 == 3 then s.quests.week -= 1 end
	task.wait(65) -- the minute's look
end
