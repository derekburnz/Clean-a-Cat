--!nocheck
-- PopSteady (issue 4757, switch popSteady): every reward pop-up is measured on every frame as it comes in. With its
-- own grow taken out, the card may not change its size or its middle, no word may change, move to another line or slide,
-- and the grow itself turns round once at most (over its size, then back). A card that swells round its rarity word,
-- numbers that count in centred words and a button that makes the card jump taller all fail here. A button that lands
-- late may only open its room smoothly, one way. The scenes end on the settled card, for the picture.
-- To see it fail on the old pop-ups: set ON to false and run it at phonedev.
local h = ...

local ON = true
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local FLAGS = {
	"pets",
	"toastCards",
	"toastMiddle",
	"toastTop",
	"toastPlain",
	"rewardPop",
	"rewardBurst",
	"petCard",
	"petReveal",
	"popRight",
}
local FRAME = 1 / 30
local SLACK = 1.5 -- px: rounding of a size read back through the card's scale
local JUMP = 0.4 -- of a late button's whole room: the most it may open by in one frame
local closers = {}

local function playerGui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function start()
	for _, name in FLAGS do
		h.flag(name, true)
	end
	if ON then
		h.flag("popSteady", true)
	else
		game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_popSteady", false)
	end
	h.hud(true)
	h.UI.setCoins(1240)
end

