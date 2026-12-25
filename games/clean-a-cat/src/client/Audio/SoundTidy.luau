--!strict
-- SoundTidy: four small sound faults put right (issue 4394, switch soundTidy, off by default).
--   other spas    a helper's soft ding (workerDone) is heard for the player's own spa only. It has no place in the
--                 world, so another player's helper rang at full volume anywhere in town.
--   muted joins   the music waits for the player's saved settings, so a player who turned it off never hears it start
--                 at the 50% start level first (AudioController holds it with Audio.holdMusic).
--   footsteps     Roblox's own character sounds (steps, jump, landing, falling) join the Sfx group, so the Sounds slider
--                 moves and mutes them with everything else.
--   one click     Claim! on the wash recap keeps the tap's own click (tapSound) and drops the second one.
-- Client only: no remote, no save field.
--
--   SoundTidy.musicReady(kept, settingsIn, saveInFor, waited)   pure: may the music start?
--   SoundTidy.hearsHelper(on, own)                              pure: does this helper's ding play?
--   SoundTidy.claimClick(on, tapOn)                             pure: does Claim! add its own click?
--   SoundTidy.isCharacterSound(name, parentName)                pure: is this one of Roblox's character sounds?
--   SoundTidy.start(isOn, onChange)                             binds once: keeps the character sounds in their group
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local SoundTidy = {}

SoundTidy.FLAG = "soundTidy"
SoundTidy.GROUP = "Sfx" -- the CueRules group the character sounds join
SoundTidy.ROOT = "HumanoidRootPart"
-- Seconds after the save is in (the Visits attribute) with no saved settings: this player has none, so nothing to wait
-- for. The server sends both in the same moment, so a second covers a slow frame.
SoundTidy.SAVE_GRACE = 1
SoundTidy.GIVE_UP = 20 -- seconds from the start: a save that never comes does not leave the game silent
SoundTidy.POLL = 0.1

-- The Sounds that Roblox's own RbxCharacterSounds script puts in every character's HumanoidRootPart, on each device.
-- (With SoundService.CharacterSoundsUseNewApi Enabled it makes AudioPlayers instead; this place leaves it at Default.)
SoundTidy.NAMES = table.freeze({
	Climbing = true,
	Died = true,
	FreeFalling = true,
	GettingUp = true,
	Jumping = true,
	Landing = true,
	Running = true,
	Splash = true,
	Swimming = true,
}) :: { [string]: boolean }

-- `kept`: settings are saved between visits (switches settingsCard and saveSettings). `settingsIn`: the saved ones
-- arrived, or the player moved a slider. `saveInFor`: seconds since the save was in, nil before. `waited`: seconds
-- since the start.
function SoundTidy.musicReady(
	kept: boolean,
	settingsIn: boolean,
	saveInFor: number?,
	waited: number
): boolean
	if not kept or settingsIn or waited >= SoundTidy.GIVE_UP then
		return true
	end
	return saveInFor ~= nil and saveInFor >= SoundTidy.SAVE_GRACE
end

function SoundTidy.hearsHelper(on: boolean, own: boolean): boolean
	return own or not on
end

function SoundTidy.claimClick(on: boolean, tapOn: boolean): boolean
	return not (on and tapOn)
end

function SoundTidy.isCharacterSound(name: string, parentName: string?): boolean
	return parentName == SoundTidy.ROOT and SoundTidy.NAMES[name] == true
end

local started = false

function SoundTidy.start(isOn: () -> boolean, onChange: (fn: () -> ()) -> ())
	if started then
		return
	end
	started = true

	local function look(item: Instance)
		if not item:IsA("Sound") then
			return
		end
		local sound = item :: Sound
		local parent = sound.Parent
		if not SoundTidy.isCharacterSound(sound.Name, if parent then parent.Name else nil) then
			return
		end
		local group = SoundService:FindFirstChild(SoundTidy.GROUP)
		if isOn() then
			if group and group:IsA("SoundGroup") then
				sound.SoundGroup = group :: SoundGroup
			end
		elseif sound.SoundGroup == group then
			sound.SoundGroup = nil
		end
	end

	local function scan(character: Model)
		for _, item in character:GetDescendants() do
			look(item)
		end
	end

	local function watchCharacter(character: Model)
		-- ends with the character: Roblox destroys the old one on a respawn (PlayerCharacterDestroyBehavior)
		character.DescendantAdded:Connect(look)
		scan(character)
	end

	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(watchCharacter)
		local character = player.Character
		if character then
			watchCharacter(character)
		end
	end

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	onChange(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				scan(character)
			end
		end
	end)
end

return SoundTidy
