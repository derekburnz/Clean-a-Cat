--!strict
-- Audio: every sound plays on the client, through cue ids from Cues.luau. Never on the server, never by asset id
-- elsewhere. A missing or failing sound stays silent and never breaks gameplay. See the audio-pipeline skill.
--
-- API
--   Audio.start()                         builds the SoundGroups and preloads the few `preload` cues
--   Audio.applySettings({ music, sound, musicLevel?, soundLevel? })
--                                         mutes groups and sets their levels (0..1, default 1, from the Settings card's
--                                         sliders); music starts only after the first call. Sounds play
--                                         before it at the default levels (on), so the opening's truck is
--                                         heard from the first frame; a saved "sound off" mutes the groups
--                                         the moment it is applied
--   Audio.holdMusic(held)                 (soundTidy) no song starts while held: the join, until the saved settings are in
--   Audio.play(cueId, options?)           one shot, 2D or at a BasePart / Attachment (options.at)
--   Audio.loop(cueId, at?)                a looping cue; returns a handle with stop() and setSpeed()
--
-- Music (issue 2513, rules in Playlist.luau): with xmasMusic or musicPlayer on, songs shuffle (the default) within
-- the zone's list: the spa songs inside a spa, the Christmas songs outside (xmasMusic). With both off it plays the
-- two spa songs in turn as before. In the holiday season (xmasSpaMusic, issue 2891) two soft carols join the spa list.
--   Audio.setZone(zone)                   "spa" or "outdoor" (AudioController reads where the player stands)
--   Audio.allowOutdoor(on), Audio.allowPlayer(on)   the xmasMusic and musicPlayer switches
--   Audio.allowSpaXmas(on)                the holiday spa list (xmasSpaMusic on and inside the season)
--   Audio.setWash(on)                     the player is washing a cat (Audio/WashMusic, switch washMusic, issue 4021): the
--                                         wash song fades in over the song playing, which pauses and carries on after
--   Audio.skip(), Audio.pickTrack(cueId), Audio.setShuffle(on)   the music player's three buttons
--   Audio.music()                         { track, shuffle, tracks } for the music player
--   Audio.onMusicChanged(fn)              fn() when the song or shuffle changes; returns a function that stops it
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local CueRules = require(script:WaitForChild("CueRules"))
local Cues = require(script:WaitForChild("Cues"))
local Playlist = require(script:WaitForChild("Playlist"))

type Cue = CueRules.Cue

export type Settings = { music: boolean, sound: boolean, musicLevel: number?, soundLevel: number? }
export type PlayOptions = { at: Instance?, variant: number?, pitch: number? }
export type LoopHandle = { stop: () -> (), setSpeed: (speed: number) -> () }
export type MusicState = { track: string?, shuffle: boolean, tracks: { Playlist.Track } }

