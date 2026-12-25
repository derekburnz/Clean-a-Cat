boot()
D = all.DataService D.LOAD = 0.3
for i = 1, 4 do D.stored[100 + i] = rich() end
UIShim.friends = true
D.stored[101].workers = {}
local P = {}
for i, n in { "Ann", "Bob", "Cat", "Dan" } do P[i] = join(n, 100 + i) task.wait(1) end
task.wait(5) P[1]:wash(20) task.wait(15)
local a, b, c, d = P[1], P[2], P[3], P[4]
say("friends", all.VisitService.areFriends(b.player or b.p, a.player or a.p))
-- two friends ask at the same tub in the same moment
local tub = SpaLayout.slotTubSpot(a:slot())
b:near(tub.Position) c:near(tub.Position + Vector3.new(3, 0, 0))
task.wait(0.3)
local ca, cb, cc = a:save().coins, b:save().coins, c:save().coins
b:up("RequestFriendWash") c:up("RequestFriendWash") b:up("RequestFriendWash")
task.wait(1)
say("progress", a:attr("FriendWash"), "Bob", table.concat(b.notices, "|"), "Cat", table.concat(c.notices, "|"), "Ann", table.concat(a.notices, "|"))
-- the owner washes meanwhile
a:wash(40)
task.wait(8)
say("coins", a:save().coins - ca, b:save().coins - cb, c:save().coins - cc, "progress", a:attr("FriendWash"))
say("Bob", table.concat(b.notices, "|")) say("Ann", table.concat(a.notices, "|"))
-- owner leaves in the middle of a friend wash, then another joins the plot at once
b:near(tub.Position) task.wait(1.2) b:up("RequestFriendWash") task.wait(3)
say("again", a:attr("FriendWash"))
local s = a:slot() a:leave()
local e = join("Eve", 105) task.wait(2)
say("Eve slot", e:slot(), "was", s, "progress", e:attr("FriendWash"), "Bob", b.notices[#b.notices])
-- two at one town gift
local folder = workspace:FindFirstChild(S("TownGiftRules").FOLDER)
local tries = 0
while (folder == nil or #folder:GetChildren() == 0) and tries < 90 do tries += 1 task.wait(1) for i, x in { b, c, d } do x.root.CFrame += Vector3.new((tries % 2) * 12 - 6, 0, 0) end folder = workspace:FindFirstChild(S("TownGiftRules").FOLDER) end
local gifts = if folder then folder:GetChildren() else {}
say("gifts", #gifts)
if gifts[1] then
	local at = gifts[1]:GetPivot().Position
	for _, x in { b, c, d } do x.root.CFrame = CFrame.new(at + Vector3.new(0, 2, 0)) end
	local n = {}
	for i, x in { b, c, d } do n[i] = x:save().townGifts and x:save().townGifts.count or 0 end
	task.wait(1.5)
	for i, x in { b, c, d } do say("gift count", i, n[i], "->", x:save().townGifts and x:save().townGifts.count or 0) end
	say("gone", gifts[1].Parent == nil)
end
