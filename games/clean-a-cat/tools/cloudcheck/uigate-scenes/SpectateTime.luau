--!nocheck
-- SpectateTime (issue 4714, switch ownerSpectateTime; Derek 2026-12-25: "make owner mode show the playtime of player
-- currently spectating"): the plate above the owner's spectate bar with the longest words, and for a new player. Then
-- SpectateTimeLive drives the real SpectateController with this scene as the server, and fails (a script error, which
-- the gate counts) when the clock does not count with real time, a switch to another player shows the last one's
-- numbers for even a moment, a late answer about someone else is shown, a watched player who leaves keeps their
-- numbers up, Exit leaves the plate, an answer that never came is not asked for again, or the switch off shows it.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Rules = UIShim.require("ReplicatedStorage.Shared.OwnerModeRules")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
local SpectateBar = UIShim.require(CLIENT .. "UI.SpectateBar")

local function still(total, visit)
	return function()
		SpectateBar.show("Whiskers123")
		SpectateBar.time(Rules.timeWords(total, visit))
	end
end

-- The remotes folder, when this scene made it: gone again after the scene, as a later one that starts a controller waits
-- for ever for its own remote in a folder that stands (issue 4890).
local own = nil
local function remote(name)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		own = own or Instance.new("Folder")
		folder = own
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	local event = folder:FindFirstChild(name)
	if event == nil then
		event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	return event
end

-- The controller as Main.client starts it, once: its Settings listener and its three buttons kept for the scene.
local pickRow, buttons = nil, nil
local function controller()
	if pickRow then
		return
	end
	local SettingsCard = UIShim.require(CLIENT .. "UI.Settings")
	local Controller = UIShim.require(CLIENT .. "Controllers.SpectateController")
	remote(Rules.SPECTATE_REMOTE)
	remote(Rules.TIME_REMOTE)
	local onOwner, setHandlers = SettingsCard.onOwner, SpectateBar.setHandlers
	rawset(SettingsCard, "onOwner", function(fn)
		pickRow = fn
	end)
	rawset(SpectateBar, "setHandlers", function(prev, next, exit)
		buttons = { prev = prev, next = next, exit = exit }
		setHandlers(prev, next, exit)
	end)
	Controller.Start()
	rawset(SettingsCard, "onOwner", onOwner)
	rawset(SpectateBar, "setHandlers", setHandlers)
end

-- What the plate says now: "visit | total", or nil when it is not up.
local function plate()
	local gui = Players.LocalPlayer.PlayerGui:FindFirstChild("SpectateBar")
	local time = gui and gui:FindFirstChild("Time")
	if time == nil or not gui.Enabled or not time.Visible then
		return nil
	end
	return `{time.Visit.Text} | {time.Total.Text}`
end
local WAITING = "This visit ... | Total ..."

local function live()
	local made, asked = {}, {}
	local lookup = UIShim.classMethods.GetPlayerByUserId
	local realLookup, realFire = lookup.fn, nil
	local function person(name, id)
		local player = Instance.new("Player")
		player.Name, player.DisplayName, player.UserId = name, name, id
		player.Parent = Players
		table.insert(made, player)
		return player
	end
	local function want(when, expected)
		local got = plate()
		if got ~= expected then
			error(`spectateTime: {when}: the plate says {got}, not {expected}`, 0)
		end
	end
	local function answer(id, total, visit)
		UIShim.fire(remote(Rules.TIME_REMOTE).OnClientEvent, id, total, visit)
	end
	local ok, why = false, "the scene stopped part way, waiting for something"
	h.flag("ownerSpectate", true)
	h.flag("ownerSpectateTime", true)
	Players.LocalPlayer:SetAttribute(Rules.OWNER_ATTRIBUTE, true)
	lookup.fn = function(self, id)
		for _, player in made do
			if player.UserId == id and player.Parent == Players then
				return player
			end
		end
		return realLookup(self, id)
	end
	controller()
	local realEvent = Remotes.event
	rawset(Remotes, "event", function(name)
		if name == Rules.SPECTATE_REMOTE then
			return {
				FireServer = function(_, id)
					table.insert(asked, id or "stop")
				end,
			}
		end
		return realEvent(name)
	end)
	task.spawn(function()
		ok, why = pcall(function()
			local ann = person("Ann", 21)
			person("Bo", 22)
			pickRow("spectate", "21")
			want("before the answer", WAITING)
			answer(21, 3500, 60)
			want("at the answer", "This visit 1:00 | Total 58:20")
			UIShim.advance(65.3) -- off the full second, as the plate looks a few times a second
			want("65 s on", "This visit 2:05 | Total 59:25")
			buttons.next()
			want("on Next, before the answer", WAITING)
			answer(21, 3565, 125) -- Ann's, late
			want("at a late answer about the last player", WAITING)
			answer(22, 30, 30)
			want("at the second player's answer", "This visit 0:30 | Total 0:30 (new)")
			buttons.prev()
			UIShim.advance(3.5)
			want("with no answer yet", WAITING)
			if asked[#asked] ~= 21 or asked[#asked - 1] ~= 21 then
				error("spectateTime: an answer that never came was not asked for again", 0)
			end
			answer(21, 4000, 500)
			want("at the answer to that", "This visit 8:20 | Total 1h 06m")
			UIShim.fire(Players.PlayerRemoving, ann)
			ann.Parent = nil
			UIShim.advance(0.1)
			want("after the watched player left", WAITING)
			answer(22, 130, 130)
			want("on the next player", "This visit 2:10 | Total 2:10 (new)")
			-- set by hand and put back: h.flag never turns off a switch the dev state sizes keep on
			ReplicatedStorage:SetAttribute("LiveFlag_ownerSpectateTime", false)
			UIShim.advance(0.5)
			want("with the switch off", nil)
			ReplicatedStorage:SetAttribute("LiveFlag_ownerSpectateTime", true)
			UIShim.advance(0.5)
			buttons.exit()
			UIShim.advance(0.5)
			want("after Exit", nil)
			if asked[#asked] ~= "stop" then
				error("spectateTime: Exit did not tell the server", 0)
			end
		end)
	end)
	rawset(Remotes, "event", realEvent)
	lookup.fn = realLookup
	for _, player in made do
		player:Destroy()
	end
	Players.LocalPlayer:SetAttribute(Rules.OWNER_ATTRIBUTE, nil)
	if own then
		own.Parent = nil
	end
	if not ok then
		error(why, 0)
	end
end

return {
	scenes = {
		{ "SpectateTime", still(3687500, 37254) },
		{ "SpectateTimeNew", still(3599, 3599) },
		{ "SpectateTimeLive", live },
	},
	close = function()
		SpectateBar.show(nil)
		SpectateBar.time(nil)
	end,
}