-- A crossfade eases over three seconds (Derek 2026-12-09: "music etc fading well"), the same as the sky's fade
-- between the spa and the town (Effects/Sky.FADE_SECONDS, issue 2583).
local MUSIC_FADE = 3
local function musicEase(): TweenInfo
	return TweenInfo.new(MUSIC_FADE, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

-- The wash song comes in and goes out quicker, so the change lands with the wash and not halfway through it.
local WASH_FADE = 1.2

local Audio = {}

local started = false
local groups: { [string]: SoundGroup } = {}
local pools: { [string]: { [number]: Sound? } } = {}
local nextSlot: { [string]: number } = {}
local lastPlayed: { [string]: number } = {}
local warned: { [string]: boolean } = {}
local rng = Random.new()

local current: Settings = { music = true, sound = true }
local musicSound: Sound? = nil
local musicAllowed = false -- the spaMusic switch (AudioController); the player's own music setting comes on top
local musicHeld = false -- (soundTidy) the saved settings are not in yet, so no song starts
local musicTrack: string? = nil
local musicEnded: RBXScriptConnection? = nil
local songSkip: () -> boolean = function(): boolean -- the songSkip switch, from AudioController
	return false
end
local refused: { [string]: boolean } = {} -- (songSkip) songs that did not load this session
local SONG_WAIT = 15 -- seconds a song may take to load before the next one plays
local zone: Playlist.Zone = "spa"
local outdoorAllowed = false -- the xmasMusic switch
local playerAllowed = false -- the musicPlayer switch
local spaXmas = false -- the holiday spa list (xmasSpaMusic, in the season)
local shuffle = true -- the default; a pick turns it off
local picked: string? = nil -- the song the player picked, repeated while shuffle is off
local washing = false -- the player is washing a cat (with the washMusic switch on)
local washSound: Sound? = nil -- made at the first wash and kept, so each wash goes on where the last one stopped
local washUp = false -- the wash song is wanted (it may still be loading)
local washTaken = false -- the wash song is the one heard; until it has loaded the zone's song still is
local washTurn = 0 -- bumped on every change, so a stale fade or load does nothing
-- music player listeners (a plain list: no Instance at load, so pure specs can require this module)
local musicListeners: { () -> () } = {}
local changed = {
	Fire = function(_self: any)
		for _, listener in musicListeners do
			task.spawn(listener)
		end
	end,
}

local function warnOnce(key: string, message: string)
	if not warned[key] then
		warned[key] = true
		warn(`[Audio] {message}`)
	end
end

local function hasIds(cueId: string): boolean
	local cue = Cues[cueId]
	return cue ~= nil and #cue.ids > 0 and not refused[cueId]
end

local function newSound(cueId: string, cue: Cue, slot: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = `{cueId}_{slot}`
	sound.SoundGroup = groups[cue.group]
	sound.Volume = cue.volume
	sound.Looped = cue.looped == true
	sound.Parent = SoundService
	return sound
end

-- The next pooled Sound for a cue, replacing one whose 3D parent was destroyed.
local function takeVoice(cueId: string, cue: Cue): Sound
	local pool = pools[cueId]
	if pool == nil then
		pool = {}
		pools[cueId] = pool
	end
	local slot = CueRules.nextVoice(nextSlot[cueId] or 0, cue.voices or 1)
	nextSlot[cueId] = slot
	local existing = pool[slot]
	if existing and existing.Parent then
		return existing
	end
	local sound = newSound(cueId, cue, slot)
	pool[slot] = sound
	return sound
end

local function place(sound: Sound, at: Instance?)
	local target: Instance = SoundService
	if
		at ~= nil
		and (at:IsA("BasePart") or at:IsA("Attachment"))
		and at:IsDescendantOf(workspace)
	then
		target = at
	end
	if sound.Parent ~= target then
		sound.Parent = target
	end
end

function Audio.start()
	if started then
		return
	end
	started = true
	for _, name in CueRules.GROUPS do
		local group = SoundService:FindFirstChild(name)
		if group == nil or not group:IsA("SoundGroup") then
			local made = Instance.new("SoundGroup")
			made.Name = name
			made.Parent = SoundService
			group = made
		end
		local soundGroup = group :: SoundGroup
		soundGroup.Volume = CueRules.GROUP_VOLUME[name] or 0.5
		groups[name] = soundGroup
	end

	local problems = CueRules.validate(Cues)
	for _, problem in problems do
		warnOnce(problem, `cue table: {problem}`)
	end

	local preload: { Instance } = {}
	for cueId, cue in Cues do
		if cue.preload and #cue.ids > 0 then
			local sound = takeVoice(cueId, cue)
			sound.SoundId = cue.ids[1]
			table.insert(preload, sound)
		end
	end
	if #preload > 0 then
		task.spawn(function()
			local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, preload)
			if not ok then
				warnOnce("preload", `preload failed: {err}`)
			end
		end)
	end
end

local function stopMusic()
	if musicEnded then
		musicEnded:Disconnect()
		musicEnded = nil
	end
	local old = musicSound
	musicSound = nil
	musicTrack = nil
	if old then
		local fade = TweenService:Create(old, musicEase(), { Volume = 0 })
		fade.Completed:Once(function()
			old:Destroy()
		end)
		fade:Play()
	end
	changed:Fire()
end

-- Shuffle and zones run only with one of their switches on; with both off the spa songs alternate as before.
local function smart(): boolean
	return outdoorAllowed or playerAllowed
end

local function zoneList(): { string }
	return Playlist.listFor(zone, outdoorAllowed, hasIds, spaXmas)
end

local function chooseNext(): string?
	if not smart() then
		return CueRules.nextTrack(Playlist.spaList(spaXmas), musicTrack, hasIds)
	end
	local pick = picked
	if not shuffle and pick ~= nil and hasIds(pick) then
		return pick
	end
	return Playlist.shuffleNext(zoneList(), musicTrack, rng:NextNumber(), hasIds)
end

local function fadeTo(sound: Sound, volume: number, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(sound, info, { Volume = volume }):Play()
end

local function cueVolume(track: string?): number
	local cue = if track then Cues[track] else nil
	return if cue then cue.volume else 0
end

-- Fades `sound` out and pauses it there, unless the music changed hands again in the meantime.
local function fadeAndPause(sound: Sound)
	local turn = washTurn
	fadeTo(sound, 0, WASH_FADE)
	task.delay(WASH_FADE, function()
		if turn == washTurn and sound.Parent then
			sound:Pause()
		end
	end)
end

-- Plays a paused song on from where it stopped, or a new one from its start.
local function carryOn(sound: Sound)
	if not sound.Playing then
		sound:Resume()
	end
	if not sound.Playing then
		sound:Play()
	end
end

-- The wash song and the zone's song change places. The zone's song keeps playing until the wash song has loaded, so a
-- slow phone (or a song Roblox took down) never leaves the wash silent.
local function followWash()
	local playing = musicSound
	local want = playing ~= nil and Playlist.washPlays(washing, shuffle, picked, hasIds)
	if want == washUp then
		return
	end
	washUp = want
	washTurn += 1
	local turn = washTurn
	local song = washSound
	if not want then
		washTaken = false
		if song then
			fadeAndPause(song)
		end
		if playing then
			carryOn(playing)
			fadeTo(playing, cueVolume(musicTrack), WASH_FADE)
		end
		return
	end
	if song == nil then
		local made = Instance.new("Sound")
		made.Name = Playlist.WASH_TRACK
		made.SoundId = Cues[Playlist.WASH_TRACK].ids[1]
		made.SoundGroup = groups.Music
		made.Volume = 0
		made.Looped = true
		made.Parent = SoundService
		washSound = made
		song = made
	end
	local ready = song :: Sound
	task.spawn(function()
		while turn == washTurn and not ready.IsLoaded do
			task.wait(0.2)
		end
		if turn ~= washTurn then
			return
		end
		washTaken = true
		carryOn(ready)
		fadeTo(ready, cueVolume(Playlist.WASH_TRACK), WASH_FADE)
		local now = musicSound
		if now then
			fadeAndPause(now)
		end
	end)
end

local playTrack: (track: string?) -> ()

local function playNextTrack()
	playTrack(chooseNext())
end

-- (songSkip, issue 4515) A song Roblox refuses never loads, so it never ends either and the music stayed silent. After
-- SONG_WAIT it is left out for the rest of the session and another song plays. The last song that can play is kept, so
-- a slow connection never empties the list.
local function skipIfRefused(sound: Sound, track: string)
	task.delay(SONG_WAIT, function()
		if musicSound ~= sound or sound.IsLoaded or not songSkip() then
			return
		end
		refused[track] = true
		if chooseNext() == nil then
			refused[track] = nil
			return
		end
		playNextTrack()
	end)
end

-- Crossfades from the song playing (if any) to `track`.
playTrack = function(track: string?)
	if track == nil then
		return
	end
	local cue = Cues[track]
	if cue == nil or #cue.ids == 0 then
		return
	end
	local old = musicSound
	if musicEnded then
		musicEnded:Disconnect()
	end
	if old then
		TweenService:Create(old, musicEase(), { Volume = 0 }):Play()
		task.delay(MUSIC_FADE, function()
			old:Destroy()
		end)
	end

	local sound = Instance.new("Sound")
	sound.Name = track
	sound.SoundId = cue.ids[1]
	sound.SoundGroup = groups.Music
	sound.Volume = 0
	sound.Looped = false
	sound.Parent = SoundService
	musicSound = sound
	musicTrack = track
	musicEnded = sound.Ended:Connect(playNextTrack)
	skipIfRefused(sound, track)
	sound:Play()
	if washTaken then
		sound:Pause() -- a new song in the middle of a wash waits, silent, until the wash is over
	else
		TweenService:Create(sound, musicEase(), { Volume = cue.volume }):Play()
	end
	changed:Fire()
	followWash()
end

-- With shuffle on, a song from the wrong list (the zone changed, or a switch) gives way to one from the right one.
local function followZone()
	if musicSound == nil or not smart() or not shuffle then
		return
	end
	local current = musicTrack
	if current == nil or table.find(zoneList(), current) == nil then
		playNextTrack()
	end
end

-- A slider level kept inside 0..1; a missing or broken one is full volume.
local function level(raw: number?): number
	if raw == nil or raw ~= raw then
		return 1
	end
	return math.clamp(raw, 0, 1)
end

function Audio.applySettings(settings: Settings)
	if not started then
		Audio.start()
	end
	current = {
		music = settings.music,
		sound = settings.sound,
		musicLevel = settings.musicLevel,
		soundLevel = settings.soundLevel,
	}
	local soundOn = if settings.sound then level(settings.soundLevel) else 0
	local musicOn = if settings.music then level(settings.musicLevel) else 0
	groups.Sfx.Volume = (CueRules.GROUP_VOLUME["Sfx"] or 0) * soundOn
	groups.Ui.Volume = (CueRules.GROUP_VOLUME["Ui"] or 0) * soundOn
	groups.Ambience.Volume = (CueRules.GROUP_VOLUME["Ambience"] or 0) * soundOn
	groups.Music.Volume = (CueRules.GROUP_VOLUME["Music"] or 0) * musicOn

	local playing = musicSound
	local wanted = settings.music and musicAllowed and not musicHeld
	if wanted and not playing then
		playNextTrack()
	elseif playing and not wanted then
		stopMusic()
		followWash()
	end
end

-- Lets the spa songs play or stops them, keeping the player's own settings (the spaMusic switch, issue 529).
function Audio.allowMusic(allowed: boolean)
	if musicAllowed == allowed then
		return
	end
	musicAllowed = allowed
	Audio.applySettings(current)
end

-- (soundTidy, issue 4394) Holds the music back until the player's saved settings are in, or lets it start.
function Audio.holdMusic(held: boolean)
	if musicHeld == held then
		return
	end
	musicHeld = held
	Audio.applySettings(current)
end

-- (songSkip) `on` says whether the switch is on now.
function Audio.setSongSkip(on: () -> boolean)
	songSkip = on
end

-- Where the player stands: "spa" inside any spa, "outdoor" outside them all.
function Audio.setZone(newZone: Playlist.Zone)
	if newZone ~= "spa" and newZone ~= "outdoor" then
		return
	end
	if zone == newZone then
		return
	end
	zone = newZone
	followZone()
end

-- The xmasMusic switch: the Christmas songs outside the spas.
function Audio.allowOutdoor(on: boolean)
	if outdoorAllowed == on then
		return
	end
	outdoorAllowed = on
	followZone()
end

-- The holiday spa list: the two soft carols join the spa songs (xmasSpaMusic on and inside the season). The song
-- playing finishes; the next one comes from the new list (with shuffle on, a song off the list gives way now).
function Audio.allowSpaXmas(on: boolean)
	if spaXmas == on then
		return
	end
	spaXmas = on
	followZone()
end

-- The player started or ended a wash: the wash song comes in, or the song from before carries on.
function Audio.setWash(on: boolean)
	if washing == on then
		return
	end
	washing = on
	followWash()
end

-- The musicPlayer switch. Turning it off forgets a pick, so the next song is a shuffled one again.
function Audio.allowPlayer(on: boolean)
	if playerAllowed == on then
		return
	end
	playerAllowed = on
	if not on then
		shuffle = true
		picked = nil
	end
	changed:Fire()
	followWash()
end

-- The next song now: a random one with shuffle on, else the next in the list (and that one is then kept).
function Audio.skip()
	if musicSound == nil then
		return
	end
	if shuffle then
		playTrack(Playlist.shuffleNext(zoneList(), musicTrack, rng:NextNumber(), hasIds))
	else
		local nextOne = Playlist.stepNext(musicTrack, hasIds)
		picked = nextOne
		playTrack(nextOne)
	end
end

-- Plays the song the player picked and keeps it (shuffle off) until they skip or turn shuffle on.
function Audio.pickTrack(track: string)
	if not Playlist.isTrack(track) or not hasIds(track) then
		return
	end
	picked = track
	shuffle = false
	if musicSound ~= nil and musicTrack ~= track then
		playTrack(track)
	else
		changed:Fire()
		followWash()
	end
end

function Audio.setShuffle(on: boolean)
	if shuffle == on then
		return
	end
	shuffle = on
	if on then
		picked = nil
	else
		picked = musicTrack
	end
	changed:Fire()
	followZone()
	followWash()
end

function Audio.onMusicChanged(listener: () -> ()): () -> ()
	table.insert(musicListeners, listener)
	return function()
		local at = table.find(musicListeners, listener)
		if at then
			table.remove(musicListeners, at)
		end
	end
end

-- What the music player shows: the song playing (nil while quiet), shuffle, and the songs that can play.
function Audio.music(): MusicState
	local tracks: { Playlist.Track } = {}
	for _, track in Playlist.TRACKS do
		if hasIds(track.id) and (track.kind ~= "xmas" or outdoorAllowed) then
			table.insert(tracks, track)
		end
	end
	return { track = musicTrack, shuffle = shuffle, tracks = tracks }
end

function Audio.play(cueId: string, options: PlayOptions?)
	if not started or not current.sound then
		return
	end
	local cue = Cues[cueId]
	if cue == nil then
		warnOnce(`missing {cueId}`, `no cue named {cueId}`)
		return
	end
	local now = os.clock()
	if not CueRules.canPlay(lastPlayed[cueId], now, cue.minGap) then
		return
	end
	local assetId = CueRules.pickId(cue, rng:NextNumber(), options and options.variant)
	if assetId == nil then
		return -- no file yet: silent on purpose
	end
	lastPlayed[cueId] = now

	local ok, err = pcall(function()
		local sound = takeVoice(cueId, cue)
		place(sound, options and options.at)
		sound.SoundId = assetId
		sound.PlaybackSpeed = (options and options.pitch)
			or CueRules.pitchFor(cue, rng:NextNumber())
		sound.TimePosition = 0
		sound:Play()
	end)
	if not ok then
		warnOnce(`play {cueId}`, `could not play {cueId}: {err}`)
	end
end

local NO_LOOP: LoopHandle = {
	stop = function() end,
	setSpeed = function(_speed: number) end,
}

function Audio.loop(cueId: string, at: Instance?): LoopHandle
	if not started or not current.sound then
		return NO_LOOP
	end
	local cue = Cues[cueId]
	if cue == nil then
		warnOnce(`missing {cueId}`, `no cue named {cueId}`)
		return NO_LOOP
	end
	local assetId = CueRules.pickId(cue, rng:NextNumber(), nil)
	if assetId == nil then
		return NO_LOOP
	end
	local sound = takeVoice(cueId, cue)
	place(sound, at)
	sound.SoundId = assetId
	sound.Looped = true
	sound.PlaybackSpeed = CueRules.pitchFor(cue, 0.5)
	sound:Play()
	return {
		stop = function()
			sound:Stop()
		end,
		setSpeed = function(speed: number)
			sound.PlaybackSpeed = speed
		end,
	}
end

return Audio
