--!nocheck
-- joincheck.luau (issue 4241), run by joincheck.mjs after the UI gate's setup with dev's switches. Starts every client
-- controller the way Main.client does, taps nothing, lets time pass and reports every window that is open:
--   a new player (tutorial not done) and a returning mid-game player with everything offered, each watched at
--   5 seconds, 30 seconds and 4 minutes after the join.
-- "No menu opens by itself" (library/vault/recurring/menu-opens-by-itself.md): a window opens from a tap or from a
-- ring the player walked into, never from joining or from waiting. The character stands far from every ring.
-- Then two dates pass while the returning player's game is open (issues 4388 and 4389): the launch sale's end, after
-- which the Shop shows no sale tag, and the CatPass season's end, after which the Index still knows the looks owned
-- and a Shop open on its CatPass tab shows Featured with that tab gone (issue 4804).
-- Between them one tap on the Starter Pack's pile (issue 4747) sends the server one RequestStarter and opens nothing.
-- And the Shop's page (shopPage, issue 4752) as its real controllers draw it: a way in lands on its section, and one
-- click on each price asks for that thing once and leaves the page where it stands.
-- Prints "CHECK <state>:<seconds>" per look and "FAIL <state>:<seconds>:<Window> open with no tap".
-- SELFTEST (set by joincheck.mjs --selftest): a window is opened from a timer; the check must report it.
local h, UIShim, SELFTEST = ...
local UI = h.UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local need = function(path: string): any
	return UIShim.require(path)
end

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
end

-- every remote, as the server's NetService makes them, so no controller waits forever for one
do
	local Remotes = need("ReplicatedStorage.Shared.Remotes")
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

-- a character far from every ring and station
local character = Instance.new("Model")
character.Name = player.Name
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Anchored = true
root.Size = Vector3.new(2, 2, 1)
root.CFrame = CFrame.new(4000, 3, 4000)
root.Parent = character
character.PrimaryPart = root
character.Parent = Workspace
player.Character = character

-- ten minutes before the launch sale ends: the two watches below take eight
local SaleRules = need("ReplicatedStorage.Shared.SaleRules")
UIShim.setDate(SaleRules.ENDS_AT - 600)

-- the gate's setup has built the UI; UIController would build all of it a second time, and a tap would be told twice
UI.init = function() end

-- every controller, loaded, Init then Start, as Main.client does. One that cannot load in the cloud's stand-in for
-- Roblox is noted and left out: the check then says how many it started.
local folder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local CONTROLLERS = "StarterPlayer.StarterPlayerScripts.Client.Controllers."
local names: { string } = {}
for _, child in folder:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(names, child.Name)
	end
end
table.sort(names)
local all: { [string]: any } = {}
local started = 0
-- Each step runs in a thread of its own: a controller that waits at start (for a remote, a child, the character)
-- parks only itself, as in the game, and still counts as started.
local function step(what: string, name: string, fn: (...any) -> ...any, ...: any): (boolean, any)
	local done, ok, result = false, true, nil
	local args = table.pack(...)
	task.spawn(function()
		ok, result = pcall(fn, table.unpack(args, 1, args.n))
		done = true
	end)
	if not done then
		UIShim.advance(0.1)
	end
	if done and not ok then
		out(`NOTE {name}.{what}: {result}`)
		return false, nil
	end
	return true, if done then result else nil
end
for _, name in names do
	local ok, mod = step("require", name, need, CONTROLLERS .. name)
	if ok and type(mod) == "table" then
		all[name] = mod
	elseif ok then
		out(`NOTE {name}.require: did not come back`)
	end
end
for _, name in names do
	local mod = all[name]
	if mod and mod.Init and not step("Init", name, mod.Init, all) then
		all[name] = nil
	end
end
for _, name in names do
	local mod = all[name]
	if mod and (mod.Start == nil or step("Start", name, mod.Start)) then
		started += 1
	end
end
out(`STARTED {started} of {#names}`)

local function look(state: string, at: number)
	out(`CHECK {state}:{at}`)
	for _, name in UI.windowNames() do
		if UI.isOpen(name) then
			out(`FAIL {state}:{at}:{name} open with no tap`)
		end
	end
end
local function watch(state: string)
	UI.closeAll()
	UIShim.advance(0.5)
	if SELFTEST then
		task.delay(2, function()
			UI.open(UI.windowNames()[1])
		end)
	end
	UIShim.advance(5)
	look(state, 5)
	UIShim.advance(25, 0.25)
	look(state, 30)
	UIShim.advance(210, 1)
	look(state, 240)
