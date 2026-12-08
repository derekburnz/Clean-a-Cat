--!strict
-- HudSize: the HUD size the player picked on the Settings card (switch hudSize, issue 2216): Small, Normal or Large.
-- With hudQuick on it scales the quick menu's pictures (UI/HUD/SideButtons), never under the 44 px tap. Kept on this
-- device for the session like the other settings (SettingsRules); SettingsController sets it. With the switch off
-- every size reads as Normal. No remotes.
--
--   HudSize.ON()          true while the switch hudSize is on
--   HudSize.get()         the size in use ("normal" while the switch is off)
--   HudSize.set(size)     the player's pick; listeners run when it changes
--   HudSize.onChanged(fn) fn() after the pick or the switch changes
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SettingsRules = require(Shared:WaitForChild("SettingsRules"))

local HudSize = {}

HudSize.FLAG = "hudSize"

local picked: SettingsRules.HudSize = "normal"
local listeners: { () -> () } = {}

local function tell()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

function HudSize.ON(): boolean
	return LiveFlags.isOn(HudSize.FLAG)
end

function HudSize.get(): SettingsRules.HudSize
	return if HudSize.ON() then picked else "normal"
end

function HudSize.set(size: unknown)
	local next: SettingsRules.HudSize = SettingsRules.hudSize(size)
	if next == picked then
		return
	end
	picked = next
	tell()
end

function HudSize.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HudSize.FLAG)
	:Connect(tell)

return HudSize