-- how many lines a label's words take now, under the card's scale `k` (Roblox's bigger text adds px after it)
local function linesOf(label, k)
	local added = h.UIShim.require(CLIENT .. "UI.Comfort").textAdded(1)
	return math.floor(label.TextBounds.Y / (label.TextSize * k + added) + 0.5)
end

local function read(stack)
	local k = stack:FindFirstChildOfClass("UIScale").Scale
	local size = stack.AbsoluteSize
	local middle = stack.AbsolutePosition + size / 2
	local words = {}
	for _, piece in stack:GetDescendants() do
		if
			piece:IsA("TextLabel")
			and piece.Name ~= "TextInkPlug"
			and piece.Name ~= "TextInkFace"
			and piece:FindFirstAncestorOfClass("TextButton").Name == "RewardPop" -- not a button's own words
		then
			words[piece] = {
				name = piece.Name,
				text = piece.Text,
				x = (piece.AbsolutePosition.X + piece.AbsoluteSize.X / 2 - middle.X) / k,
				lines = linesOf(piece, k),
			}
		end
	end
	return { k = k, wide = size.X / k, tall = size.Y / k, middle = middle, words = words }
end

-- Steps the pop-up `seconds` on and fails on the first thing that twitched. `opens`: a late button may open its room.
local function watch(name, stack, seconds, opens)
	local frames = { read(stack) }
	for _ = 1, math.ceil(seconds / FRAME) do
		h.UIShim.advance(FRAME, FRAME)
		table.insert(frames, read(stack))
	end
	local rest = frames[#frames]
	local turns, way = 0, 0
	for index, now in frames do
		local at = `{name}, frame {index}`
		local last = frames[math.max(1, index - 1)]
		if math.abs(now.wide - rest.wide) > SLACK then
			error(`{at}: the card is {now.wide} px wide and rests at {rest.wide}`)
		end
		if opens then
			local grew = now.tall - last.tall
			if grew < -SLACK or grew > SLACK + JUMP * (rest.tall - frames[1].tall) then
				error(`{at}: the card's height jumped by {grew} px`)
			end
		elseif math.abs(now.tall - rest.tall) > SLACK then
			error(`{at}: the card is {now.tall} px tall and rests at {rest.tall}`)
		end
		if (now.middle - rest.middle).Magnitude > SLACK then
			error(`{at}: the card's middle moved`)
		end
		for piece, word in now.words do
			local was = rest.words[piece]
			if was and was.text ~= word.text then
				error(`{at}: {word.name} says "{word.text}" and ends as "{was.text}"`)
			elseif was and math.abs(was.x - word.x) > SLACK then
				error(`{at}: {word.name} slid sideways`)
			elseif was and word.name ~= "Rarity" and was.lines ~= word.lines then
				error(`{at}: {word.name} went to another line`)
			end
		end
		local step = now.k - last.k
		local to = if step > 1e-4 then 1 elseif step < -1e-4 then -1 else 0
		if to ~= 0 then
			if way ~= 0 and to ~= way then
				turns += 1
			end
			way = to
		end
	end
	if turns > 1 then
		error(`{name}: the card changed its way {turns} times, up and down`)
	end
end

local function pop(name)
	local layer = playerGui():FindFirstChild("RewardPopLayer")
	local back = layer and layer:FindFirstChild("RewardPop")
	if back == nil then
		error(`{name}: the pop-up is not showing`)
	end
	return back.Stack
end

local function show(text, picture, card)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.RewardBurstRules")
	local ToastRules = h.UIShim.require("ReplicatedStorage.Shared.ToastRules")
	local RewardPop = h.UIShim.require(CLIENT .. "UI.RewardPop")
	local layer = Instance.new("ScreenGui")
	layer.Name = "PopSteadyGateRoot"
	layer.Parent = playerGui()
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = layer
	local words = if card
		then ToastRules.popOf(text)
		else Rules.popFor(text, ToastRules.popOf(text))
	local close = RewardPop.show(root, words, picture, nil, card)
	table.insert(closers, function()
		close()
		layer:Destroy()
	end)
end

-- the wear state with these outfits owned and the Santa hat on
local function wears(outfits)
	local PassWearRules = h.UIShim.require("ReplicatedStorage.Shared.PassWearRules")
	return PassWearRules.cleanState({
		owned = { outfit = outfits, theme = {} },
		wear = { outfit = "SantaHat" },
	})
end

local function claim(name, text, icon)
	return {
		name,
		function()
			start()
			show(text, { kind = "icon", name = icon })
			watch(name, pop(name), 0.5)
			h.UIShim.advance(0.7) -- past the burst, for the picture
		end,
	}
end

return {
	scenes = {
		claim("PopSteadyCoins", "Play gift: +250 coins!", "Coins"),
		claim(
			"PopSteadyLong",
			"Cat Index reward: +1500 coins, 2 Bubble Shampoo and a Garden Crate",
			"CrateGarden"
		),
		{
			-- a notice right after the join: the screen's size is not known yet (Roblox says 1 x 1)
			"PopSteadyEarly",
			function()
				start()
				local camera = workspace.CurrentCamera
				local size = camera.ViewportSize
				camera.ViewportSize = Vector2.new(1, 1)
				show("2 more gift crates for being in our group!", { kind = "icon", name = "Gift" })
				camera.ViewportSize = size
				watch("PopSteadyEarly", pop("PopSteadyEarly"), 0.5)
				h.UIShim.advance(0.7)
				local stack = pop("PopSteadyEarly")
				local title = stack:FindFirstChild("Title", true)
				local lines = linesOf(title, 1)
				if lines > 3 then
					error(`PopSteadyEarly: the title takes {lines} lines`)
				end
				if stack.AbsoluteSize.Y > size.Y then
					error(
						`PopSteadyEarly: the card is {stack.AbsoluteSize.Y} px tall on a {size.Y} px screen`
					)
				end
			end,
		},
		{
			-- the same through the notices' line: it waits for the size, then shows as big as on any other day
			"PopSteadyEarlyNotice",
			function()
				start()
				for _, close in closers do
					close()
				end
				local camera = workspace.CurrentCamera
				local size = camera.ViewportSize
				camera.ViewportSize = Vector2.new(1, 1)
				h.UI.toast("The Rainbow bow is yours! Thank you for playing", "info")
				h.UIShim.advance(0.5)
				local early = h.UI.popShown()
				camera.ViewportSize = size
				if early then
					error("PopSteadyEarlyNotice: shown before the screen's size is known")
				end
				h.UIShim.advance(1)
				local stack = pop("PopSteadyEarlyNotice")
				local scale = h.UIShim.require(CLIENT .. "UI.Kit").screenScale()
				if stack.AbsoluteSize.X < 300 * scale then
					error(
						`PopSteadyEarlyNotice: {stack.AbsoluteSize.X} px wide at screen scale {scale}`
					)
				end
			end,
		},
		{
			"PopSteadyPet",
			function()
				start()
				local text = "You got Clover! Legendary, +5% on your tips"
				local RevealRules = h.UIShim.require("ReplicatedStorage.Shared.RevealRules")
				show(
					text,
					{ kind = "portrait", name = "Clover" },
					RevealRules.cardOf(text, function()
						return "Legendary"
					end)
				)
				watch("PopSteadyPet", pop("PopSteadyPet"), 1.4)
			end,
		},
		{
			"PopSteadyLateButton",
			function()
				start()
				for _, name in { "passWear", "cosmeticsMenu", "christmasEvent", "equipNow" } do
					h.flag(name, true)
				end
				local EquipNow = h.UIShim.require(CLIENT .. "UI.EquipNow")
				EquipNow.seen(nil)
				EquipNow.seen(wears({ "SantaHat" }))
				show("Elf hat is yours!", { kind = "icon", name = "Gift" })
				local stack = pop("PopSteadyLateButton")
				watch("PopSteadyLateButton", stack, 0.3)
				EquipNow.seen(wears({ "SantaHat", "ElfHat" }))
				watch("PopSteadyLateButton", stack, 0.3, true)
				if stack:FindFirstChild("EquipNow", true) == nil then
					error("PopSteadyLateButton: no Equip now button")
				end
			end,
		},
		{
			"PopSteadyBubble",
			function()
				start()
				for _, close in closers do
					close()
				end
				table.clear(closers)
				h.UIShim.advance(0.5)
				h.UI.toast("Your 12 Winter Bells turned into 240 coins!", "info", "Coins")
				h.UIShim.advance(FRAME)
				local bubble = playerGui():FindFirstChild("Toast", true)
				assert(bubble and bubble.Visible, "PopSteadyBubble: no bubble")
				-- the stand-in's tweens jump to their end, so the grow is walked by hand
				local grow = bubble:FindFirstChild("Pop")
				local lines = nil
				for step = 0, 12 do
					grow.Scale = 0.8 + step * 0.02
					h.UIShim.advance(1 / 60, 1 / 60)
					local now = linesOf(bubble, grow.Scale)
					lines = lines or now
					assert(now == lines, "PopSteadyBubble: a word went to another line")
				end
				grow.Scale = 1
			end,
		},
	},
	close = function()
		for _, done in closers do
			done()
		end
		table.clear(closers)
	end,
}
