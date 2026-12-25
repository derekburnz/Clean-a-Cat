local E = S("ExpeditionRules")
for _, e in E.LIST do local n = {} for i = 0, 9999 do local r = E.rollReward(e, i / 10000) n[r] = (n[r] or 0) + 1 end local t = {} for _, k in E.REWARD_ORDER do table.insert(t, `{k} {(n[k] or 0) / 100}/{e.odds[k] or 0}`) end say("INFO", e.key, table.concat(t, " ")) end
local r, lo, w = Random.new(), 0, 0 for _ = 1, 20000 do if r:NextNumber() < 0.4 then lo += 1 end end say("INFO rng", lo / 20000)
for _, c in { 0, 25, 50, 99, 100 } do local k = 0 for i = 0, 9999 do if E.succeeds(c, i / 10000) then k += 1 end end say("INFO chance", c, k / 100) end
