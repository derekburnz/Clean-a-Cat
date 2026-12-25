-- wk: how many washes each weekly and daily quest takes, by the game's own rolls
local C, D = S("CatRules"), S("DirtRules")
local rng = Random.new(3) local function nx() return rng:NextNumber() end
for _, t in { 1, 3, 5, 6 } do local n = { 0, 0, 0, 0 } for _ = 1, 40000 do local c = C.roll(nx, false, t, 0, 1, nil) local d = D.roll(c, nx, nil, LiveFlags.isOn) n[d] = (n[d] or 0) + 1 end
say("DONE dirt share tier", t, n[1] / 400, n[2] / 400, n[3] / 400, n[4] / 400, "washes for 10 at level 4", 10 * 40000 / math.max(n[4], 1)) end
