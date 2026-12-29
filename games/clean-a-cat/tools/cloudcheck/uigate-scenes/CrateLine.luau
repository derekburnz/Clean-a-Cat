--!nocheck
-- CrateLine (issue 4947, switch crateLineRight): a player with no pets redeems a code for 3 Bubble Crates while they
-- hold a Gift Crate. The real CrateController runs; the crates come in as the server sends them, as the player's own
-- attributes. Each scene fails on a miss.
--   CrateLineCode     nothing comes up over the code's answer while the Shop is open
--   CrateLineShut     the Shop is shut: "You got 3 Bubble Crates!", "Open them in Pets", with the Bubble Crate
--   CrateLineTwo      two codes, two kinds, before the Shop is shut: one pop up, "You got 4 crates!"
--   CrateLineOpened   a crate was opened by then: no pop up
--   CrateLineOff      the switch off: the old line at once
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Controller = h.UIShim.require(CLIENT .. "Controllers.CrateController")
local CrateRules = h.UIShim.require(SHARED .. "CrateRules")
local Icons = h.UIShim.require(CLIENT .. "UI.HUD.Icons")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"crateNow",
	"giftOnce",
	"cratePopOnce",
	"visitorPopOnce",
	"crateOneLine",
	"toastCards",
	"rewardPop",
	"rewardBurst",
	"popRight",
	"popsWait", -- the pop up stays until it is tapped, so the picture and the checks have it
	"codes",
	"shopLook",
	"codesTidy",
	"codeWhy",
	"codeRewards",
}
local USED = { { code = "FIRSTCODE", icon = "CrateBubble", amount = "x3", name = "Bubble Crate" } }

local heard = {} -- the controller's remote handlers, by name
local links = nil -- what its Start connected, cut again by close
local ran = false

local function check(ok, what)
	if not ok then
		error(`crateLineRight: {what}`, 0)
	end
end

local function set(kind, count)
	player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, count)
end

-- Runs `fn` with the game's remotes held here and every connection it makes kept, so close can cut them.
local function listen(fn)
	local signals = getmetatable(player:GetAttributeChangedSignal("CrateLine"))
	local connect, event = signals.Connect, Remotes.event
	links = links or {}
	signals.Connect = function(self, handler)
		local link = connect(self, handler)
		table.insert(links, link)
		return link
	end
	rawset(Remotes, "event", function(name)
		return {
			FireServer = function() end,
			OnClientEvent = {
				Connect = function(_, handler)
					heard[name] = handler
					return { Disconnect = function() end }
				end,
			},
		}
	end)
	local ok, problem = pcall(fn)
	signals.Connect = connect
	rawset(Remotes, "event", event)
	if not ok then
		error(problem, 0)
	end
end

local function pop()
	local layer = player.PlayerGui:FindFirstChild("RewardPopLayer")
	return layer and layer:FindFirstChild("RewardPop")
end

local function says(back, words)
	for _, piece in back:GetDescendants() do
		-- (popSteady) a long title is broken over two lines
		if piece:IsA("TextLabel") and string.gsub(piece.Text, "\n", " ") == words then
			return true
		end
	end
	return false
end

local function shows(back, icon)
	for _, piece in back:GetDescendants() do
		if piece:IsA("ImageLabel") and piece.Image == Icons.IMAGES[icon] then
			return true
		end
	end
	return false
end

-- One Gift Crate held from before, no pets, the Shop open on its Codes tab.
local function start(right)
	h.storeTabsState(false)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("crateLineRight", right)
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_crateNotes", false) -- (issue 5137) it replaces this line
	for _, kind in CrateRules.KINDS do
		set(kind, 0)
	end
	set("gift", 1)
	listen(function()
		if not ran then
			ran = true
			Controller.Init({})
		end
		heard.Pets({})
		Controller.Start()
		h.UIShim.advance(0.1)
	end)
	h.UI.open("Shop")
	h.UI.showShopTab("Codes")
	h.UIShim.advance(0.5)
end

local function code()
	set("normal", 3)
	h.UI.setCodes(true, "CrateBubble", USED, nil, "3 Bubble Crates")
	h.UIShim.advance(1.2)
end

local function shut()
	h.UI.close("Shop")
	h.UIShim.advance(1.2)
end

return {
	scenes = {
		{
			"CrateLineCode",
			function()
				start(true)
				code()
				check(pop() == nil, "a pop up covers the code's answer")
				local said = false
				for _, label in player.PlayerGui:GetDescendants() do
					said = said
						or (label:IsA("TextLabel") and label.Text == "You got 3 Bubble Crates!")
				end
				check(said, "the Codes tab does not say what the code gave")
			end,
		},
		{
			"CrateLineShut",
			function()
				start(true)
				code()
				shut()
				local back = pop()
				check(back, "no pop up once the Shop is shut")
				check(
					says(back, "You got 3 Bubble Crates!"),
					"the pop up does not say 3 Bubble Crates"
				)
				check(says(back, "Open them in Pets"), "the pop up does not say where they are")
				check(shows(back, "CrateBubble"), "the pop up shows another crate")
			end,
		},
		{
			"CrateLineTwo",
			function()
				start(true)
				code()
				set("good", 1)
				h.UIShim.advance(1.2)
				check(pop() == nil, "a pop up covers the second code's answer")
				shut()
				local back = pop()
				check(back and says(back, "You got 4 crates!"), "the pop up does not say 4 crates")
				check(
					shows(back, "CrateRoyal"),
					"the pop up does not show the best crate that came"
				)
				h.UI.closePop()
				h.UIShim.advance(1)
				check(pop() == nil, "a second pop up follows")
			end,
		},
		{
			"CrateLineOpened",
			function()
				start(true)
				code()
				heard.Pets({ { id = 1, kind = "Clover", star = 1 } })
				set("normal", 2)
				shut()
				check(pop() == nil, "a pop up after a crate was opened")
			end,
		},
		{
			"CrateLineOff",
			function()
				start(false)
				if LiveFlags.isOn("crateLineRight") then
					return -- dev's sizes hold every switch on
				end
				code()
				local back = pop()
				check(
					back and says(back, "You got a crate!"),
					"the old line is gone with the switch off"
				)
			end,
		},
	},
	-- only what this file made (Scenes.close runs every file's close after every scene)
	close = function()
		if links == nil then
			return
		end
		for _, link in links do
			link:Disconnect()
		end
		links = nil
		for _, kind in CrateRules.KINDS do
			set(kind, nil)
		end
		h.UI.closePop()
		h.UI.setCodes(nil, nil, {})
		h.UI.setPetCrates(nil, 0)
		h.UI.setSideAlert("Pets", false)
	end,
}
