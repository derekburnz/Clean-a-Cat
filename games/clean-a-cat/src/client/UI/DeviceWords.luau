--!strict
-- DeviceWords (switch deviceWords, issue 3265): the guide lines name the player's own device. A line written for a
-- phone ("Tap to close", "Drag the bow onto the cat") reads Click with a mouse and Press and Move on a controller
-- (DeviceWordsRules). With the switch off every call gives the line back as written.
--
--   DeviceWords.say(text)        the line as it reads on the device in use now
--   DeviceWords.follow(label)    keeps a label's words right: whatever its owner writes to Text is drawn for the
--                                device in use, and redrawn when the player changes device. For a label made
--                                while the switch is on (a popup's hint); with it off nothing is hooked
--   DeviceWords.onChanged(fn)    fn runs when the device in use or the switch changes (redraw what say() made)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceWordsRules = require(Shared:WaitForChild("DeviceWordsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))

local DeviceWords = {}

DeviceWords.FLAG = DeviceWordsRules.FLAG

local listeners: { () -> () } = {}
-- the words each followed label's owner last wrote, as written
local written: { [TextLabel | TextButton]: string } = {}
local watching = false

function DeviceWords.say(text: string): string
	if not LiveFlags.isOn(DeviceWordsRules.FLAG) then
		return text
	end
	return DeviceWordsRules.now(text, Comfort.input().Name)
end

local function changed()
	for label, text in written do
		local read = DeviceWords.say(text)
		if label.Text ~= read then
			label.Text = read
		end
	end
	for _, fn in listeners do
		task.spawn(fn)
	end
end

local inputHook: RBXScriptConnection? = nil

-- The device is watched only while the switch is on: off, the one hook left is the switch's own.
local function sync()
	local on = LiveFlags.isOn(DeviceWordsRules.FLAG)
	if on and inputHook == nil then
		inputHook = Comfort.onInputChanged(changed)
	elseif not on and inputHook ~= nil then
		inputHook:Disconnect()
		inputHook = nil
	end
end

local function watch()
	if watching then
		return
	end
	watching = true
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DeviceWordsRules.FLAG)
		:Connect(function()
			sync()
			changed()
		end)
	sync()
end

function DeviceWords.onChanged(fn: () -> ())
	table.insert(listeners, fn)
	watch()
end

function DeviceWords.follow(label: TextLabel | TextButton)
	-- off: nothing is hooked, and the label reads as written until it is next made
	if written[label] ~= nil or not LiveFlags.isOn(DeviceWordsRules.FLAG) then
		return
	end
	watch()
	local function take()
		local text = label.Text
		local was = written[label]
		-- our own write (the words for this device) is not a new line from the owner
		if was ~= nil and text == DeviceWords.say(was) then
			return
		end
		written[label] = text
		local read = DeviceWords.say(text)
		if read ~= text then
			label.Text = read
		end
	end
	take()
	local connection = label:GetPropertyChangedSignal("Text"):Connect(take)
	label.Destroying:Connect(function()
		connection:Disconnect()
		written[label] = nil
	end)
end

return DeviceWords
