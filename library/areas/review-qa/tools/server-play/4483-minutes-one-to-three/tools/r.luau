for _, g in player.PlayerGui:GetChildren() do if string.find(g.Name, "Loading") then g:Destroy() end end
local sv = S("SaveSchema").template(0) sv.createdAt = os.time() sv.suds = 2 sv.sudsNamed = true sv.coins = 1000 Data.e2eLoad(player, sv) task.wait(1) Remotes = S("Remotes")
local GR = S("GuideRules")
for _ = 1, 2 do all.SpaService.washed:Fire(player, { wash = 1, any = 1 }) task.wait(0.3) end
local s = Data.get(player)
say("guide", s.guide and s.guide.at, s.guide and s.guide.count, "wait", s.guideWait and s.guideWait.id, "flags", LiveFlags.read(), "ready attr", player:GetAttribute("GuideReady"))
local last = ""
local RS = game:GetService("ReplicatedStorage")
for i = 1, 50 do task.wait(1)
	local b = UI.shownBubble()
	local k = tostring(b and b.id) .. " claim " .. tostring(UI.claimButton() ~= nil) .. " blocked " .. tostring(UI.bubbleBlocked()) .. " coins " .. tostring(player:GetAttribute("Coins")) .. " suds " .. tostring(player:GetAttribute("SudsStage")) .. " box " .. tostring(player:GetAttribute("SudsBox"))
	if k ~= last then last = k say("CARD", i, k, "at", player:GetAttribute("GuideAt")) end
	if i == 25 then RS:SetAttribute("LiveFlag_cardAfterClaim", false) say("switch off") end
end
say("end", last) DONE = true
