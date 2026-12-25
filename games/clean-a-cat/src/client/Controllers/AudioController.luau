--!strict
-- AudioController: starts Audio and plays cues on the game's moments. It only listens: no remotes, no state.
-- Moments come from ReplicatedStorage.Shared.Moments (issue #3) once it exists; until then nothing is bound.
-- Settings: sound and music default to on until a settings screen exists, then it calls Audio.applySettings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent:WaitForChild("Audio"))
local CueRules = require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("CueRules"))
local SoundTidy = require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("SoundTidy"))

local AudioController = {}

-- Effects/PhotoFx, required lazily (issue 862): true while its photo beat plays its own shutter
local PhotoFx: any = nil
local function photoFxPlaying(): boolean
	return PhotoFx ~= nil and PhotoFx.playing()
end

local MUSIC_FLAG = "spaMusic"
local VISITS_ATTRIBUTE = "Visits" -- StarterRules.VISITS_ATTRIBUTE: set once the player's save is in
local UI_SOUNDS_FLAG = "uiSounds" -- issue 800: window and More tray open and close sounds

-- The collar piece on a named Suds: any Model or part whose name ends in "_Collar" (the naming clones the clean
-- model's collar as it is, e.g. CleanACat_Cat_Suds_Sit_Collar). A BasePart to play at, or nil (plays 2D).
local function collarPart(cat: any): Instance?
	if typeof(cat) ~= "Instance" then
		return nil
	end
	for _, d in (cat :: Instance):GetDescendants() do
		if string.sub(d.Name, -7) == "_Collar" then
			if d:IsA("BasePart") then
				return d
			end
			local part = d:FindFirstChildWhichIsA("BasePart", true)
			if part then
				return part
			end
		end
	end
	return nil
end

local scrub: Audio.LoopHandle? = nil
local dryer: Audio.LoopHandle? = nil
local rinse: Audio.LoopHandle? = nil
local rinseAt = 0
local RINSE_HOLD = 0.2 -- seconds the spray sound keeps going after the last RinseSpray

local function at(instance: any): Instance?
	return if typeof(instance) == "Instance" then instance else nil
end

local function stopRinse()
	if rinse then
		rinse.stop()
		rinse = nil
	end
end

-- True when `cat` is in the local player's own plot (Workspace.SpaPlots.Plot<slot>).
local function inOwnPlot(cat: any): boolean
	if typeof(cat) ~= "Instance" then
		return false
	end
	local shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(shared:WaitForChild("SpaLayout")) :: any
	local ok, slot = pcall(SpaLayout.slotOf, Players.LocalPlayer)
	if not ok or type(slot) ~= "number" then
		return false
	end
	local plots = workspace:FindFirstChild("SpaPlots")
	local plot = plots and plots:FindFirstChild("Plot" .. slot)
	return plot ~= nil and (cat :: Instance):IsDescendantOf(plot)
end

-- With helperPopups and helperPopFx on, the owner's own helper finishing a cat sounds once, as the popup's coinPop.
-- (soundTidy, issue 4394) Another player's helper makes no sound here: the ding has no place in the world.
local function hearsHelper(cat: any): boolean
	local shared = ReplicatedStorage:WaitForChild("Shared")
	local LiveFlags = require(shared:WaitForChild("LiveFlags")) :: any
	local own = inOwnPlot(cat)
	if own and LiveFlags.isOn("helperPopups") and LiveFlags.isOn("helperPopFx") then
		return false -- the owner hears HelperPopupController's coinPop instead (issue 801)
	end
	return SoundTidy.hearsHelper(LiveFlags.isOn(SoundTidy.FLAG), own)
end

-- (soundTidy) No song until the player's saved settings are in, or the save is in and holds none.
local settingsIn = false
local function holdMusicForSettings(LiveFlags: any)
	Audio.holdMusic(true)
	task.spawn(function()
		local began = os.clock()
		LiveFlags.waitForRead()
		local saveAt: number? = nil
		while LiveFlags.isOn(SoundTidy.FLAG) do
			local now = os.clock()
			if saveAt == nil and Players.LocalPlayer:GetAttribute(VISITS_ATTRIBUTE) ~= nil then
				saveAt = now
			end
			local kept = LiveFlags.isOn("settingsCard") and LiveFlags.isOn("saveSettings")
			local saveInFor = if saveAt then now - saveAt else nil
			if SoundTidy.musicReady(kept, settingsIn, saveInFor, now - began) then
				break
			end
			task.wait(SoundTidy.POLL)
		end
		Audio.holdMusic(false)
	end)
end

-- Moment name -> handler. Payloads follow Shared.Moments: the cat first, then the moment's values.
local HANDLERS: { [string]: (...any) -> () } = {
	ScrubStart = function(cat: any)
		if scrub then
			scrub.stop()
		end
		scrub = Audio.loop("scrubLoop", if typeof(cat) == "Instance" then cat else nil)
	end,
	ScrubMove = function(_cat: any, _hitPoint: any, _normal: any, dragSpeed: any)
		if scrub and type(dragSpeed) == "number" then
			scrub.setSpeed(CueRules.scrubLoopSpeed(dragSpeed))
		end
		Audio.play("bubblePop")
	end,
	ScrubStop = function()
		if scrub then
			scrub.stop()
			scrub = nil
		end
	end,
	MudPatchCleared = function(_cat: any, _position: any, patchesLeft: any)
		local left = if type(patchesLeft) == "number" then patchesLeft else CueRules.MAX_PATCHES
		Audio.play("mudPlop", { pitch = CueRules.mudPlopPitch(left) })
	end,
	CatClean = function(cat: any)
		Audio.play("revealChime")
		Audio.play("catShake", { at = if typeof(cat) == "Instance" then cat else nil })
	end,
	BrushSwipe = function(_cat: any, stroke: any)
		Audio.play("brushSwish", { variant = if type(stroke) == "number" then stroke else nil })
	end,
	CatFluffed = function(cat: any)
		Audio.play("purr", { at = if typeof(cat) == "Instance" then cat else nil })
	end,
	BowChosen = function()
		Audio.play("bowPop")
	end,
	PhotoTaken = function()
		-- with photoFx the shutter plays at its flash instead (Effects/PhotoFx, issue 862)
		if not photoFxPlaying() then
			Audio.play("camera")
		end
	end,
	-- The opening's kitten is named and his collar pops on: the bell jingles at the collar.
	SudsNamed = function(cat: any)
		Audio.play("collarJingle", { at = collarPart(cat) })
	end,
	-- A player taps Suds on his bed (sudsMascot): a purr; the cue's minGap keeps fast taps from stacking.
	SudsTapped = function(suds: any)
		Audio.play("purr", { at = if typeof(suds) == "Instance" then suds else nil })
	end,
	-- DryStart and DryStop arrive with the dry step (Gameplay-Engineer's stations PR); bind skips them until then.
	DryStart = function(_cat: any, station: any)
		if dryer then
			dryer.stop()
		end
		dryer = Audio.loop("dryerHum", if typeof(station) == "Instance" then station else nil)
	end,
	DryStop = function()
		if dryer then
			dryer.stop()
			dryer = nil
		end
	end,
	-- The wash bar (switch washMeter) and the later steps. Each Moment fires only with its own switch on.
	SudsPopped = function()
		Audio.play("bubblePop")
	end,
	BathFoamy = function(cat: any)
		Audio.play("foamSwell", { at = at(cat) })
	end,
	RinseSpray = function(cat: any)
		if rinse == nil then
			rinse = Audio.loop("rinseLoop", at(cat))
		end
		local now = os.clock()
		rinseAt = now
		task.delay(RINSE_HOLD, function()
			if rinseAt == now then
				stopRinse()
			end
		end)
	end,
	ShakeOff = function(cat: any, step: any)
		stopRinse()
		Audio.play("stepChime")
		Audio.play("catShake", { at = at(cat) })
		if step == "rinse" then
			Audio.play("foamDrop", { at = at(cat) })
		end
	end,
	ClawSnipped = function()
		Audio.play("clawSnip")
	end,
	-- Coming with Gameplay's special visitors, the crate and the bow step; bind skips them until they exist.
	VisitorArrived = function(visitor: any, again: any)
		if again == true then
			return -- the line was redrawn: the same visitor, already announced
		end
		Audio.play("visitorChime", { at = at(visitor) })
	end,
	CrateDropped = function(crate: any)
		Audio.play("crateDrop", { at = at(crate) })
	end,
	BowTied = function(cat: any)
		Audio.play("bowTie", { at = at(cat) })
	end,
	-- issue 529: Moments still to come from Gameplay; each binds only once it exists
	HeartLow = function(cat: any)
		Audio.play("heartLow", { at = at(cat) })
	end,
	CatLeft = function(cat: any)
		Audio.play("catLeave", { at = at(cat) })
	end,
	CrateOpened = function()
		Audio.play("crateOpen")
	end,
	PetRevealed = function()
		Audio.play("petReveal")
	end,
	PetStarUp = function()
		Audio.play("starUp")
	end,
	WorkerFinished = function(cat: any)
		if hearsHelper(cat) then
			Audio.play("workerDone", { at = at(cat) })
		end
	end,
	BuildFinished = function(build: any)
		Audio.play("buildDone", { at = at(build) })
	end,
	QuestDone = function()
		Audio.play("questDone")
	end,
	CheckInClaimed = function()
		Audio.play("checkIn")
	end,
}

local function bind(moments: any)
	if type(moments) ~= "table" then
		return
	end
	for name, handler in HANDLERS do
		local signal = moments[name]
		if type(signal) == "table" and type(signal.Connect) == "function" then
			signal:Connect(handler)
		end
	end
end

local function tryBind(module: Instance)
	if module.Name ~= "Moments" or not module:IsA("ModuleScript") then
		return
	end
	local ok, moments = pcall(require, module)
	if ok then
		bind(moments)
	else
		warn(`[Audio] could not load Moments: {moments}`)
	end
end

function AudioController.Init(controllers: { [string]: any })
	Audio.start()
	local settings = controllers.SettingsController
	if settings then
		settings.onLoaded(function()
			settingsIn = true
		end)
	end
end

function AudioController.Start()
	local shared = ReplicatedStorage:WaitForChild("Shared")
	-- the spa songs play only while the spaMusic switch is on (issue 529), with the off switch as instant rollback
	local LiveFlags = require(shared:WaitForChild("LiveFlags")) :: any
	holdMusicForSettings(LiveFlags)
	Audio.allowMusic(LiveFlags.isOn(MUSIC_FLAG))
	Audio.applySettings({ music = true, sound = true }) -- the start-up default; SettingsController owns it after
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. MUSIC_FLAG)
		:Connect(function()
			Audio.allowMusic(LiveFlags.isOn(MUSIC_FLAG))
		end)
	-- issue 2515: sounds for the wash and cat moments that had none (switch sfxPass)
	local MoreSounds =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("MoreSounds")) :: any
	local momentsModule = shared:FindFirstChild("Moments")
	if momentsModule and momentsModule:IsA("ModuleScript") then
		local ok, moments = pcall(require, momentsModule)
		if ok then
			MoreSounds.start(Audio, moments, function(): boolean
				return LiveFlags.isOn(MoreSounds.FLAG)
			end)
		end
	end
	-- issue 4515: a song Roblox will not load gives way to the next one (switch songSkip)
	Audio.setSongSkip(function(): boolean
		return LiveFlags.isOn("songSkip")
	end)
	-- issue 2513: Christmas songs outside the spas, the spa songs inside, shuffled (switch xmasMusic)
	local MusicZone =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("MusicZone")) :: any
	MusicZone.start(Audio, function(): boolean
		return LiveFlags.isOn(MusicZone.FLAG)
	end)
	-- issue 2891: two soft carols join the spa songs in the holiday season (switch xmasSpaMusic)
	local SpaXmas =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("SpaXmas")) :: any
	SpaXmas.start(Audio, function(): boolean
		return LiveFlags.isOn(SpaXmas.FLAG)
	end)
	-- issue 4021: an upbeat song while the player washes a cat (switch washMusic)
	local WashMusic =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("WashMusic")) :: any
	WashMusic.start(Audio)
	-- required here, not at the top, to stay clear of the 200 local limit and of UI load order
	local UiSounds =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("UiSounds")) :: any
	local UI = require(script.Parent.Parent:WaitForChild("UI")) :: any
	UI.onSettingsChanged(function()
		settingsIn = true -- the player moved a slider: their own choice, nothing to wait for
	end)
	SoundTidy.start(function(): boolean
		return LiveFlags.isOn(SoundTidy.FLAG)
	end, function(fn: () -> ())
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SoundTidy.FLAG)
			:Connect(fn)
	end)
	UiSounds.start(UI, function(): boolean
		return LiveFlags.isOn(UI_SOUNDS_FLAG)
	end, function(): boolean
		return LiveFlags.isOn(UiSounds.TAP_FLAG)
	end)
	-- issue 1547: coins spent and a refused ask each get one soft sound
	local BuySounds =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("BuySounds")) :: any
	BuySounds.start(function(): boolean
		return LiveFlags.isOn(BuySounds.FLAG)
	end)
	-- issue 827: one soft meow when Suds's bubble appears
	local SudsVoice =
		require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("SudsVoice")) :: any
	SudsVoice.start(function(): boolean
		return LiveFlags.isOn("sudsVoice")
	end)
	-- issue 862: the photo moment's blink, flash and print
	PhotoFx = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PhotoFx")) :: any
	PhotoFx.start(function(): boolean
		return LiveFlags.isOn("photoFx")
	end)
	-- issue 826: the coin pill bumps, counts up and gives one coinPop on a gain
	local CoinBump =
		require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CoinBump")) :: any
	CoinBump.start(UI, function(): boolean
		return LiveFlags.isOn("coinBump")
	end)
	local existing = shared:FindFirstChild("Moments")
	if existing then
		tryBind(existing)
	else
		local connection: RBXScriptConnection
		connection = shared.ChildAdded:Connect(function(child)
			if child.Name == "Moments" then
				connection:Disconnect()
				tryBind(child)
			end
		end)
	end
end

return AudioController
