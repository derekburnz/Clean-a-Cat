-- purchases while the save store fails, players leave and come back, Roblox sends a receipt again and twice at once
math.randomseed(mode.seed or 1)
boot() task.wait(3)
local Products = S("Products")
local MS = game:GetService("MarketplaceService")
say("game", game.GameId, "CrateOne", Products.IDS.CrateOne, "handler", MS.ProcessReceipt ~= nil)
local keys = { "CrateOne", "CrateFive", "ThankYou", "FinishTier1", "FinishTier3", "StylishPack" }
local open, granted, nextId = {}, {}, 1 -- open[id] = {key, player id}: receipts Roblox still holds
local bought = {}
local function kindCount(s) local n = (s.crates.normal or 0) return n, #(s.receipts) end
local ids = { 201, 202 }
local start = {}
for _, id in ids do local r = rich({ coins = 1000 }) r.crates.normal = 0 r.receipts = {} r.returnGift = true net.put(id, r) end
local on = {}
local function deliver(id, twice)
	local b = open[id] if b == nil then return end
	for _ = 1, if twice then 2 else 1 do
		task.spawn(function()
			local ok, res = pcall(MS.ProcessReceipt, { PurchaseId = "pid" .. id, ProductId = Products.IDS[b.key], PlayerId = b.pid, CurrencySpent = 49, CurrencyType = Enum.CurrencyType.Robux, PlaceIdWherePurchased = 1 })
			if not ok then say("RECEIPT ERROR", res) elseif res == Enum.ProductPurchaseDecision.PurchaseGranted then if open[id] then open[id] = nil granted[id] = b end end
		end)
	end
end
local function come(pid)
	on[pid] = join("P" .. pid, pid)
	task.delay(1, function() for id, b in open do if b.pid == pid then deliver(id, math.random() < 0.3) end end end)
end
for _, id in ids do come(id) end
task.wait(4)
-- the store fails for random stretches
local stop = false
task.spawn(function() while not stop do net.isDown = false task.wait(math.random() * 40) net.isDown = if math.random() < 0.5 then true else function() return math.random() < 0.6 end task.wait(math.random() * 40) end net.isDown = false end)
local total = 0
local endAt = os.clock() + (mode.min or 20) * 60
while os.clock() < endAt do
	task.wait(math.random() * 12)
	local pid = pick and ids[1] or ids[math.random(#ids)]
	local r = math.random()
	if on[pid] == nil then come(pid)
	elseif r < 0.55 then local k = keys[math.random(#keys)] open[nextId] = { key = k, pid = pid } total += 1 deliver(nextId, math.random() < 0.2) nextId += 1
	elseif r < 0.75 then local b = on[pid] on[pid] = nil b:leave(true)
	elseif r < 0.85 then for id, b in open do if b.pid == pid then deliver(id, math.random() < 0.5) end end end
end
stop = true net.isDown = false task.wait(60)
net.isDown = false
for _, id in ids do if on[id] == nil then come(id) end end
for _ = 1, 6 do task.wait(30) for id in open do deliver(id) end end
for _, id in ids do if on[id] then on[id]:leave(true) end end
task.wait(40)
for _, pid in ids do
	local want = { normal = 0, thanks = 0 }
	for _, set in { open, granted } do for id, b in set do if b.pid == pid then
		if set == open then say("NEVER GRANTED", id, b.key) end
		if b.key == "CrateOne" then want.normal += 1 elseif b.key == "CrateFive" then want.normal += 5 elseif b.key == "ThankYou" then want.thanks += 1 end end end end
	local s = net.stored(pid)
	local th = s.thanks and (s.thanks.total or s.thanks.count or s.thanks.n)
	say(if want.normal == s.crates.normal then "OK" else "DIFF", pid, "crates want", want.normal, "have", s.crates.normal, "thanks want", want.thanks, "have", type(s.thanks) == "table" and game:GetService("HttpService"):JSONEncode(s.thanks) or tostring(s.thanks), th, "receipts", #s.receipts)
end
say("TOTAL bought", total, "failed calls", net.failed, "kicks", #UIShim.kicks)
