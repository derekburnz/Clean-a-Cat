--!strict
-- BuildKeep (switch buildKeep, issue 4286): the pieces the Build window drew (its tab row, the Spa Level's bar or card,
-- each row), kept between opens and redraws. BuildWindow.redraw still runs whole and places everything again; it only
-- skips building a piece whose key (BuildKeepRules) is the one it was drawn for.
--
--   BuildKeep.start(base)        a redraw begins; `base` is what every piece shares (screen, sizes, text size). With a
--                                new base, a switch changed since, or buildKeep off, nothing drawn before is kept
--   BuildKeep.on()               whether this redraw keeps pieces
--   BuildKeep.holds(gui)         whether `gui` is a kept piece: a redraw leaves it where it is
--   BuildKeep.find(spot, key)    the piece at `spot` when it was drawn for `key`, its words as they were drawn; a piece
--                                drawn for another key is destroyed
--   BuildKeep.put(spot, piece)   keeps a piece just drawn (does nothing with the switch off)
--   BuildKeep.sweep()            the redraw has asked for all it shows: the kept pieces nobody asked for go
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildKeepRules = require(Shared:WaitForChild("BuildKeepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))

local BuildKeep = {}

BuildKeep.Rules = BuildKeepRules

export type Piece = {
	key: string,
	guis: { GuiObject }, -- its top pieces, destroyed together
	high: number, -- design px tall
	wide: number?, -- (tabs) design px across the tabs take
	fits: boolean?, -- (tabs) the busy offer's pill had room
	say: TextLabel?, -- the words a countdown changes in place
	button: GuiButton?,
	lay: ((height: number) -> ())?, -- (the Spa Level's side bar) lays it out for a height
}
type Kept = {
	piece: Piece,
	said: string?, -- the words' and the button's own as drawn: a tick may have changed them since
	buttonSays: string?,
	used: boolean,
}

local kept: { [string]: Kept } = {}
local owned: { [Instance]: boolean } = {}
local on = false
local drawnFor = ""
local changes = 0 -- switches changed so far: any of them may change a piece's look
local watching = false

local function drop(spot: string)
	local entry = kept[spot]
	if entry == nil then
		return
	end
	kept[spot] = nil
	for _, gui in entry.piece.guis do
		owned[gui] = nil
		gui:Destroy()
	end
end

function BuildKeep.start(base: string)
	on = LiveFlags.isOn(BuildKeepRules.FLAG)
	if on and not watching then
		watching = true
		ReplicatedStorage.AttributeChanged:Connect(function(name: string)
			if string.sub(name, 1, #LiveFlags.ATTRIBUTE_PREFIX) == LiveFlags.ATTRIBUTE_PREFIX then
				changes += 1
			end
		end)
	end
	local now = `{base}|{Comfort.textScale()}|{changes}`
	local same = on and now == drawnFor
	drawnFor = now
	for spot, entry in table.clone(kept) do
		entry.used = false
		if not same then
			drop(spot)
		end
	end
end

-- Whether this redraw keeps pieces, as `start` read the switch.
function BuildKeep.on(): boolean
	return on
end

function BuildKeep.holds(gui: Instance): boolean
	return owned[gui] == true
end

function BuildKeep.find(spot: string, key: string): Piece?
	local entry = kept[spot]
	if entry == nil then
		return nil
	end
	local piece = entry.piece
	local whole = piece.key == key
	for _, gui in piece.guis do
		whole = whole and gui.Parent ~= nil
	end
	if not whole then
		drop(spot)
		return nil
	end
	entry.used = true
	local say, said = piece.say, entry.said
	if say and said and say.Text ~= said then
		say.Text = said
	end
	if piece.button and entry.buttonSays then
		piece.button:SetAttribute("Says", entry.buttonSays)
	end
	return piece
end

function BuildKeep.put(spot: string, piece: Piece)
	if not on then
		return
	end
	drop(spot)
	local says: unknown = if piece.button then piece.button:GetAttribute("Says") else nil
	kept[spot] = {
		piece = piece,
		said = if piece.say then piece.say.Text else nil,
		buttonSays = if type(says) == "string" then says else nil,
		used = true,
	}
	for _, gui in piece.guis do
		owned[gui] = true
	end
end

function BuildKeep.sweep()
	for spot, entry in table.clone(kept) do
		if not entry.used then
			drop(spot)
		end
	end
end

return BuildKeep
