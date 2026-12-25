for _, g in player.PlayerGui:GetChildren() do if string.find(g.Name, "Loading") then g:Destroy() end end
Data.e2eLoad(player, nil) task.wait(1) Remotes = S("Remotes")
local GR = S("GuideRules")
for _ = 1, 2 do all.SpaService.washed:Fire(player, { wash = 1, any = 1 }) task.wait(0.3) end
local s = Data.get(player)
say("guide", s.guide and s.guide.at, s.guide and s.guide.count, "wait", s.guideWait and s.guideWait.id, "flags", LiveFlags.read(), "ready attr", player:GetAttribute("GuideReady"))
UIShim.fire(UIShim.eventOf(Remotes.event("RequestGuideClaim"), "OnServerEvent"), player) task.wait(0.5)
say("after fire", s.guide.at, player:GetAttribute("GuideAt"), s.coins)
Remotes.event("RequestGuideClaim"):FireServer() task.wait(0.5)
say("after server", s.guide.at, player:GetAttribute("GuideAt"), s.coins)