end

-- 1. a new player: tutorial not done, nothing owned
player:SetAttribute("TutorialDone", false)
watch("new")

-- 2. a returning mid-game player with everything offered (the navigation crawler's state)
h.allButtons(true)
UI.setCoins(3783)
player:SetAttribute("TutorialDone", true)
pcall(function()
	UI.setInvite(true)
end)
watch("returning")

-- (issue 4747) the Starter Pack's pile, tapped once: with the real controllers the server hears one RequestStarter, which
-- opens Roblox's buy prompt (playcheck's starter play), and no window of ours comes first
if not SELFTEST then
	local StarterRules = need("ReplicatedStorage.Shared.StarterRules")
	local StarterStackRules = need("ReplicatedStorage.Shared.StarterStackRules")
	local Remotes = need("ReplicatedStorage.Shared.Remotes")
	if need("ReplicatedStorage.Shared.LiveFlags").isOn(StarterStackRules.FLAG) then
		UI.closeAll()
		ReplicatedStorage:SetAttribute(need("ReplicatedStorage.Shared.Products").PRICE_PREFIX .. StarterRules.PRODUCT, 199)
		player:SetAttribute(StarterRules.ENDS_ATTRIBUTE, Workspace:GetServerTimeNow() + 1175)
		-- the first cat was washed and the HUD's buttons came in one by one: the offers wait for both
		local WASHED = need("ReplicatedStorage.Shared.SettledRules").WASHED_ATTRIBUTE
		local washed = player:GetAttribute(WASHED)
		player:SetAttribute(WASHED, true)
		UIShim.advance(45, 0.5)
		out("CHECK starter:tap")
		local pile = UIShim.playerGui:FindFirstChild("StarterStack", true)
		if pile == nil or not pile.Visible then
			out("FAIL starter:tap:Starter shows no pile while the pack is on offer, so this look sees nothing")
		else
			local real = Remotes.event
			local sent: { string } = {}
			rawset(Remotes, "event", function(name: string)
				return {
					FireServer = function(_, ...)
						table.insert(sent, `{name}({select("#", ...)})`)
					end,
					OnClientEvent = real(name).OnClientEvent,
				}
			end)
			UIShim.fire(UIShim.eventOf(pile:FindFirstChild("Buy"), "Activated"))
			UIShim.advance(0.5)
			rawset(Remotes, "event", real)
			local asks = 0
			for _, call in sent do
				if call == "RequestStarter(0)" then
					asks += 1
				end
			end
			if asks ~= 1 then
				out(`FAIL starter:tap:Starter one tap on the pile sent {table.concat(sent, " ")}, not one RequestStarter`)
			end
			if UI.isOpen("Starter") or UI.isOpen("Shop") then
				out("FAIL starter:tap:Starter one tap on the pile opened a window of ours")
			end
		end
		player:SetAttribute(StarterRules.ENDS_ATTRIBUTE, nil)
		UIShim.advance(2)
		if pile and pile.Visible then
			out("FAIL starter:tap:Starter still shows the pile once the offer has ended")
		end
		player:SetAttribute(WASHED, washed)
	end
end

