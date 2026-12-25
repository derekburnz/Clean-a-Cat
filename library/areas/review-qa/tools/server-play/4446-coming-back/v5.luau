-- what a returning player sees: the whole client on the real server, a day later, with everything ended while away
_G.WITHCLIENT = true
UIShim.headless = true
local H = 3600
boot()
UIShim.setDate(1798221600 + (mode.day or 1) * 24 * H + (mode.hour or 0) * H)
local now = os.time()
local s = rich({ coins = 5000 })
s.createdAt = now - (mode.away or 24) * H - 600 s.lastSeen = now - (mode.away or 24) * H s.quests.tz = -5
s.pets = { { id = 1, kind = "Blaze", star = 1, slot = "player" }, { id = 2, kind = "Blaze", star = 2 } } s.nextPetId = 3
s.stations.SpaTier3 = nil s.stations.PottedPlants = nil
s.builds = { room = { item = "SpaTier3", startAt = now - 30 * H, endsAt = now - 20 * H }, station = { item = "PottedPlants", startAt = now - 30 * H, endsAt = now - 21 * H } }
s.expeditions = { wins = {}, crews = { ["1"] = { key = "hard", pets = { 2 }, startAt = now - 24 * H, endsAt = now - 22 * H } } }
s.checkin = { days = 2, lastDay = (now - 5 * H) // 86400 - 1, lucky = 1200 }
s.visits = mode.visits or 3
all.DataService.stored[101] = s
game:GetService("ContentProvider").RequestQueueSize = 0
local want = {} for _, n in { "UIController", "HudController", "WalletController", "CheckinController", "AdventController", "AskController", "BuildWindowController", "BuildBoardController", "PetsController", "CrateController", "ExpeditionController", "QuestsController", "GuideController", "PlayGiftController", "ReturnGiftController", "TomorrowController", "StarterController", "StarterAdController", "BoardController", "CatPassController", "WindowController", "EventController", "DayController", "NotifyAskController", "LikeAskController" } do want[n] = true end
local skip = {} for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
local a = join("Ann", 101, { first = true })
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end if o:IsA("CanvasGroup") and o.GroupTransparency > 0.95 then return false end o = o.Parent end return o == gui end
local LS = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.LoadingScreen") local was, pressed, popWas
local seen, t0 = {}, os.clock()
local cp = game:GetService("ContentProvider")
while os.clock() - t0 < (mode.secs or 60) do
	cp.RequestQueueSize = 0
	for _, w in UI.windowNames() do if UI.isOpen(w) and not seen["w" .. w] then seen["w" .. w] = true say("OPEN WINDOW", w) end end
	local up = LS.up() if up ~= was then was = up say("SCREEN", up) end
	if mode.skip and not pressed and os.clock() - t0 > mode.skip then pressed = true
		UIShim.fire(game:GetService("UserInputService").InputBegan, { UserInputType = Enum.UserInputType.Touch }, false)
		for _, d in gui:GetDescendants() do if d.Name == "Skip" and d:IsA("GuiButton") and string.find(d:GetFullName(), "LoadingScreen") then UIShim.fire(UIShim.eventOf(d, "Activated")) say("skip pressed") end end end
	local list = {}
	for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then for _, d in g:GetDescendants() do table.insert(list, d) end end end
	local pop = false
	for _, d in list do if d.Name == "RewardPop" and vis(d) then pop = true end end
	if pop ~= popWas then popWas = pop say("POP", pop) end
	for _, d in list do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and #d.Text > 1 and d.TextTransparency < 0.95 and vis(d) then
			local path = d:GetFullName():gsub("^.-PlayerGui%.", "")
			local k = path:match("^[^%.]+") .. "|" .. d.Text:gsub("%d", "#")
			if not seen[k] then seen[k] = true say("SEE", d.Text:gsub("\n", " / "), "   [" .. path:sub(1, 70) .. "]") end
		end
	end
	task.wait(os.clock() - t0 < 6 and 1 or 3)
end
local v = a:save()
say("INFO lucky", v.checkin.lucky, "crates", v.crates.normal, "returnGift", v.returnGift, "ready", v.readyBuilds and (v.readyBuilds.SpaTier3 or 0) > 0, v.readyBuilds and (v.readyBuilds.PottedPlants or 0) > 0, "crew", v.expeditions.crews["1"] and v.expeditions.crews["1"].endsAt - os.time(), "AwayCoins", a:attr("AwayCoins"), "CheckinReady", a:attr("CheckinReady"))
say("DONE")
