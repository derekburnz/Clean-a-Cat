--!strict
-- TextRoom: words keep to their box with Roblox's bigger text sizes (switch bigTextMenus, issue 4386). Roblox draws
-- fixed-size text bigger for a player who picks Large to Largest (Comfort.textScale), and in a box made
-- for the normal size the words were cut or ran over what is beside them. While the player's text is bigger, every text
-- under a watched root that does not fit its box (TextFits) steps down until it does. It never goes under the size the
-- normal text size draws, so at worst a word looks as it does for everyone else.
--
--   TextRoom.watch(root)    watches the texts under root, now and as they are drawn
--   TextRoom.hold(piece, always)   (switch bigTextTrue, issue 4512) the words in `piece` stay at their normal size on
--                           a phone, or on every screen with `always`: for words on or tight beside a picture (the HUD's
--                           menu, offers and goal card, a Shop card's tag). Set when the piece is built
--   TextRoom.holds(piece)   whether they do now: such a piece takes no room for grown words
--   TextRoom.look(words)    (issue 5382) the room in the words' box changed though its size did not (a padding): fit again
--
-- At the normal text size, or with the switch off, nothing is walked, listened to or changed. Left alone: TextScaled
-- text (Roblox sizes it to its box) and TextInk's own plug letters.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local LookOnce = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LookOnce"))
local Settle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settle"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local TextInkPlugs = require(script.Parent:WaitForChild("TextInkPlugs"))

local TextRoom = {}

TextRoom.FLAG = "bigTextMenus"
TextRoom.KEPT = "TextKept" -- the attribute of held words of any size that their window already wrote with Kit.keepText

local STEPS = 4 -- sizes tried between the player's size and the normal one
local SETTLE = 0.15 -- seconds: a box that is still changing size (a window popping open) is looked at once it rests
local LONGEST = 1.5 -- seconds: a box that never rests is looked at this long after its first change all the same
local EDGE = 6 -- real px a list of words keeps free in the button or card round it
local SAME = 0.001 -- two TextSizes this close are the same one
local HOLD = "TextHold" -- the attribute TextRoom.hold sets: "short" or "always"
local CAP = "TextHoldCap" -- the constraint a held word too small for its TextSize to hold gets
local KEPT = 9 -- screen px: no window draws words this small, so such a TextSize is one Kit.keepText worked out
local MOST_LOOKS = 4 -- looks for a box size alone, until the words change: two boxes sized to each other never loop

type Words = TextLabel -- or a TextButton: the same text properties
type Entry = {
	base: number, -- the TextSize the window gave it
	mine: number, -- the TextSize written here last
	box: Vector2, -- the box it was last fitted to
	looks: number,
	opens: boolean, -- its window was popping open at the last change of its box
	links: { RBXScriptConnection },
}

local entries: { [Words]: Entry } = {}
local roots: { Instance } = {}
local rootLinks: { RBXScriptConnection } = {}
local running = false
local soon: { [Words]: boolean } = {}
local soonWaits = false
local later: { [Words]: { first: number, last: number } } = {} -- os.clock() of a word's first and last box change
local laterWaits = false

local function write(words: Words, entry: Entry, size: number)
	entry.mine = size
	if words.TextSize ~= size then
		words.TextSize = size
	end
end

local function grows(piece: GuiObject, axis: "X" | "Y"): boolean
	local auto = piece.AutomaticSize
	return auto == Enum.AutomaticSize.XY
		or auto == (if axis == "X" then Enum.AutomaticSize.X else Enum.AutomaticSize.Y)
end

-- The first piece round `parent` whose size does not follow what is in it, or nil in a list that scrolls that way.
local function fixedRoom(parent: GuiObject, axis: "X" | "Y"): GuiObject?
	local room = parent
	while true do
		if room:IsA("ScrollingFrame") then
			return nil
		elseif not grows(room, axis) then
			return room
		end
		local up = room.Parent
		if not (up and up:IsA("GuiObject")) then
			return nil
		end
		room = up
	end
end

-- How much of its size a text whose box grows with it can keep: its own box may be too low for it, or the list it
-- stands in (an icon and its word, a name over two lines) too long for the button or card round it. Every number is
-- read from one layout, so it holds whether or not Roblox has laid the last write out yet.
local function share(words: Words): number
	local bounds, box = words.TextBounds, words.AbsoluteSize
	local keep = 1
	if not grows(words, "Y") and box.Y >= 1 and bounds.Y > box.Y + 0.5 then
		keep = box.Y / bounds.Y
	end
	local parent = words.Parent
	local list = if parent then parent:FindFirstChildOfClass("UIListLayout") else nil
	if parent == nil or not parent:IsA("GuiObject") or list == nil or words.TextWrapped then
		return keep
	end
	local axis: "X" | "Y" = if list.FillDirection == Enum.FillDirection.Horizontal then "X" else "Y"
	if axis == "Y" and grows(words, "X") then
		-- a line in a column no wider than its card
		local column = fixedRoom(parent :: GuiObject, "X")
		if column and column.AbsoluteSize.X >= 1 and bounds.X > column.AbsoluteSize.X then
			keep = math.min(keep, column.AbsoluteSize.X / bounds.X)
		end
	end
	local room = fixedRoom(parent :: GuiObject, axis)
	local size = (bounds :: any)[axis] :: number
	if room == nil or size <= 0 or not grows(words, axis) then
		return keep
	end
	local over = (list.AbsoluteContentSize :: any)[axis]
		+ (size - (box :: any)[axis])
		+ EDGE
		- (room.AbsoluteSize :: any)[axis]
	return if over > 0 then math.min(keep, (size - over) / size) else keep
end

function TextRoom.hold(piece: Instance, always: boolean?)
	piece:SetAttribute(HOLD, if always then "always" else "short")
end

function TextRoom.holds(piece: Instance): boolean
	if Comfort.textAdded(1) <= 0 or not LiveFlags.isOn(TextRoom.FLAG) then
		return false
	end
	local at: Instance? = piece
	while at ~= nil and not at:IsA("LayerCollector") do
		local how = at:GetAttribute(HOLD)
		if how ~= nil then
			local _, short = Kit.screenScale()
			return short or how == "always"
		end
		at = at.Parent
	end
	return false
end

-- Words smaller than what Roblox adds cannot be held by their TextSize: a UITextSizeConstraint's most stops them too.
-- Words with a text floor (Kit.minText) have their own constraint and are never that small.
local function cap(words: Words, most: number?)
	local found = words:FindFirstChild(CAP) :: UITextSizeConstraint?
	if most == nil or most > Comfort.textAdded(1) + 1 then
		if found then
			found:Destroy()
		end
		return
	end
	if found == nil then
		if words:FindFirstChildOfClass("UITextSizeConstraint") then
			return
		end
		local made = Instance.new("UITextSizeConstraint")
		made.Name = CAP
		made.Parent = words
		found = made
	end
	(found :: UITextSizeConstraint).MaxTextSize = math.max(1, math.floor(most + 0.5))
end

local function fit(words: Words, entry: Entry)
	-- (bigTextTrue, issue 4512) Roblox adds px, so a share of the drawn size is not that share of the TextSize; the least
	-- is the TextSize that draws the words as large as everyone else sees them
	local by = Comfort.restScaleOf(words)
	local added = Comfort.textAdded(by)
	local least = Kit.sized(entry.base, by)
	entry.box = words.AbsoluteSize
	local held = not words.TextScaled and TextRoom.holds(words)
	if held and (entry.base * by < KEPT or words:GetAttribute(TextRoom.KEPT)) then
		-- the window already took the added px off (Kit.keepText): once is enough
		cap(words, nil)
		write(words, entry, entry.base)
		return
	end
	cap(words, if held then entry.base * by else nil)
	if held then
		write(words, entry, least)
		return
	end
	write(words, entry, entry.base)
	if words.Text == "" or words.TextScaled then
		return
	end
	if words.AutomaticSize ~= Enum.AutomaticSize.None then
		local keep = share(words)
		if keep < 1 then
			local size = (entry.base + added) * keep - added
			if added > 0 then
				size = math.floor(size * 2) / 2 -- half steps: the same words get the same size each time they are drawn
			end
			write(words, entry, math.max(size, least))
		end
		return
	end
	if words.TextFits then
		return
	end
	for step = 1, STEPS do
		write(words, entry, entry.base - (entry.base - least) * step / STEPS)
		if words.TextFits then
			return
		end
	end
end

local function run(queue: { [Words]: boolean })
	-- copied first: a write here can queue more words
	local list: { Words } = {}
	for words in queue do
		table.insert(list, words)
	end
	table.clear(queue)
	for _, words in list do
		local entry = entries[words]
		if entry and running then
			fit(words, entry)
		end
	end
end

local function lookSoon(words: Words)
	soon[words] = true
	if not soonWaits then
		soonWaits = true
		task.defer(function()
			soonWaits = false
			run(soon)
		end)
	end
end

function TextRoom.look(words: Instance)
	if entries[words :: any] then
		lookSoon(words :: any)
	end
end

-- Whether the window or card `words` stand in is still popping open (UI/Motion), or was shut in the middle of it.
local function popping(words: Words): boolean
	return math.abs(Comfort.scaleOf(words) - Comfort.restScaleOf(words)) > SAME
end

-- Looks at `words` once its window has opened and its box has been still for SETTLE (issue 4705). Counted from the first
-- change, the wait ended while the window still popped open, and the words were fitted to a box smaller than theirs.
local function lookLater(words: Words)
	local now = os.clock()
	local entry = later[words]
	if entry then
		entry.last = now
	else
		later[words] = { first = now, last = now }
	end
	if laterWaits then
		return
	end
	laterWaits = true
	task.spawn(function()
		while next(later) ~= nil do
			task.wait(SETTLE / 3)
			local clock = os.clock()
			local rested: { [Words]: boolean } = {}
			for each, at in later do
				local still = clock - at.last >= SETTLE and not popping(each)
				if still or clock - at.first >= LONGEST then
					rested[each] = true
				end
			end
			for each in rested do
				later[each] = nil
			end
			run(rested)
		end
		laterWaits = false
	end)
end

local function forget(words: Words)
	local entry = entries[words]
	if entry then
		for _, link in entry.links do
			link:Disconnect()
		end
		entries[words] = nil
		soon[words] = nil
		later[words] = nil
	end
end

local function follow(piece: Instance)
	if not (piece:IsA("TextLabel") or piece:IsA("TextButton")) or TextInkPlugs.owns(piece) then
		return
	end
	local words = (piece :: any) :: Words
	if entries[words] then
		return
	end
	local entry: Entry = {
		base = words.TextSize,
		mine = words.TextSize,
		box = Vector2.zero,
		looks = 0,
		opens = false,
		links = {},
	}
	entries[words] = entry
	local function listen(signal: RBXScriptSignal, fn: () -> ())
		table.insert(entry.links, signal:Connect(fn))
	end
	listen(words:GetPropertyChangedSignal("TextSize"), function()
		-- Roblox keeps TextSize as a 32 bit number: 12.6666 reads back a hair off what this module wrote
		if math.abs(words.TextSize - entry.mine) > SAME then
			-- the window's own write
			entry.base, entry.mine, entry.looks = words.TextSize, words.TextSize, 0
			lookSoon(words)
		end
	end)
	listen(words:GetPropertyChangedSignal("Text"), function()
		entry.looks = 0
		lookSoon(words)
	end)
	-- (settleLoop, issue 4659) reading AbsoluteSize lays the words out again, which can call this inside itself
	listen(
		words:GetPropertyChangedSignal("AbsoluteSize"),
		Settle.wrap(function()
			if words.AbsoluteSize == entry.box then
				return
			end
			-- (issue 4705) a window that keeps its words (Build, the Index) used up their looks in its first few opens, and
			-- they kept the size they had in the middle of a pop: each time one opens, and once it rests, they start again
			local opens = popping(words)
			if opens ~= entry.opens then
				entry.opens = opens
				entry.looks = 0
			end
			if entry.looks < MOST_LOOKS then
				if not later[words] then
					-- one look for every change before it
					entry.looks += 1
				end
				lookLater(words)
			end
		end, function(): boolean
			return LiveFlags.isOn(Settle.FLAG)
		end)
	)
	listen(words.Destroying, function()
		forget(words)
	end)
	lookSoon(words)
end

local function start(root: Instance)
	local walked = LookOnce.new() -- (lookOnce, issue 4514) pieces whose insides were followed with a frame round them
	for _, piece in root:GetDescendants() do
		follow(piece)
	end
	table.insert(
		rootLinks,
		root.DescendantAdded:Connect(function(piece: Instance)
			follow(piece)
			-- a window built whole and then parented
			local once = LiveFlags.isOn(LookOnce.FLAG)
			if piece:IsA("GuiBase2d") and (not once or walked.fresh(piece)) then
				for _, inside in piece:GetDescendants() do
					follow(inside)
					if once then
						walked.fresh(inside)
					end
				end
			end
		end)
	)
end

local function stop()
	for _, link in rootLinks do
		link:Disconnect()
	end
	table.clear(rootLinks)
	local list: { Words } = {}
	for words in entries do
		table.insert(list, words)
	end
	for _, words in list do
		cap(words, nil)
		write(words, entries[words], entries[words].base)
		forget(words)
	end
end

local function check()
	local want = LiveFlags.isOn(TextRoom.FLAG) and Comfort.textScale() > 1
	if want == running then
		for words in entries do
			lookSoon(words) -- another of the bigger sizes
		end
		return
	end
	running = want
	if want then
		for _, root in roots do
			start(root)
		end
	else
		stop()
	end
end

local heard = false
function TextRoom.watch(root: Instance)
	table.insert(roots, root)
	if not heard then
		heard = true
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TextRoom.FLAG)
			:Connect(check)
		Comfort.onTextScaleChanged(check)
	end
	if running then
		start(root)
	else
		check()
	end
end

return TextRoom
