-- the away coins line of a returning player, with the loading screen really up and its Skip tapped
_G.WITHCLIENT = true
UIShim.headless = true
boot()
local s = rich({ coins = 5000 }) s.visits = 5
all.DataService.stored[101] = s
local want = { HudController = true, UIController = true, WalletController = true }
local skip = {}
for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
local LS = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.LoadingScreen")
local a = join("Ann", 101, { first = true })
a.p:SetAttribute("AwayCoins", 1240)
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return o == gui end
local function line() for _, d in gui:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "while away", 1, true) and vis(d) then return d.Text end end end
local t0, was, up = os.clock(), nil, nil
local tapped = false
while os.clock() - t0 < 30 do
	local l, u = line(), LS.up()
	if l ~= was or u ~= up then say(string.format("INFO %.1f s screen %s line %s", os.clock() - t0, tostring(u), tostring(l))) was, up = l, u end
	if mode.tap and not tapped and os.clock() - t0 > mode.tap then
		tapped = true
		UIShim.fire(game:GetService("UserInputService").InputBegan, { UserInputType = Enum.UserInputType.Touch }, false)
		for _, d in gui:GetDescendants() do if d.Name == "Skip" and d:IsA("GuiButton") then UIShim.fire(UIShim.eventOf(d, "Activated")) say("INFO skip pressed") end end
	end
	if mode.slow and u and os.clock() - t0 < mode.slow then game:GetService("ContentProvider").RequestQueueSize = 50 else game:GetService("ContentProvider").RequestQueueSize = 0 end
	task.wait(0.1)
end
say("DONE")