-- 3. two dates pass while the game stays open
if not SELFTEST then
	local CatPassRules = need("ReplicatedStorage.Shared.CatPassRules")
	local IndexTabRules = need("ReplicatedStorage.Shared.IndexTabRules")
	local PassWearRules = need("ReplicatedStorage.Shared.PassWearRules")
	local Remotes = need("ReplicatedStorage.Shared.Remotes")
	local function words(window: string, tab: string?): { string }
		UI.closeAll()
		UIShim.advance(0.5)
		UI.open(window)
		if tab then
			UI.showIndexTab(tab)
		end
		UIShim.advance(1)
		local found: { string } = {}
		for _, label in UIShim.playerGui:GetDescendants() do
			if (label:IsA("TextLabel") or label:IsA("TextButton")) and label.Text ~= "" then
				local shown, inside, at = true, false, label
				while at and at ~= UIShim.playerGui do
					shown = shown and not (at:IsA("GuiObject") and not at.Visible)
					inside = inside or at.Name == window
					at = at.Parent
				end
				if shown and inside then
					table.insert(found, label.Text)
				end
			end
		end
		UI.closeAll()
		return found
	end
	local function count(list: { string }, piece: string): number
		local n = 0
		for _, text in list do
			if string.find(text, piece, 1, true) then
				n += 1
			end
		end
		return n
	end

	for key, regular in SaleRules.REGULAR_PASSES do
		ReplicatedStorage:SetAttribute(`PassPrice_{key}`, SaleRules.salePriceOf(key, regular))
	end
	UIShim.advance(1)
	out("CHECK sale:before")
	if count(words("Shop"), "% off") == 0 then
		out(
			"FAIL sale:before:Shop shows no sale tag while the sale runs, so this look sees nothing"
		)
	end
	UIShim.advance(SaleRules.ENDS_AT - os.time() + 5, 10)
	out("CHECK sale:after")
	local tags = count(words("Shop"), "% off")
	if tags > 0 then
		out(`FAIL sale:after:Shop still shows {tags} sale tags in a game open when the sale ended`)
	end

	local season = CatPassRules.SEASONS[1]
	local pass = CatPassRules.clean({ items = { ["outfit:BowTie"] = true, ["theme:Mint"] = true } })
	local function send(name: string, ...: any)
		UIShim.fire(Remotes.event(name).OnClientEvent, ...)
		UIShim.advance(0.5)
	end
	local function unknown(): number
		return count(words("IndexTabs", IndexTabRules.COSMETICS), "???")
	end
	send(CatPassRules.STATE_REMOTE, CatPassRules.state(pass, season, os.time(), true))
	out("CHECK season:before")
	send(PassWearRules.STATE_REMOTE, PassWearRules.state(CatPassRules.clean(nil), {}, true))
	local none = unknown()
	send(PassWearRules.STATE_REMOTE, PassWearRules.state(pass, {}, true))
	local owned = unknown()
	if owned >= none then
		out(
			`FAIL season:before:IndexTabs shows no owned look ({owned} of {none} not found), so this look sees nothing`
		)
	end

	-- (shopPage, issue 4752) one click on each price of the Shop's page asks the server for that thing's own prompt, once,
	-- and the page stands still under it, when it closes with nothing bought and when it was bought. The server's half (the
	-- prompt it then opens) is playcheck-plays/prompts.luau; Roblox's own prompt shows in a real server only.
	if need("ReplicatedStorage.Shared.LiveFlags").isOn("shopPage") then
		local LooksPackRules = need("ReplicatedStorage.Shared.LooksPackRules")
		local Passes = need("ReplicatedStorage.Shared.Passes")
		local Products = need("ReplicatedStorage.Shared.Products")
		local StarterRules = need("ReplicatedStorage.Shared.StarterRules")
		local ThankYouRules = need("ReplicatedStorage.Shared.ThankYouRules")
		local AllPassesRules = need("ReplicatedStorage.Shared.AllPassesRules")
		local asks = {
			RequestPass = true,
			RequestStarter = true,
			RequestThankYou = true,
			[CatPassRules.BUY_REMOTE] = true,
			[LooksPackRules.REMOTE] = true,
		}
		local products = { StarterRules.PRODUCT, ThankYouRules.PRODUCT }
		table.move(LooksPackRules.KEYS, 1, #LooksPackRules.KEYS, #products + 1, products)
		for _, running in CatPassRules.SEASONS do
			table.insert(products, running.product)
		end
		for _, key in products do
			ReplicatedStorage:SetAttribute(Products.PRICE_PREFIX .. key, 99)
		end
		for _, key in Passes.KEYS do -- Every Pass shows only with every other price known, and more than its own together
			local attribute = Passes.PRICE_PREFIX .. key
			ReplicatedStorage:SetAttribute(attribute, ReplicatedStorage:GetAttribute(attribute) or 99)
		end
		ReplicatedStorage:SetAttribute(Passes.PRICE_PREFIX .. AllPassesRules.KEY, 49)
		player:SetAttribute(StarterRules.ENDS_ATTRIBUTE, Workspace:GetServerTimeNow() + 1100)
		local want: { [string]: string } = {
			StarterPack = "RequestStarter",
			CatPass = CatPassRules.BUY_REMOTE,
			ThankYou = "RequestThankYou",
			[AllPassesRules.KEY] = `RequestPass {AllPassesRules.KEY}`,
		}
		for key in Passes.INFO do
			want[key] = `RequestPass {key}`
		end
		for _, key in LooksPackRules.KEYS do
			want[key] = `{LooksPackRules.REMOTE} {key}`
		end
		local asked: { string } = {}
		local realEvent = Remotes.event
		rawset(Remotes, "event", function(name: string)
			if not asks[name] then
				return realEvent(name)
			end
			return {
				FireServer = function(_, key: string?)
					table.insert(asked, if key then `{name} {key}` else name)
				end,
			}
		end)
		UI.closeAll()
		UIShim.advance(0.5)
		UI.open("Shop")
		UIShim.advance(1)
		local page: any = nil
		for _, piece in UIShim.playerGui:GetDescendants() do
			if piece.Name == "Cards" and piece:IsA("ScrollingFrame") and piece:FindFirstChild("CatPass") then
				page = piece
			end
		end
		-- a way in lands on its section though the window still pops to full size as the page scrolls (seen in Studio on a
		-- phone: the codes ended cut off), whichever unit CanvasPosition is in
		out("CHECK shop:landing")
		for _, screenPx in { false, true } do
			UIShim.canvasInScreenPx = screenPx
			for _, id in { "Codes", "Passes" } do
				UI.closeAll()
				UIShim.advance(0.5)
				UI.open("Shop")
				UI.showShopTab(id)
				UIShim.advance(1, 1 / 60) -- a real frame at a time: the pop is over in a few of the shim's own
				local at = page and page:FindFirstChild(id)
				if at == nil then
					out(`FAIL shop:landing:{id} is not on the page, so this look sees nothing`)
					continue
				end
				-- its top at the page's top, or the page at its very foot
				local k = page.AbsoluteSize.X / page.Size.X.Offset
				local short = (at.AbsolutePosition.Y - page.AbsolutePosition.Y) / k - 8
				local under = (at.AbsolutePosition.Y + at.AbsoluteSize.Y - page.AbsolutePosition.Y - page.AbsoluteSize.Y) / k
				if math.abs(short) > 3 and math.abs(under + 12) > 3 then
					out(`FAIL shop:landing:{id} stands {short} px under the page's top (canvas in screen px: {screenPx})`)
				end
			end
		end
		UIShim.canvasInScreenPx = false
		out("CHECK shop:prices")
		local seen: { [string]: boolean } = {}
		local function cards(): { string }
			local keys: { string } = {}
			for _, spot in page:GetDescendants() do
				if spot.Name == "Spot" then
					table.insert(keys, spot:FindFirstChildWhichIsA("Frame").Name)
				end
			end
			return keys
		end
		for _, key in if page then cards() else {} do
			local card = page:FindFirstChild(key, true)
			-- the CatPass's section and its card have one name: the card is the one in a Spot
			for _, piece in page:GetDescendants() do
				if piece.Name == key and piece.Parent.Name == "Spot" then
					card = piece
				end
			end
			local buy = card:FindFirstChild("Buy", true)
			if buy == nil or want[key] == nil then
				continue
			end
			seen[key] = true
			local section = card.Parent.Parent
			page.CanvasPosition = Vector2.new(0, section.Position.Y.Offset)
			UIShim.advance(0.3)
			local place = page.CanvasPosition.Y
			table.clear(asked)
			UIShim.fire(UIShim.eventOf(buy, "Activated"))
			UIShim.advance(0.5)
			if table.concat(asked, ", ") ~= want[key] then
				out(`FAIL shop:prices:{key} one click asked for "{table.concat(asked, ", ")}", not "{want[key]}"`)
			end
			-- closed with nothing bought: the server says nothing, and the CatPass is sent again within the minute
			send(CatPassRules.STATE_REMOTE, CatPassRules.state(pass, season, os.time(), true))
			UIShim.advance(1)
			if not UI.isOpen("Shop") or math.abs(page.CanvasPosition.Y - place) > 0.5 then
				out(`FAIL shop:prices:{key} moved the page from {place} to {page.CanvasPosition.Y} as its prompt closed`)
			end
		end
		for _, key in { "StarterPack", "CatPass", "DoubleCoins", "ThankYou", AllPassesRules.KEY, LooksPackRules.KEYS[1] } do
			if not seen[key] then
				out(`FAIL shop:prices:{key} has no price on the page, so this look sees nothing`)
			end
		end
		-- bought: the card says so and the section stays where the player looks at it
		if page and seen.GoldenSponge then
			local passes = page:FindFirstChild("Passes")
			page.CanvasPosition = Vector2.new(0, passes.Position.Y.Offset)
			UIShim.advance(0.3)
			local top = passes.AbsolutePosition.Y
			player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. "GoldenSponge", true)
			UIShim.advance(1)
			passes = page:FindFirstChild("Passes")
			local card = passes:FindFirstChild("GoldenSponge", true)
			if card == nil or card:FindFirstChild("Buy", true) then
				out("FAIL shop:prices:GoldenSponge still has a price once it is bought")
			end
			if math.abs(passes.AbsolutePosition.Y - top) > 1 then
				out(`FAIL shop:prices:GoldenSponge moved the page by {passes.AbsolutePosition.Y - top} px once it was bought`)
			end
		else
			out("FAIL shop:prices:GoldenSponge has no price on the page, so this look sees nothing")
		end
		rawset(Remotes, "event", realEvent)
		player:SetAttribute(StarterRules.ENDS_ATTRIBUTE, nil)
		UI.closeAll()
	end
	send(CatPassRules.STATE_REMOTE, nil)
	out("CHECK season:after")
	local after = unknown()
	if after ~= owned then
		out(
			`FAIL season:after:IndexTabs forgets owned looks once no CatPass season runs ({after} not found, {owned} before)`
		)
	end

	-- (issue 4804) the last season's last seconds pass with the Shop open on its CatPass tab: the tab goes, Featured
	-- shows. (issue 4769) a season that another follows at once keeps it: the Shop stays where it is.
	local function shopTabs(): { string }
		local ids: { string } = {}
		local sections: { [string]: number } = {} -- (shopPage, issue 4752) the one page: each section's place down it
		for _, piece in UIShim.playerGui:GetDescendants() do
			if piece.Name == "Rail" and piece:FindFirstChild("Featured") then
				for _, tab in piece:GetChildren() do
					if tab:IsA("TextButton") then
						table.insert(ids, tab.Name)
					end
				end
			elseif piece.Name == "Title" and piece:FindFirstChild("Pill") and piece.Parent then
				table.insert(ids, piece.Parent.Name)
				sections[piece.Parent.Name] = piece.Parent.Position.Y.Offset
			end
		end
		if next(sections) then
			table.sort(ids, function(a, b)
				return (sections[a] or 0) < (sections[b] or 0)
			end)
		end
		return ids
	end
	local heard = ""
	UI.onShopTrack(function(what: string, key: string?)
		if what == "tab" then
			heard = key or ""
		end
	end)
	-- a timer that waits keeps its seconds when the date is set, so the Shop's controller starts once more on that date
	local function toItsEnd(ending: CatPassRules.Season)
		UIShim.setDate(ending.endsAt - 30)
		all.ShopController.Start()
		UI.closeAll()
		UIShim.advance(0.5)
		UI.open("Shop")
		UI.showShopTab("CatPass")
		UIShim.advance(1)
		out(`CHECK season:shopopen{ending.number}`)
		if heard ~= "CatPass" or table.find(shopTabs(), "CatPass") == nil then
			out(
				`FAIL season:shopopen{ending.number}:Shop shows no CatPass tab while the season runs (on {heard})`
			)
		end
		UIShim.advance(ending.endsAt - os.time() + 5)
	end
	local seasons = CatPassRules.SEASONS
	for index, ending in seasons do
		local follows = seasons[index + 1]
		if follows == nil or follows.startsAt > ending.endsAt then
			continue
		end
		toItsEnd(ending)
		out(`CHECK season:shopnext{ending.number}`)
		if
			CatPassRules.seasonAt(CatPassRules.now()) ~= follows
			or table.find(shopTabs(), "CatPass") == nil
			or not UI.isOpen("Shop")
		then
			out(
				`FAIL season:shopnext{ending.number}:Shop lost its CatPass tab as season {follows.number} started (on {heard})`
			)
		end
	end
	toItsEnd(seasons[#seasons])
	out("CHECK season:shopover")
	if CatPassRules.seasonAt(CatPassRules.now()) == nil then
		if table.find(shopTabs(), "CatPass") then
			out(
				"FAIL season:shopover:Shop keeps its CatPass tab in a game open when the season ended"
			)
		end
		-- (shopPage) the one page goes back to its top; two short sections can be told there at once, so its place counts
		local at = heard
		if UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("shopPage") then
			at = "no page"
			for _, piece in UIShim.playerGui:GetDescendants() do
				if piece:IsA("ScrollingFrame") and piece:FindFirstChild("Codes") then
					at = if piece.CanvasPosition.Y < 1
						then "Featured"
						else `{piece.CanvasPosition.Y} px down`
				end
			end
		end
		if at ~= "Featured" or not UI.isOpen("Shop") then
			out(`FAIL season:shopover:Shop is on {at}, not at its top, once the season ended`)
		end
	end
	UI.closeAll()
end

return table.concat(lines, "\n")
