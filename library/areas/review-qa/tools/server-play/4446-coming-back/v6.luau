-- the advent calendar after Christmas: what opens (server) and what the card, tabs and booth say (client)
_G.WITHCLIENT = true
UIShim.headless = true
local H = 3600
boot()
local AR, AV = S("AdventRules"), S("AdventViewRules")
local t0 = 1798221600 - 13 * H -- Dec 25 midnight ET
local span = AR.span(LiveFlags.isOn(AR.LONG_FLAG), LiveFlags.isOn(AR.TODAY_FLAG))
for _, h in { -2, -0.1, 0.1, 12, 23.9, 24.1, 36, 48.1, 72, 24 * 9 + 18, 24 * 9 + 19.1 } do
	local at = t0 + h * H
	local open = {}
	for d = 1, 24 do if AR.canOpen(d, {}, at, AR.running(true, true, at), span) then table.insert(open, d) end end
	print("INFO", os.date("!%b %d %H:%M ET", at - 5 * H), "running", AR.running(true, true, at), "offered", AV.offered(true, true, at), "new player can open", table.concat(open, " "), "next", AR.nextAt(at, span))
end
local want = { AdventController = true, UIController = true, HudController = true, WalletController = true, CheckinController = true }
local skip = {} for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
UIShim.setDate(t0 + (mode.h or 36) * H)
local s = rich({}) s.adventOpened = mode.new and {} or { 1, 2, 3, 10, 23 } s.quests.tz = -5 all.DataService.stored[101] = s
bootClient(skip)
local a = join("Ann", 101, { first = true }) a:open() task.wait(3)
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return o == gui end
local function words(w) local t = {} for _, d in gui:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and #d.Text > 0 and vis(d) and string.find(d:GetFullName(), w, 1, true) then table.insert(t, d.Text) end end return table.concat(t, " ~ ") end
UI.open("Checkin") task.wait(1) say("INFO daily:", words("Checkin"):sub(1, 400)) UI.closeAll() task.wait(0.5)
UI.open("Advent") task.wait(1) say("INFO advent open", UI.isOpen("Advent"), words("Advent"):sub(1, 600))
for _, d in { 24, 25, 1, 11 } do local c = a:save().coins a:up("OpenAdventDoor", d) a:up(AR.REMOTE, d) task.wait(1.2) say("INFO asked door", d, "opened list", table.concat(a:save().adventOpened, " ")) end
task.wait(1) say("INFO after:", words("Advent"):sub(1, 300))
say("DONE")
