_G.WITHCLIENT = true
UIShim.headless = true
boot()
local save = rich({ coins = 100000 })
save.pets = mode.fresh and {} or save.pets
all.DataService.stored[101] = save
local pid = 101
bootClient({ CustomerWalkController = true, OutdoorWalkController = true, AudioController = true, AdventBoardController = true, StreetDressController = true })
print("booted")
local a = join("Ann", pid, { first = true })
a:open() task.wait(3)
for n in ctl do end
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
ctl.CrateShelfController.show()
task.wait(2)
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function find(name) for _, d in gui:GetDescendants() do if d:IsA("TextButton") and string.find(d:GetFullName(), "CrateShelf") then print(d:GetFullName(), d.Name, d.Text) end end end
find()
