-- ix: the real client and server: the Index's words on Lucky Day beside the queue window's and the server's own chance
_G.WITHCLIENT = true UIShim.headless = true
boot()
local want = { IndexController = true, IndexWindowController = true, UIController = true, GuideController = true }
local skip = {} for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
all.DataService.stored[101] = rich({ save = { index = { Muffin = { washed = true } }, guide = { at = S("GuideRules").baseFor(LiveFlags.isOn) + 30, count = 0 } } })
local a = join("Ann", 101, { first = true }) a:open() task.wait(4)
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local C, DR = S("CatRules"), S("DayRules")
UI.open("CatIndex") task.wait(1) UI.showIndexTab("Cats", "Rare", C.roster().Rare[1]) task.wait(1)
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function look(what)
	local out = {}
	for _, d in gui:GetDescendants() do if d:IsA("TextLabel") and (string.find(d.Text, "of customers") or string.find(d.Text, "Main Quest")) and not table.find(out, d.Text) then table.insert(out, d.Text) end end
	local r = DR.rush(RS:GetAttribute(DR.ATTRIBUTE), RS:GetAttribute(C.RUSH_ATTRIBUTE))
	local real for _, l in C.boardLines(a:attr(C.TIER_ATTRIBUTE), a:attr(C.RARER_ATTRIBUTE), r) do if l.rarity == "Rare" then real = C.percentText(l.percent) end end
	say("DONE", what, "event", tostring(RS:GetAttribute(DR.ATTRIBUTE)), "server rolls Rare", real, "| shown:", table.concat(out, " | "))
end
RS:SetAttribute(DR.ATTRIBUTE, nil) task.wait(0.5) look("no event")
RS:SetAttribute(DR.ATTRIBUTE, "LuckyDay") task.wait(0.5) look("Lucky Day")
RS:SetAttribute(DR.ATTRIBUTE, nil) task.wait(0.5) look("after")
